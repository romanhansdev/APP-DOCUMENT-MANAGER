import type { Tx } from "./db";

export async function auditar(
  tx: Tx,
  accion: string,
  objeto?: { tipo: string; id?: string | null },
  detalle: Record<string, unknown> = {},
  ip?: string | null,
) {
  await tx.query("select dm.auditar($1, $2, $3, $4::jsonb, $5)", [
    accion,
    objeto?.tipo ?? null,
    objeto?.id ?? null,
    JSON.stringify(detalle),
    ip ?? null,
  ]);
}
