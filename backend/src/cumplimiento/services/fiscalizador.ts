import { withActor, withOwner, type Actor } from "../db";
import { hashPassword, token } from "../crypto";
import { auditar } from "../audit";
import { exigirUsuario } from "../permisos";
import { prohibido } from "../errors";

/**
 * DOC-01: el acceso del fiscalizador no tiene interruptor. La empresa solo puede rotar la
 * credencial (por ejemplo, si se filtró). La nueva credencial se muestra una sola vez.
 */
export async function rotarCredencialFiscalizador(actor: Actor, ip?: string) {
  const a = exigirUsuario(actor, "fiscalizador.rotar");
  const credencial = token(18);
  const hash = await hashPassword(credencial);
  await withActor(a, async (tx) => {
    await tx.query("select dm.fiscalizador_rotar($1)", [hash]);
    await auditar(tx, "fiscalizador.credencial_rotada", undefined, {}, ip);
  });
  return { credencial };
}

export async function estadoPortalFiscalizador(actor: Actor) {
  const a = exigirUsuario(actor, "fiscalizador.rotar");
  return withActor(a, async (tx) => {
    const { rows } = await tx.query("select rotada_en from dm.fiscalizador_accesos where empresa_id = dm.ctx_empresa()");
    const { rows: accesos } = await tx.query(
      `select ocurrido_en, accion, ip from dm.audit_log where accion like 'fiscalizador.%' order by id desc limit 50`,
    );
    return { activo: true, rotadaEn: rows[0]?.rotada_en ?? null, ultimosAccesos: accesos };
  });
}

/** Auditoría: visible para administradores y para el fiscalizador. */
export async function listarAuditoria(actor: Actor, f: { desdeId?: number; limite?: number } = {}) {
  if (actor.tipo === "usuario") exigirUsuario(actor, "auditoria.leer");
  else if (actor.tipo !== "fiscalizador") throw prohibido();
  return withActor(actor, async (tx) => {
    const { rows } = await tx.query(
      `select id, ocurrido_en, actor_tipo, actor_id, accion, objeto_tipo, objeto_id, detalle, hash, prev_hash
       from dm.audit_log where ($1::bigint is null or id < $1) order by id desc limit $2`,
      [f.desdeId ?? null, Math.min(f.limite ?? 200, 1000)],
    );
    return rows;
  });
}

/** Verifica la cadena de hashes completa (lectura; solo administradores). */
export async function verificarCadena(actor: Actor) {
  // El fiscalizador también puede comprobar que el registro de auditoría no fue alterado.
  if (actor.tipo !== "fiscalizador") exigirUsuario(actor, "auditoria.leer");
  return withOwner(async (tx) => {
    const { rows } = await tx.query("select count(*)::int as total, count(*) filter (where not ok)::int as fallas from dm.verificar_cadena_auditoria()");
    return { total: rows[0].total as number, integra: rows[0].fallas === 0 };
  });
}
