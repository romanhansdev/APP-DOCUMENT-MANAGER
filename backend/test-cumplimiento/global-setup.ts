import pg from "pg";
import { rm } from "node:fs/promises";
import { migrar } from "../scripts/migrate-cumplimiento";

export default async function setup() {
  const base = process.env.TEST_DATABASE_ADMIN_URL ?? "postgres://postgres@localhost:5432/postgres?host=/tmp";
  const admin = new pg.Client({ connectionString: base });
  await admin.connect();
  await admin.query("drop database if exists dm_test with (force)");
  await admin.query("create database dm_test");
  await admin.end();
  await rm("/tmp/dm-test-storage", { recursive: true, force: true });
  await migrar(process.env.DATABASE_URL ?? "postgres://postgres@localhost:5432/dm_test?host=/tmp");
}
