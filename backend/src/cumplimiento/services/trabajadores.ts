import { z } from "zod";
import { withActor, type Actor, type Tx } from "../db";
import { sha256, token } from "../crypto";
import { invalido, noEncontrado } from "../errors";
import { normalizarRut } from "../rut";
import { auditar } from "../audit";
import { exigirUsuario } from "../permisos";
import { enviarCorreo } from "../mail";
import { config } from "../config";

export const TrabajadorInput = z.object({
  rut: z.string().min(3),
  nombre: z.string().min(2).max(200),
  cargo: z.string().max(120).optional(),
  correoPersonal: z.email(),
  fechaIngreso: z.iso.date().optional(),
});

const ENROLAMIENTO_HORAS = 72;

async function enviarEnrolamiento(tx: Tx, trabajadorId: string, correo: string, nombre: string) {
  const t = token();
  await tx.query(
    `update dm.trabajadores set enrolamiento_token_hash = $1, enrolamiento_expira = now() + interval '${ENROLAMIENTO_HORAS} hours', clave_hash = null where id = $2`,
    [sha256(t), trabajadorId],
  );
  await enviarCorreo({
    para: correo,
    asunto: "Crea tu clave de firma en Document Manager",
    texto: `Hola ${nombre}:\n\nTu empleador te registró en Document Manager. Crea tu clave personal para revisar y firmar tus documentos:\n${config.appUrl}/api/cumplimiento/activar?token=${t}\n\nEl enlace vence en ${ENROLAMIENTO_HORAS} horas. Nadie de la empresa conoce ni puede usar tu clave.`,
  });
  return t;
}

export async function crearTrabajador(actor: Actor, input: unknown, ip?: string) {
  const a = exigirUsuario(actor, "trabajadores.gestionar");
  const d = TrabajadorInput.parse(input);
  const rut = normalizarRut(d.rut);
  if (!rut) throw invalido("RUT inválido");
  return withActor(a, async (tx) => {
    const { rows } = await tx.query(
      `insert into dm.trabajadores (empresa_id, rut, nombre, cargo, correo_personal, fecha_ingreso) values ($1, $2, $3, $4, $5, $6)
       returning id, rut, nombre, cargo, correo_personal, fecha_ingreso`,
      [a.empresaId, rut, d.nombre, d.cargo ?? null, d.correoPersonal.toLowerCase(), d.fechaIngreso ?? null],
    );
    const w = rows[0];
    const tokenEnrolamiento = await enviarEnrolamiento(tx, w.id, w.correo_personal, w.nombre);
    await auditar(tx, "trabajador.creado", { tipo: "trabajador", id: w.id }, { rut }, ip);
    return { ...w, tokenEnrolamiento: process.env.NODE_ENV === "test" ? tokenEnrolamiento : undefined };
  });
}

/** Reenvía el enlace para que el trabajador defina (o recupere) su clave. La empresa no la ve. */
export async function reenviarEnrolamiento(actor: Actor, trabajadorId: string, ip?: string) {
  const a = exigirUsuario(actor, "trabajadores.gestionar");
  return withActor(a, async (tx) => {
    const { rows } = await tx.query("select id, nombre, correo_personal from dm.trabajadores where id = $1", [trabajadorId]);
    if (!rows[0]) throw noEncontrado("Trabajador no encontrado");
    const t = await enviarEnrolamiento(tx, rows[0].id, rows[0].correo_personal, rows[0].nombre);
    await auditar(tx, "trabajador.enrolamiento_reenviado", { tipo: "trabajador", id: trabajadorId }, {}, ip);
    return { ok: true, tokenEnrolamiento: process.env.NODE_ENV === "test" ? t : undefined };
  });
}

export async function actualizarCorreo(actor: Actor, trabajadorId: string, correo: string, ip?: string) {
  const a = exigirUsuario(actor, "trabajadores.gestionar");
  const c = z.email().parse(correo).toLowerCase();
  return withActor(a, async (tx) => {
    const r = await tx.query("update dm.trabajadores set correo_personal = $1 where id = $2 returning id", [c, trabajadorId]);
    if (!r.rowCount) throw noEncontrado("Trabajador no encontrado");
    await auditar(tx, "trabajador.correo_actualizado", { tipo: "trabajador", id: trabajadorId }, {}, ip);
  });
}

export async function listarTrabajadores(actor: Actor, q?: string) {
  const a = exigirUsuario(actor, "trabajadores.leer");
  return withActor(a, async (tx) => {
    const { rows } = await tx.query(
      `select t.id, t.rut, t.nombre, t.cargo, t.fecha_ingreso, t.fecha_salida, t.correo_personal, t.activo, (t.clave_hash is not null) as clave_activa,
              c.modalidad as consentimiento
       from dm.trabajadores t
       left join dm.consentimientos c on c.trabajador_id = t.id and c.revocado_en is null
       where ($1::text is null or t.rut ilike '%' || $1 || '%' or t.nombre ilike '%' || $1 || '%')
       order by t.nombre`,
      [q || null],
    );
    return rows;
  });
}

/** Perfil del propio trabajador (portal del trabajador). */
export async function miPerfil(actor: Actor) {
  if (actor.tipo !== "trabajador") throw invalido("Solo para trabajadores");
  return withActor(actor, async (tx) => {
    const { rows } = await tx.query(
      `select t.id, t.rut, t.nombre, t.cargo, t.correo_personal, c.modalidad as consentimiento, c.registrado_en as consentimiento_en
       from dm.trabajadores t left join dm.consentimientos c on c.trabajador_id = t.id and c.revocado_en is null
       where t.id = $1`,
      [actor.id],
    );
    return rows[0];
  });
}
