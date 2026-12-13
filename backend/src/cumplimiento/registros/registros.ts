import { randomUUID } from "node:crypto";
import { z } from "zod";
import { auditar } from "../audit";
import { sha256 } from "../crypto";
import { withActor, type Actor, type Tx } from "../db";
import { AppError, invalido, noAutorizado, noEncontrado, prohibido } from "../errors";
import { leerVerificado, getStorage } from "../storage";
import { asistenciaDisponible } from "../services/asistencia";
import { definicion, ENTIDADES, MODULOS, ROLES_MODULO, type DefinicionEntidad, type Modulo } from "./entidades";

type Usuario = Extract<Actor, { tipo: "usuario" }>;
type Lector = Usuario | Extract<Actor, { tipo: "fiscalizador" }>;

export interface AccesoModulo {
  modulo: Modulo;
  rol: string;
  /** Obras o proyectos visibles. Vacío = todos. */
  alcance: string[];
}

/** Roles por módulo del usuario. El admin de la empresa tiene acceso total sin filas. */
async function accesos(tx: Tx, actor: Lector): Promise<Map<Modulo, AccesoModulo>> {
  const m = new Map<Modulo, AccesoModulo>();
  if (actor.tipo === "fiscalizador" || actor.rol === "admin") {
    for (const modulo of MODULOS) m.set(modulo, { modulo, rol: "*", alcance: [] });
    return m;
  }
  const { rows } = await tx.query("select modulo, rol, alcance from dm.usuario_modulos where usuario_id = $1", [actor.id]);
  for (const r of rows) m.set(r.modulo, { modulo: r.modulo, rol: r.rol, alcance: r.alcance ?? [] });
  return m;
}

function exigirLector(actor: Actor): Lector {
  if (actor.tipo === "anonimo") throw noAutorizado();
  if (actor.tipo !== "usuario" && actor.tipo !== "fiscalizador") throw prohibido();
  return actor;
}

function exigirEscritor(actor: Actor): Usuario {
  if (actor.tipo === "anonimo") throw noAutorizado();
  if (actor.tipo !== "usuario") throw prohibido("Solo usuarios de la empresa modifican registros");
  return actor;
}

const permite = (acc: AccesoModulo | undefined, roles: readonly string[]) => !!acc && (acc.rol === "*" || roles.includes(acc.rol));

function dentroDeAlcance(acc: AccesoModulo, ambito: string | null) {
  return acc.alcance.length === 0 || ambito === null || acc.alcance.includes(ambito);
}

function ambitoDe(def: DefinicionEntidad, datos: Record<string, unknown>): string | null {
  if (!def.ambito) return null;
  const v = datos[def.ambito];
  return v === undefined || v === null || v === "" ? null : String(v);
}

export function exigirAsistencia(def: DefinicionEntidad) {
  if (def.requiereAsistencia && !asistenciaDisponible()) {
    throw new AppError(503, "asistencia_deshabilitada", "El registro de asistencia está apagado hasta su certificación ante la Dirección del Trabajo");
  }
}

// Perfil ------------------------------------------------------------------------------
export async function misModulos(actor: Actor) {
  const a = exigirLector(actor);
  return withActor(a, async (tx) => {
    const acc = await accesos(tx, a);
    return {
      modulos: [...acc.values()].map((x) => ({
        ...x,
        entidades: ENTIDADES.filter((e) => e.modulo === x.modulo && permite(x, e.leer)).map((e) => ({
          entidad: e.entidad,
          escribir: actor.tipo === "usuario" && permite(x, e.escribir) && !(e.requiereAsistencia && !asistenciaDisponible()),
          anular: actor.tipo === "usuario" && permite(x, e.anular),
          soloAgregar: !!e.soloAgregar,
        })),
      })),
      asistencia: asistenciaDisponible() ? "habilitada" : "deshabilitada",
    };
  });
}

// Lectura ----------------------------------------------------------------------------
export interface RegistroDto {
  modulo: string;
  entidad: string;
  id: string;
  version: number;
  datos: Record<string, unknown>;
  seq: string;
  actualizadoEn: string;
  anulacion: { en: string; por: string; motivo: string } | null;
}

interface FilaRegistro {
  modulo: string;
  entidad: string;
  id: string;
  version: number;
  datos: Record<string, unknown>;
  seq: string | number | bigint;
  actualizado_en: string | Date;
  anulado_en: string | Date | null;
  anulado_por: string | null;
  motivo_anulacion: string | null;
}

function aDto(r: FilaRegistro): RegistroDto {
  return {
    modulo: r.modulo,
    entidad: r.entidad,
    id: r.id,
    version: r.version,
    datos: r.datos,
    seq: String(r.seq),
    actualizadoEn: new Date(r.actualizado_en).toISOString(),
    anulacion: r.anulado_en
      ? {
          en: new Date(r.anulado_en).toISOString(),
          por: r.anulado_por ?? '',
          motivo: r.motivo_anulacion ?? '',
        }
      : null,
  };
}

const COLUMNAS = "modulo, entidad, id, ambito, version, datos, seq, actualizado_en, anulado_en, anulado_por, motivo_anulacion";

/** Cambios desde un cursor, solo de lo que el usuario puede leer. */
export async function pull(actor: Actor, q: { cursor?: string; limite?: number; modulos?: string[] }) {
  const a = exigirLector(actor);
  const cursor = /^\d{1,18}$/.test(q.cursor ?? "") ? q.cursor! : "0";
  const limite = Math.min(Math.max(q.limite ?? 500, 1), 1000);
  return withActor(a, async (tx) => {
    const acc = await accesos(tx, a);
    const legibles = ENTIDADES.filter((e) => permite(acc.get(e.modulo), e.leer) && (!q.modulos?.length || q.modulos.includes(e.modulo)));
    if (!legibles.length) return { cambios: [] as RegistroDto[], cursor, hayMas: false };
    const { rows } = await tx.query(
      `select ${COLUMNAS} from dm.registros where seq > $1 and (modulo || '/' || entidad) = any($2) order by seq limit $3`,
      [cursor, legibles.map((e) => `${e.modulo}/${e.entidad}`), limite],
    );
    const cambios = rows.filter((r) => dentroDeAlcance(acc.get(r.modulo)!, r.ambito)).map(aDto);
    return { cambios, cursor: rows.length ? String(rows[rows.length - 1].seq) : cursor, hayMas: rows.length === limite };
  });
}

export async function listar(actor: Actor, modulo: string, entidad: string, opts: { incluirAnulados?: boolean } = {}) {
  const a = exigirLector(actor);
  const def = definicion(modulo, entidad);
  if (!def) throw noEncontrado("Entidad desconocida");
  return withActor(a, async (tx) => {
    const acc = (await accesos(tx, a)).get(def.modulo);
    if (!permite(acc, def.leer)) throw prohibido();
    const { rows } = await tx.query(
      `select ${COLUMNAS} from dm.registros where modulo = $1 and entidad = $2 ${opts.incluirAnulados ? "" : "and anulado_en is null"} order by creado_en`,
      [modulo, entidad],
    );
    return rows.filter((r) => dentroDeAlcance(acc!, r.ambito)).map(aDto);
  });
}

export async function obtener(actor: Actor, modulo: string, entidad: string, id: string) {
  const a = exigirLector(actor);
  const def = definicion(modulo, entidad);
  if (!def) throw noEncontrado("Entidad desconocida");
  return withActor(a, async (tx) => {
    const acc = (await accesos(tx, a)).get(def.modulo);
    if (!permite(acc, def.leer)) throw prohibido();
    const { rows } = await tx.query(`select ${COLUMNAS} from dm.registros where modulo = $1 and entidad = $2 and id = $3`, [modulo, entidad, id]);
    if (!rows[0] || !dentroDeAlcance(acc!, rows[0].ambito)) throw noEncontrado();
    return aDto(rows[0]);
  });
}

export async function historial(actor: Actor, modulo: string, entidad: string, id: string) {
  const a = exigirLector(actor);
  const def = definicion(modulo, entidad);
  if (!def) throw noEncontrado("Entidad desconocida");
  return withActor(a, async (tx) => {
    const acc = (await accesos(tx, a)).get(def.modulo);
    if (!permite(acc, def.leer)) throw prohibido();
    const { rows: r } = await tx.query("select uid, ambito from dm.registros where modulo = $1 and entidad = $2 and id = $3", [modulo, entidad, id]);
    if (!r[0] || !dentroDeAlcance(acc!, r[0].ambito)) throw noEncontrado();
    const { rows } = await tx.query(
      `select h.version, h.datos, h.operacion, h.ocurrido_en, u.nombre as actor
         from dm.registros_historial h left join dm.usuarios u on u.id = h.actor_id
        where h.registro_uid = $1 order by h.version`,
      [r[0].uid],
    );
    return rows.map((x) => ({ version: x.version, operacion: x.operacion, datos: x.datos, ocurridoEn: new Date(x.ocurrido_en).toISOString(), actor: x.actor }));
  });
}

// Escritura --------------------------------------------------------------------------
export const cambioSchema = z.discriminatedUnion("operacion", [
  z.object({
    operacion: z.literal("guardar"),
    modulo: z.string(),
    entidad: z.string(),
    id: z.string().trim().min(1).max(120),
    /** Versión sobre la que el dispositivo hizo el cambio. 0 = registro nuevo. */
    version: z.int().min(0),
    datos: z.record(z.string(), z.unknown()),
  }),
  z.object({
    operacion: z.literal("anular"),
    modulo: z.string(),
    entidad: z.string(),
    id: z.string().trim().min(1).max(120),
    version: z.int().min(1),
    motivo: z.string().trim().min(5, "El motivo debe tener al menos 5 caracteres").max(1000),
  }),
]);
export type Cambio = z.infer<typeof cambioSchema>;

export type ResultadoCambio =
  | { id: string; modulo: string; entidad: string; estado: "aceptado"; version: number; seq: string }
  | { id: string; modulo: string; entidad: string; estado: "conflicto"; servidor: RegistroDto }
  | { id: string; modulo: string; entidad: string; estado: "rechazado"; error: string; mensaje: string };

async function aplicar(tx: Tx, a: Usuario, acc: Map<Modulo, AccesoModulo>, c: Cambio, ip: string | null): Promise<ResultadoCambio> {
  const base = { id: c.id, modulo: c.modulo, entidad: c.entidad };
  const def = definicion(c.modulo, c.entidad);
  if (!def) throw new AppError(404, "entidad_desconocida", `Entidad desconocida: ${c.modulo}/${c.entidad}`);
  exigirAsistencia(def);
  const am = acc.get(def.modulo);

  const { rows } = await tx.query(`select uid, ${COLUMNAS} from dm.registros where modulo = $1 and entidad = $2 and id = $3 for update`, [c.modulo, c.entidad, c.id]);
  const actual = rows[0];
  if (actual && !dentroDeAlcance(am ?? { modulo: def.modulo, rol: "", alcance: [] }, actual.ambito)) throw prohibido("El registro es de una obra fuera de tu alcance");

  if (c.operacion === "anular") {
    if (!permite(am, def.anular)) throw prohibido("Tu rol no puede anular este registro");
    if (!actual) throw noEncontrado("El registro no existe en el servidor");
    if (actual.anulado_en) return { ...base, estado: "conflicto", servidor: aDto(actual) };
    if (actual.version !== c.version) return { ...base, estado: "conflicto", servidor: aDto(actual) };
    const { rows: u } = await tx.query(
      `update dm.registros set version = version + 1, anulado_en = now(), anulado_por = $2, motivo_anulacion = $3
        where uid = $1 returning version, seq`,
      [actual.uid, a.id, c.motivo],
    );
    await auditar(tx, "registro.anulado", { tipo: `${c.modulo}.${c.entidad}`, id: actual.uid }, { id: c.id, motivo: c.motivo }, ip);
    return { ...base, estado: "aceptado", version: u[0].version, seq: String(u[0].seq) };
  }

  if (!permite(am, def.escribir)) throw prohibido("Tu rol no puede modificar este registro");
  const datos = def.esquema.parse({ ...c.datos, id: c.datos.id ?? (def.modulo === "avance" && c.entidad !== "avances" ? Number(c.id) : c.id) });
  if (String(datos.id) !== c.id) throw invalido("El id de los datos no coincide con el del registro");
  const ambito = ambitoDe(def, datos);
  if (am && !dentroDeAlcance(am, ambito)) throw prohibido("La obra o proyecto está fuera de tu alcance");
  if (def.validar) {
    const anterior = actual && !actual.anulado_en ? (actual.datos as Record<string, unknown>) : null;
    const error = def.validar(datos, anterior, am?.rol ?? "");
    if (error) throw new AppError(422, "regla_negocio", error);
  }

  if (!actual) {
    if (c.version !== 0) throw noEncontrado("El registro no existe en el servidor");
    const { rows: ins } = await tx.query(
      `insert into dm.registros (empresa_id, modulo, entidad, id, ambito, datos, creado_por, actualizado_por)
       values (dm.ctx_empresa(), $1, $2, $3, $4, $5, $6, $6) returning uid, version, seq`,
      [c.modulo, c.entidad, c.id, ambito, JSON.stringify(datos), a.id],
    );
    await auditar(tx, "registro.creado", { tipo: `${c.modulo}.${c.entidad}`, id: ins[0].uid }, { id: c.id }, ip);
    return { ...base, estado: "aceptado", version: ins[0].version, seq: String(ins[0].seq) };
  }

  if (actual.anulado_en || actual.version !== c.version) return { ...base, estado: "conflicto", servidor: aDto(actual) };
  if (def.soloAgregar) throw new AppError(409, "solo_agregar", "Este registro no se edita: anúlalo con motivo y registra uno nuevo");
  const { rows: up } = await tx.query(
    `update dm.registros set version = version + 1, datos = $2, ambito = $3, actualizado_por = $4 where uid = $1 returning version, seq`,
    [actual.uid, JSON.stringify(datos), ambito, a.id],
  );
  await auditar(tx, "registro.actualizado", { tipo: `${c.modulo}.${c.entidad}`, id: actual.uid }, { id: c.id, version: up[0].version }, ip);
  return { ...base, estado: "aceptado", version: up[0].version, seq: String(up[0].seq) };
}

/**
 * Aplica un lote de cambios del dispositivo. Cada cambio es independiente: uno
 * rechazado o en conflicto no impide que entren los demás.
 */
export async function push(actor: Actor, cambiosCrudos: unknown[], ip: string | null = null) {
  const a = exigirEscritor(actor);
  if (!Array.isArray(cambiosCrudos) || cambiosCrudos.length > 500) throw invalido("Envía entre 1 y 500 cambios por lote");
  return withActor(a, async (tx) => {
    const acc = await accesos(tx, a);
    const resultados: ResultadoCambio[] = [];
    for (const crudo of cambiosCrudos) {
      const p = cambioSchema.safeParse(crudo);
      const ref = (crudo ?? {}) as Record<string, unknown>;
      const base = { id: String(ref.id ?? ""), modulo: String(ref.modulo ?? ""), entidad: String(ref.entidad ?? "") };
      if (!p.success) {
        resultados.push({ ...base, estado: "rechazado", error: "invalido", mensaje: p.error.issues.map((i) => `${i.path.join(".")}: ${i.message}`).join("; ") });
        continue;
      }
      await tx.query("savepoint cambio");
      try {
        resultados.push(await aplicar(tx, a, acc, p.data, ip));
        await tx.query("release savepoint cambio");
      } catch (e) {
        await tx.query("rollback to savepoint cambio");
        resultados.push({ ...base, estado: "rechazado", ...describirError(e) });
      }
    }
    return { resultados };
  });
}

function describirError(e: unknown): { error: string; mensaje: string } {
  if (e instanceof AppError) return { error: e.code, mensaje: e.message };
  if (e instanceof z.ZodError) return { error: "invalido", mensaje: e.issues.map((i) => `${i.path.join(".")}: ${i.message}`).join("; ") };
  const pg = e as { code?: string; message?: string };
  if (pg?.message?.startsWith("asistencia_deshabilitada")) return { error: "asistencia_deshabilitada", mensaje: pg.message };
  if (pg?.code === "42501") return { error: "prohibido", mensaje: pg.message ?? "Prohibido" };
  if (pg?.code === "23514" || pg?.code === "40001") return { error: "invalido", mensaje: pg.message ?? "Dato inválido" };
  throw e;
}

// Roles por módulo -------------------------------------------------------------------
export async function listarAccesos(actor: Actor) {
  const a = exigirEscritor(actor);
  if (a.rol !== "admin") throw prohibido();
  return withActor(a, async (tx) => {
    const { rows } = await tx.query(
      `select u.id, u.nombre, u.email, u.rol, u.activo,
              coalesce(json_agg(json_build_object('modulo', m.modulo, 'rol', m.rol, 'alcance', m.alcance)) filter (where m.modulo is not null), '[]') as modulos
         from dm.usuarios u left join dm.usuario_modulos m on m.usuario_id = u.id
        where u.empresa_id = dm.ctx_empresa() group by u.id order by u.nombre`,
    );
    return rows;
  });
}

export async function asignarModulo(actor: Actor, usuarioId: string, modulo: string, d: { rol: string; alcance?: string[] }, ip: string | null = null) {
  const a = exigirEscritor(actor);
  if (a.rol !== "admin") throw prohibido();
  if (!MODULOS.includes(modulo as Modulo)) throw invalido("Módulo inválido");
  if (!(ROLES_MODULO[modulo as Modulo] as readonly string[]).includes(d.rol)) throw invalido(`Rol inválido para ${modulo}`);
  const alcance = z.array(z.string().trim().min(1).max(120)).max(500).parse(d.alcance ?? []);
  return withActor(a, async (tx) => {
    const { rows: u } = await tx.query("select id from dm.usuarios where id = $1", [usuarioId]);
    if (!u[0]) throw noEncontrado("Usuario no encontrado");
    await tx.query(
      `insert into dm.usuario_modulos (usuario_id, empresa_id, modulo, rol, alcance, asignado_por)
       values ($1, dm.ctx_empresa(), $2, $3, $4, $5)
       on conflict (usuario_id, modulo) do update set rol = excluded.rol, alcance = excluded.alcance, asignado_en = now(), asignado_por = excluded.asignado_por`,
      [usuarioId, modulo, d.rol, alcance, a.id],
    );
    await auditar(tx, "usuario.modulo_asignado", { tipo: "usuario", id: usuarioId }, { modulo, rol: d.rol, alcance }, ip);
    return { usuarioId, modulo, rol: d.rol, alcance };
  });
}

export async function quitarModulo(actor: Actor, usuarioId: string, modulo: string, ip: string | null = null) {
  const a = exigirEscritor(actor);
  if (a.rol !== "admin") throw prohibido();
  return withActor(a, async (tx) => {
    const { rowCount } = await tx.query("delete from dm.usuario_modulos where usuario_id = $1 and modulo = $2", [usuarioId, modulo]);
    if (!rowCount) throw noEncontrado();
    await auditar(tx, "usuario.modulo_quitado", { tipo: "usuario", id: usuarioId }, { modulo }, ip);
    return { ok: true };
  });
}

// Archivos ---------------------------------------------------------------------------
const MIME_PERMITIDOS = new Set(["image/jpeg", "image/png", "image/webp", "image/heic", "application/pdf"]);
const MAX_BYTES = 15 * 1024 * 1024;

function tipoReal(data: Buffer): string | null {
  if (data.subarray(0, 3).equals(Buffer.from([0xff, 0xd8, 0xff]))) return "image/jpeg";
  if (data.subarray(0, 8).equals(Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]))) return "image/png";
  if (data.subarray(0, 4).toString("latin1") === "RIFF" && data.subarray(8, 12).toString("latin1") === "WEBP") return "image/webp";
  if (data.subarray(4, 12).toString("latin1").startsWith("ftyphei") || data.subarray(4, 12).toString("latin1").startsWith("ftypmif1")) return "image/heic";
  if (data.subarray(0, 5).toString("latin1") === "%PDF-") return "application/pdf";
  return null;
}

export async function subirArchivo(actor: Actor, modulo: string, nombre: string, data: Buffer, ip: string | null = null) {
  const a = exigirEscritor(actor);
  if (!MODULOS.includes(modulo as Modulo)) throw invalido("Módulo inválido");
  if (!data.length || data.length > MAX_BYTES) throw invalido("El archivo debe pesar entre 1 byte y 15 MB");
  const mime = tipoReal(data);
  if (!mime || !MIME_PERMITIDOS.has(mime)) throw invalido("Solo se aceptan fotos (JPG, PNG, WEBP, HEIC) o PDF");
  const hash = sha256(data);
  const id = randomUUID();
  const key = `archivos/${a.empresaId}/${id}`;
  return withActor(a, async (tx) => {
    const acc = (await accesos(tx, a)).get(modulo as Modulo);
    if (!acc || acc.rol === "lector") throw prohibido("No tienes acceso de escritura a este módulo");
    await tx.query(
      `insert into dm.archivos (id, empresa_id, modulo, nombre, tipo_mime, bytes, sha256, storage_key, subido_por)
       values ($1, dm.ctx_empresa(), $2, $3, $4, $5, $6, $7, $8)`,
      [id, modulo, nombre.slice(0, 200) || "archivo", mime, data.length, hash, key, a.id],
    );
    await auditar(tx, "archivo.subido", { tipo: "archivo", id }, { modulo, sha256: hash, bytes: data.length }, ip);
    // Si el guardado falla, la transacción se revierte y no queda la fila huérfana.
    await getStorage().put(key, data);
    return { id, sha256: hash, tipoMime: mime, bytes: data.length };
  });
}

export async function leerArchivo(actor: Actor, id: string) {
  const a = exigirLector(actor);
  if (!z.uuid().safeParse(id).success) throw noEncontrado();
  const meta = await withActor(a, async (tx) => {
    const { rows } = await tx.query("select nombre, tipo_mime, sha256, storage_key, modulo from dm.archivos where id = $1", [id]);
    if (!rows[0]) throw noEncontrado();
    const acc = (await accesos(tx, a)).get(rows[0].modulo);
    if (!acc) throw prohibido();
    return rows[0];
  });
  const data = await leerVerificado(meta.storage_key, meta.sha256);
  return { nombre: meta.nombre as string, tipoMime: meta.tipo_mime as string, sha256: meta.sha256 as string, data };
}
