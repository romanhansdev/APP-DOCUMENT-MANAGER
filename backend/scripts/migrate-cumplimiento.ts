import { readdir, readFile } from 'node:fs/promises';
import * as path from "node:path";
import * as pg from "pg";

/**
 * Aplica database/cumplimiento/*.sql en orden, una sola vez cada una, con el rol dueño (DATABASE_URL).
 * La API se conecta igual con DATABASE_URL pero cada transacción baja a `set local role dm_app` (sin BYPASSRLS).
 */
export async function migrar(url = process.env.DATABASE_URL) {
  if (!url) throw new Error('Falta DATABASE_URL');
  const ca = process.env.DATABASE_SSL_CA;
  const client = new pg.Client({ connectionString: url, ssl: ca ? { ca: await readFile(ca, 'utf8'), rejectUnauthorized: true } : undefined });
  await client.connect();
  try {
    await client.query('create table if not exists public.dm_migraciones (nombre text primary key, aplicada_en timestamptz not null default now())');
    const dir = path.join(__dirname, '..', 'database', 'cumplimiento');
    const archivos = (await readdir(dir)).filter((f) => f.endsWith('.sql')).sort();
    for (const f of archivos) {
      const ya = await client.query('select 1 from public.dm_migraciones where nombre = $1', [f]);
      if (ya.rowCount) continue;
      const sql = await readFile(path.join(dir, f), 'utf8');
      await client.query('begin');
      await client.query(sql);
      await client.query('insert into public.dm_migraciones (nombre) values ($1)', [f]);
      await client.query('commit');
      console.log(`migración aplicada: ${f}`);
    }
  } catch (e) {
    await client.query('rollback').catch(() => {});
    throw e;
  } finally {
    await client.end();
  }
}

if (typeof require !== 'undefined' && require.main === module) {
  migrar().catch((e) => {
    console.error(e);
    process.exit(1);
  });
}
