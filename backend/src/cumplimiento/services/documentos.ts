import { z } from "zod";
import { withActor, type Actor } from "../db";
import { conflicto, noEncontrado } from "../errors";
import { auditar } from "../audit";
import { exigirLectorDocumentos, exigirTrabajador } from "../permisos";
import { leerVerificado } from "../storage";
import { generarPdf } from "../pdf";
import { sha256 } from "../crypto";
import { formatearRut, normalizarRut } from "../rut";
import { enviarCorreo } from "../mail";
import { emitirDocumento, fechaChile, nuevoFolio, registrarFirma, seccionEvidencia, selloValido, verificarClave, type ContextoRed } from "./firma";
import { obtenerEmpresa } from "./empresas";

// DOC-02: sin límites por fecha, volumen ni tipo. Se pagina por cursor, sin tope del rango.
export const FiltroDocumentos = z.object({
  q: z.string().max(200).optional(),
  tipo: z.enum(["entrega_epp", "charla", "consentimiento", "papel_para_firma", "papel_escaneado", "ratificacion"]).optional(),
  desde: z.iso.date().optional(),
  hasta: z.iso.date().optional(),
  cursor: z.string().optional(),
  limite: z.coerce.number().int().min(1).max(500).default(100),
});

const accionLectura = (a: Exclude<Actor, { tipo: "anonimo" }>) => (a.tipo === "fiscalizador" ? "fiscalizador." : "documento.");

export async function listarDocumentos(actor: Actor, filtro: unknown) {
  const a = exigirLectorDocumentos(actor);
  const f = FiltroDocumentos.parse(filtro ?? {});
  const rutQ = f.q ? normalizarRut(f.q) : null;
  let cursorFecha: string | null = null;
  let cursorId: string | null = null;
  if (f.cursor) [cursorFecha, cursorId] = Buffer.from(f.cursor, "base64url").toString().split("|");
  return withActor(a, async (tx) => {
    const { rows } = await tx.query(
      `select d.id, d.tipo, d.folio, d.sha256, d.bytes, d.creado_en, d.objeto_tipo, d.objeto_id,
              t.id as trabajador_id, t.rut as trabajador_rut, t.nombre as trabajador_nombre
       from dm.documentos d left join dm.trabajadores t on t.id = d.trabajador_id
       where ($1::text is null or t.nombre ilike '%' || $1 || '%' or t.rut = $2 or d.folio ilike $1 || '%')
         and ($3::text is null or d.tipo = $3)
         and ($4::date is null or d.creado_en >= ($4::date at time zone 'America/Santiago'))
         and ($5::date is null or d.creado_en < (($5::date + 1) at time zone 'America/Santiago'))
         and ($6::timestamptz is null or (d.creado_en, d.id) < ($6::timestamptz, $7::uuid))
       order by d.creado_en desc, d.id desc
       limit $8`,
      [f.q ?? null, rutQ, f.tipo ?? null, f.desde ?? null, f.hasta ?? null, cursorFecha, cursorId, f.limite + 1],
    );
    const hayMas = rows.length > f.limite;
    const items = rows.slice(0, f.limite);
    const ultimo = items[items.length - 1];
    if (a.tipo === "fiscalizador") await auditar(tx, "fiscalizador.consulta", undefined, { filtro: { ...f, cursor: undefined }, resultados: items.length });
    return {
      items,
      siguienteCursor: hayMas && ultimo ? Buffer.from(`${new Date(ultimo.creado_en).toISOString()}|${ultimo.id}`).toString("base64url") : null,
    };
  });
}

/** Descarga con verificación de huella (DOC-08) y registro de cada acceso. */
export async function descargarDocumento(actor: Actor, documentoId: string, ip?: string) {
  const a = exigirLectorDocumentos(actor);
  return withActor(a, async (tx) => {
    const { rows } = await tx.query("select id, folio, storage_key, sha256 from dm.documentos where id = $1", [documentoId]);
    if (!rows[0]) throw noEncontrado("Documento no encontrado");
    try {
      const pdf = await leerVerificado(rows[0].storage_key, rows[0].sha256);
      await auditar(tx, `${accionLectura(a)}documento_descargado`, { tipo: "documento", id: documentoId }, {}, ip);
      return { pdf, nombre: `${rows[0].folio}.pdf`, sha256: rows[0].sha256 as string };
    } catch (e) {
      await auditar(tx, "documento.integridad_fallida", { tipo: "documento", id: documentoId }, {}, ip);
      throw e;
    }
  });
}

/** DOC-04: hoja de verificación imprimible (certificación) de un documento y sus firmas. */
export async function certificadoDocumento(actor: Actor, documentoId: string, ip?: string) {
  const a = exigirLectorDocumentos(actor);
  return withActor(a, async (tx) => {
    const empresa = await obtenerEmpresa(tx);
    const { rows } = await tx.query(
      `select d.*, t.nombre as trabajador_nombre, t.rut as trabajador_rut from dm.documentos d
       left join dm.trabajadores t on t.id = d.trabajador_id where d.id = $1`,
      [documentoId],
    );
    const d = rows[0];
    if (!d) throw noEncontrado("Documento no encontrado");
    let integro = true;
    try {
      await leerVerificado(d.storage_key, d.sha256);
    } catch {
      integro = false;
    }
    const { rows: firmas } = await tx.query(
      `select * from dm.firmas where objeto_id = $1 or (objeto_tipo = 'ratificacion' and objeto_id = $2) order by firmado_en`,
      [d.objeto_id, d.id],
    );
    const ahora = new Date();
    const pdf = await generarPdf({
      titulo: "Certificado de verificación de documento electrónico",
      folio: `VER-${d.folio}`,
      empresa: { razonSocial: empresa.razon_social, rut: formatearRut(empresa.rut) },
      secciones: [
        {
          titulo: "Documento",
          filas: [
            ["Folio", d.folio], ["Tipo", d.tipo], ["Emitido", `${fechaChile(new Date(d.creado_en))} (Chile)`],
            ["Trabajador", d.trabajador_nombre ? `${d.trabajador_nombre}, RUT ${formatearRut(d.trabajador_rut)}` : "-"],
            ["Huella SHA-256 registrada", d.sha256], ["Tamaño", `${d.bytes} bytes`],
            ["Resultado de la verificación", integro ? "ÍNTEGRO: el archivo coincide con su huella" : "ALTERADO: el archivo no coincide con su huella"],
          ],
        },
        {
          titulo: "Firmas asociadas",
          tabla: {
            columnas: ["Tipo", "Decisión", "Fecha (Chile)", "Sello válido"],
            filas: firmas.map((f) => [f.objeto_tipo, f.decision, fechaChile(new Date(f.firmado_en)), selloValido(f) ? "Sí" : "No"]),
          },
        },
        { titulo: "Verificación", parrafo: `Verificado el ${fechaChile(ahora)} (Chile) por ${a.tipo === "fiscalizador" ? "acceso de fiscalización" : "la empresa"}. Para verificar por su cuenta, calcule el SHA-256 del PDF original y compárelo con la huella registrada.` },
      ],
    }, ahora);
    await auditar(tx, `${accionLectura(a)}certificado_emitido`, { tipo: "documento", id: documentoId }, { integro }, ip);
    return { pdf, nombre: `VER-${d.folio}.pdf`, integro };
  });
}

/** DOC-04: el trabajador ratifica con su clave un documento ya firmado (p. ej., ante fiscalización). */
export async function ratificarDocumento(actor: Actor, documentoId: string, clave: string, red: ContextoRed) {
  const a = exigirTrabajador(actor);
  return withActor(a, async (tx) => {
    await verificarClave(tx, a.id, clave);
    const { rows } = await tx.query("select id, folio, sha256, tipo, storage_key from dm.documentos where id = $1 and trabajador_id = $2", [documentoId, a.id]);
    const d = rows[0];
    if (!d) throw noEncontrado("Documento no encontrado");
    if (d.tipo === "ratificacion") throw conflicto("No se puede ratificar una ratificación");
    await leerVerificado(d.storage_key, d.sha256);
    const empresa = await obtenerEmpresa(tx);
    const { rows: w } = await tx.query("select nombre, rut, correo_personal from dm.trabajadores where id = $1", [a.id]);
    const firma = await registrarFirma(tx, a, { objetoTipo: "ratificacion", objetoId: d.id, decision: "firma", contenidoSha256: d.sha256 }, red);
    const folio = await nuevoFolio(tx, "RAT");
    const pdf = await generarPdf({
      titulo: "Ratificación de documento firmado electrónicamente",
      folio,
      empresa: { razonSocial: empresa.razon_social, rut: formatearRut(empresa.rut) },
      secciones: [
        { titulo: "Documento ratificado", filas: [["Folio", d.folio], ["Huella SHA-256", d.sha256]] },
        { titulo: "Declaración", parrafo: "El trabajador declara que el documento indicado corresponde al que firmó y ratifica su contenido." },
        seccionEvidencia(firma, w[0], red),
      ],
    }, firma.firmado_en);
    const doc = await emitirDocumento(tx, a, { tipo: "ratificacion", objetoTipo: "documento", objetoId: d.id, trabajadorId: a.id, folio, pdf });
    await enviarCorreo({ para: w[0].correo_personal, asunto: `Copia de tu ratificación ${folio}`, texto: `Huella SHA-256: ${doc.sha256}`, adjuntos: [{ nombre: `${folio}.pdf`, contenido: pdf }] });
    return { documentoId: doc.id, folio };
  });
}

export const huella = sha256;
