import * as pg from "pg";
import { config } from "./config";
import { desdePg } from "./errors";

export type Actor =
  | { tipo: "usuario"; id: string; empresaId: string; rol: Rol }
  | { tipo: "trabajador"; id: string; empresaId: string }
  | { tipo: "fiscalizador"; empresaId: string }
  | { tipo: "anonimo" };

export type Rol = "admin" | "rrhh" | "prevencionista" | "supervisor";

// Fechas (date) como texto ISO: evita corrimientos por zona horaria.
pg.types.setTypeParser(1082, (v: string) => v);

let pool: pg.Pool | undefined;
export function getPool(): pg.Pool {
  if (!pool) pool = new pg.Pool({ connectionString: config.databaseUrl, max: 10 });
  return pool;
}
export async function closePool() {
  await pool?.end();
  pool = undefined;
}

export type Tx = pg.PoolClient;

/**
 * Ejecuta fn en una transacción con el rol restringido dm_app y el contexto del actor.
 * RLS filtra por empresa con este contexto (SEG-01).
 */
export async function withActor<T>(actor: Actor, fn: (tx: Tx) => Promise<T>): Promise<T> {
  const client = await getPool().connect();
  try {
    await client.query("begin");
    await client.query("set local role dm_app");
    const empresaId = "empresaId" in actor ? actor.empresaId : "";
    const actorId = "id" in actor ? actor.id : "";
    const rol = actor.tipo === "usuario" ? actor.rol : "";
    await client.query(
      `select set_config('app.empresa_id', $1, true), set_config('app.actor_tipo', $2, true),
              set_config('app.actor_id', $3, true), set_config('app.rol', $4, true),
              set_config('app.asistencia_modo', $5, true)`,
      [empresaId, actor.tipo, actorId, rol, config.asistenciaModo],
    );
    const out = await fn(client);
    await client.query("commit");
    return out;
  } catch (e) {
    await client.query("rollback").catch(() => {});
    throw desdePg(e);
  } finally {
    client.release();
  }
}

/** Operaciones de plataforma (alta de empresas, migraciones, seeds). No usar desde la API pública. */
export async function withOwner<T>(fn: (tx: Tx) => Promise<T>): Promise<T> {
  const client = await getPool().connect();
  try {
    await client.query("begin");
    const out = await fn(client);
    await client.query("commit");
    return out;
  } catch (e) {
    await client.query("rollback").catch(() => {});
    throw desdePg(e);
  } finally {
    client.release();
  }
}
