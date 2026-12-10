import { z } from "zod";
import { withActor, type Actor } from "../db";
import { config } from "../config";
import { hmac } from "../crypto";
import { AppError, noEncontrado } from "../errors";
import { auditar } from "../audit";
import { exigirTrabajador, exigirUsuario } from "../permisos";
import { enviarCorreo } from "../mail";
import { fechaChile } from "./firma";

/**
 * Módulo de asistencia (Res. Exenta 38). Construido completo pero APAGADO: la API rechaza
 * marcaciones mientras ASISTENCIA_MODO no sea "demo" (solo empresas ficticias) o
 * "autorizado" (empresa con certificación externa y autorización DT registradas).
 * La base de datos repite este control con un trigger.
 */
export function asistenciaDisponible() {
  return config.asistenciaModo !== "apagado";
}

function exigirModuloActivo() {
  if (!asistenciaDisponible()) {
    throw new AppError(503, "asistencia_deshabilitada", "El módulo de asistencia no está habilitado: requiere certificación externa y autorización de la Dirección del Trabajo");
  }
}

export const MarcacionInput = z.object({
  tipo: z.enum(["entrada", "salida", "inicio_colacion", "fin_colacion"]),
  // ASI-03: marca hecha sin conexión conserva su hora original al sincronizar.
  marcadoEn: z.iso.datetime({ offset: true }).optional(),
  dispositivo: z.string().max(120).optional(),
});

export async function marcar(actor: Actor, input: unknown, ip?: string) {
  exigirModuloActivo();
  const a = exigirTrabajador(actor);
  const d = MarcacionInput.parse(input);
  return withActor(a, async (tx) => {
    const { rows: t } = await tx.query("select gen_random_uuid() as id, now() as ahora");
    const marcadoEn = d.marcadoEn ? new Date(d.marcadoEn) : new Date(t[0].ahora);
    if (marcadoEn.getTime() > new Date(t[0].ahora).getTime() + 60_000) throw new AppError(400, "invalido", "La hora de la marca no puede estar en el futuro");
    const origen = d.marcadoEn ? "offline_sincronizada" : "online";
    const codigo = hmac(`${t[0].id}|${a.id}|${d.tipo}|${marcadoEn.toISOString()}`).slice(0, 16).toUpperCase();
    await tx.query(
      `insert into dm.marcaciones (id, empresa_id, trabajador_id, tipo, marcado_en, origen, dispositivo, codigo_verificacion)
       values ($1, $2, $3, $4, $5, $6, $7, $8)`,
      [t[0].id, a.empresaId, a.id, d.tipo, marcadoEn, origen, d.dispositivo ?? null, codigo],
    );
    await auditar(tx, "asistencia.marca", { tipo: "marcacion", id: t[0].id }, { tipo: d.tipo, origen }, ip);
    const { rows: w } = await tx.query("select correo_personal from dm.trabajadores where id = $1", [a.id]);
    // ASI-02: comprobante de cada marca con código verificable.
    await enviarCorreo({
      para: w[0].correo_personal,
      asunto: `Comprobante de marca: ${d.tipo} ${fechaChile(marcadoEn)}`,
      texto: `Marca de ${d.tipo} registrada el ${fechaChile(marcadoEn)} (hora de Chile). Código de verificación: ${codigo}`,
    });
    return { id: t[0].id as string, codigo, marcadoEn, origen };
  });
}

/** ASI-04: una corrección es un registro nuevo con motivo; el original no se toca. */
export async function corregirMarca(actor: Actor, marcaId: string, d: { marcadoEn: string; motivo: string }, ip?: string) {
  exigirModuloActivo();
  const a = exigirUsuario(actor, "asistencia.corregir");
  if (!d.motivo?.trim()) throw new AppError(400, "invalido", "La corrección requiere motivo");
  return withActor(a, async (tx) => {
    const { rows } = await tx.query("select * from dm.marcaciones where id = $1", [marcaId]);
    const o = rows[0];
    if (!o) throw noEncontrado("Marca no encontrada");
    const { rows: t } = await tx.query("select gen_random_uuid() as id");
    const nueva = new Date(d.marcadoEn);
    const codigo = hmac(`${t[0].id}|${o.trabajador_id}|${o.tipo}|${nueva.toISOString()}`).slice(0, 16).toUpperCase();
    await tx.query(
      `insert into dm.marcaciones (id, empresa_id, trabajador_id, tipo, marcado_en, origen, codigo_verificacion, corrige_a, motivo_correccion)
       values ($1, $2, $3, $4, $5, 'online', $6, $7, $8)`,
      [t[0].id, a.empresaId, o.trabajador_id, o.tipo, nueva, codigo, marcaId, d.motivo],
    );
    await auditar(tx, "asistencia.correccion_propuesta", { tipo: "marcacion", id: t[0].id }, { corrige_a: marcaId }, ip);
    return { id: t[0].id as string, codigo };
  });
}

export async function aceptarCorreccion(actor: Actor, correccionId: string, ip?: string) {
  exigirModuloActivo();
  const a = exigirTrabajador(actor);
  return withActor(a, async (tx) => {
    const r = await tx.query(
      "update dm.marcaciones set correccion_aceptada_en = now() where id = $1 and trabajador_id = $2 and corrige_a is not null and correccion_aceptada_en is null returning id",
      [correccionId, a.id],
    );
    if (!r.rowCount) throw noEncontrado("Corrección no encontrada");
    await auditar(tx, "asistencia.correccion_aceptada", { tipo: "marcacion", id: correccionId }, {}, ip);
  });
}

/** ASI-05: reporte de marcas por trabajador y período (formato base; completar con los de la Res. 38). */
export async function reporteMarcas(actor: Actor, f: { desde: string; hasta: string; trabajadorId?: string }) {
  exigirModuloActivo();
  if (actor.tipo === "usuario") exigirUsuario(actor, "asistencia.reportes");
  else if (actor.tipo === "anonimo") throw new AppError(401, "no_autenticado", "No autenticado");
  return withActor(actor, async (tx) => {
    const { rows } = await tx.query(
      `select m.id, t.rut, t.nombre, m.tipo, m.marcado_en, m.origen, m.codigo_verificacion, m.corrige_a, m.motivo_correccion, m.correccion_aceptada_en
       from dm.marcaciones m join dm.trabajadores t on t.id = m.trabajador_id
       where m.marcado_en >= ($1::date at time zone 'America/Santiago') and m.marcado_en < (($2::date + 1) at time zone 'America/Santiago')
         and ($3::uuid is null or m.trabajador_id = $3)
       order by t.nombre, m.marcado_en`,
      [f.desde, f.hasta, f.trabajadorId ?? null],
    );
    if (actor.tipo === "fiscalizador") await auditar(tx, "fiscalizador.reporte_asistencia", undefined, f);
    return rows;
  });
}
