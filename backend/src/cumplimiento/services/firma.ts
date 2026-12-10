import type { Actor, Tx } from "../db";
import { canonical, hmac, sha256, verifyPassword } from "../crypto";
import { noAutorizado } from "../errors";
import { getStorage } from "../storage";
import { auditar } from "../audit";
import { formatearRut } from "../rut";

export interface ContextoRed {
  ip?: string | null;
  userAgent?: string | null;
}

/** La firma exige volver a ingresar la clave personal del trabajador (DOC-09, DOC-10). */
export async function verificarClave(tx: Tx, trabajadorId: string, clave: string) {
  const { rows } = await tx.query("select clave_hash from dm.trabajadores where id = $1", [trabajadorId]);
  if (!(await verifyPassword(clave, rows[0]?.clave_hash))) {
    await auditar(tx, "firma.clave_incorrecta", { tipo: "trabajador", id: trabajadorId });
    throw noAutorizado("Clave de firma incorrecta");
  }
}

export interface Firma {
  id: string;
  firmado_en: Date;
  sello_hmac: string;
  contenido_sha256: string;
  decision: "firma" | "rechazo";
}

export async function registrarFirma(
  tx: Tx,
  actor: Extract<Actor, { tipo: "trabajador" }>,
  f: { objetoTipo: string; objetoId: string; decision: "firma" | "rechazo"; contenidoSha256: string; motivo?: string },
  red: ContextoRed,
): Promise<Firma> {
  // Hora e id se fijan antes de insertar para que el sello cubra la evidencia completa sin
  // necesidad de UPDATE (firmas es inmutable).
  const { rows: t } = await tx.query("select gen_random_uuid() as id, clock_timestamp() as ahora");
  const id: string = t[0].id;
  const firmadoEn: Date = t[0].ahora;
  const evidencia = {
    firma_id: id,
    empresa_id: actor.empresaId,
    trabajador_id: actor.id,
    objeto: `${f.objetoTipo}:${f.objetoId}`,
    decision: f.decision,
    contenido_sha256: f.contenidoSha256,
    firmado_en: firmadoEn.toISOString(),
    ip: red.ip ?? null,
  };
  const sello = hmac(canonical(evidencia));
  await tx.query(
    `insert into dm.firmas (id, empresa_id, trabajador_id, objeto_tipo, objeto_id, decision, contenido_sha256, firmado_en, ip, user_agent, metodo, sello_hmac)
     values ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, 'clave_trabajador', $11)`,
    [id, actor.empresaId, actor.id, f.objetoTipo, f.objetoId, f.decision, f.contenidoSha256, firmadoEn, red.ip ?? null, red.userAgent ?? null, sello],
  );
  await auditar(tx, f.decision === "firma" ? "firma.registrada" : "firma.rechazo", { tipo: f.objetoTipo, id: f.objetoId }, {
    firma_id: id,
    contenido_sha256: f.contenidoSha256,
    motivo: f.motivo,
  }, red.ip);
  return { id, firmado_en: firmadoEn, sello_hmac: sello, contenido_sha256: f.contenidoSha256, decision: f.decision };
}

/** Recalcula el sello de una firma guardada (verificación de integridad de la evidencia). */
export function selloValido(fila: {
  id: string; empresa_id: string; trabajador_id: string; objeto_tipo: string; objeto_id: string; decision: string;
  contenido_sha256: string; firmado_en: Date; ip: string | null; sello_hmac: string;
}): boolean {
  const evidencia = {
    firma_id: fila.id,
    empresa_id: fila.empresa_id,
    trabajador_id: fila.trabajador_id,
    objeto: `${fila.objeto_tipo}:${fila.objeto_id}`,
    decision: fila.decision,
    contenido_sha256: fila.contenido_sha256,
    firmado_en: new Date(fila.firmado_en).toISOString(),
    ip: fila.ip ?? null,
  };
  return hmac(canonical(evidencia)) === fila.sello_hmac;
}

export interface NuevoDocumento {
  tipo: "entrega_epp" | "charla" | "consentimiento" | "papel_para_firma" | "papel_escaneado" | "ratificacion";
  objetoTipo: string;
  objetoId: string;
  trabajadorId: string | null;
  folio: string;
  pdf: Buffer;
}

/** Guarda el PDF (sin sobrescribir) y registra su huella SHA-256 (DOC-08). */
export async function emitirDocumento(tx: Tx, actor: Exclude<Actor, { tipo: "anonimo" }>, d: NuevoDocumento) {
  const { rows: idr } = await tx.query("select gen_random_uuid() as id");
  const id: string = idr[0].id;
  const key = `${actor.empresaId}/${d.tipo}/${id}.pdf`;
  const hash = sha256(d.pdf);
  await getStorage().put(key, d.pdf);
  await tx.query(
    `insert into dm.documentos (id, empresa_id, tipo, objeto_tipo, objeto_id, trabajador_id, folio, storage_key, sha256, bytes, creado_por_tipo, creado_por)
     values ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12)`,
    [id, actor.empresaId, d.tipo, d.objetoTipo, d.objetoId, d.trabajadorId, d.folio, key, hash, d.pdf.length, actor.tipo,
      "id" in actor ? actor.id : null],
  );
  await auditar(tx, "documento.emitido", { tipo: "documento", id }, { tipo: d.tipo, folio: d.folio, sha256: hash });
  return { id, sha256: hash, storageKey: key };
}

export function seccionEvidencia(f: Firma, trabajador: { nombre: string; rut: string; correo?: string }, red: ContextoRed) {
  return {
    titulo: f.decision === "firma" ? "Firma electrónica simple del trabajador" : "Rechazo registrado por el trabajador",
    filas: [
      ["Firmante", `${trabajador.nombre}, RUT ${formatearRut(trabajador.rut)}`],
      ["Método", "Clave personal del trabajador (Ley 19.799, firma electrónica simple)"],
      ["Fecha y hora", `${f.firmado_en.toISOString()} (UTC) / ${fechaChile(f.firmado_en)} (Chile)`],
      ["IP de origen", red.ip ?? "no informada"],
      ["Huella del contenido", f.contenido_sha256],
      ["Sello de la firma", f.sello_hmac],
      ["Id de la firma", f.id],
    ] as [string, string][],
  };
}

export function fechaChile(d: Date): string {
  return new Intl.DateTimeFormat("es-CL", {
    timeZone: "America/Santiago", dateStyle: "short", timeStyle: "medium",
  }).format(d);
}

export async function nuevoFolio(tx: Tx, prefijo: string): Promise<string> {
  const { rows } = await tx.query("select nextval('dm.folio_seq') as n");
  return `${prefijo}-${String(rows[0].n).padStart(6, "0")}`;
}
