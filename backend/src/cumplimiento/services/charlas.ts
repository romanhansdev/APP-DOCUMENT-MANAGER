import { z } from "zod";
import { withActor, type Actor, type Tx } from "../db";
import { canonical, sha256 } from "../crypto";
import { conflicto, invalido, noEncontrado } from "../errors";
import { auditar } from "../audit";
import { exigirLectorDocumentos, exigirTrabajador, exigirUsuario } from "../permisos";
import { generarPdf, type DocumentoPdf } from "../pdf";
import { enviarCorreo } from "../mail";
import { formatearRut } from "../rut";
import { config } from "../config";
import { emitirDocumento, fechaChile, nuevoFolio, registrarFirma, seccionEvidencia, verificarClave, type ContextoRed } from "./firma";
import { obtenerEmpresa } from "./empresas";

// CHA-02: la charla no tiene horas de inicio/fin ni duración. Acredita asistencia, no jornada.
export const CharlaInput = z
  .object({
    tema: z.string().min(3).max(200),
    contenido: z.string().max(5000).optional(),
    relator: z.string().max(200).optional(),
    modalidad: z.enum(["presencial", "remota"]),
    lugar: z.string().max(200).optional(),
    obra: z.string().min(2).max(200),
    fecha: z.iso.date(),
    trabajadorIds: z.array(z.uuid()).min(1).max(500),
  })
  .refine((d) => d.modalidad !== "presencial" || (d.relator?.trim() && d.lugar?.trim()), {
    message: "Las charlas presenciales requieren relator y lugar",
  });

function contenidoCharla(c: { folio: string; tema: string; contenido: string | null; relator: string | null; modalidad: string; lugar: string | null; obra: string; fecha: string }, empresaRut: string) {
  return { tipo: "charla", folio: c.folio, empresa: empresaRut, tema: c.tema, contenido: c.contenido ?? "", relator: c.relator ?? "", modalidad: c.modalidad, lugar: c.lugar ?? "", obra: c.obra, fecha: c.fecha };
}

export async function crearCharla(actor: Actor, input: unknown, ip?: string) {
  const a = exigirUsuario(actor, "charlas.gestionar");
  const d = CharlaInput.parse(input);
  return withActor(a, async (tx) => {
    const empresa = await obtenerEmpresa(tx);
    const folio = await nuevoFolio(tx, "CH");
    const base = { folio, tema: d.tema, contenido: d.contenido ?? null, relator: d.relator ?? null, modalidad: d.modalidad, lugar: d.lugar ?? null, obra: d.obra, fecha: d.fecha };
    const contenidoSha = sha256(canonical(contenidoCharla(base, empresa.rut)));
    const { rows } = await tx.query(
      `insert into dm.charlas (empresa_id, folio, tema, contenido, relator, modalidad, lugar, obra, fecha, creada_por, contenido_sha256)
       values ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11) returning id`,
      [a.empresaId, folio, d.tema, base.contenido, base.relator, d.modalidad, base.lugar, d.obra, d.fecha, a.id, contenidoSha],
    );
    const charlaId: string = rows[0].id;
    const asistentes = [];
    for (const tid of new Set(d.trabajadorIds)) {
      const { rows: tw } = await tx.query(
        "select id, nombre, correo_personal, dm.consentimiento_electronico(id) as electronico from dm.trabajadores where id = $1 and activo",
        [tid],
      );
      if (!tw[0]) throw noEncontrado(`Trabajador ${tid} no encontrado`);
      const modalidad = tw[0].electronico ? "electronica" : "papel";
      await tx.query(
        "insert into dm.charla_asistentes (empresa_id, charla_id, trabajador_id, modalidad, estado) values ($1, $2, $3, $4, $5)",
        [a.empresaId, charlaId, tid, modalidad, modalidad === "electronica" ? "pendiente" : "papel_pendiente"],
      );
      asistentes.push({ trabajadorId: tid, modalidad });
      if (modalidad === "electronica") {
        await enviarCorreo({
          para: tw[0].correo_personal,
          asunto: `Confirma tu asistencia a la charla "${d.tema}" (${folio})`,
          texto: `Hola ${tw[0].nombre}: firma tu asistencia en la app Document Manager (opción "Soy trabajador")`,
        });
      }
    }
    await auditar(tx, "charla.creada", { tipo: "charla", id: charlaId }, { folio, asistentes: asistentes.length, contenido_sha256: contenidoSha }, ip);
    return { id: charlaId, folio, asistentes };
  });
}

async function cargarCharla(tx: Tx, id: string) {
  const { rows } = await tx.query("select * from dm.charlas where id = $1", [id]);
  if (!rows[0]) throw noEncontrado("Charla no encontrada");
  return rows[0];
}

function pdfCharla(c: Awaited<ReturnType<typeof cargarCharla>>, empresa: { razon_social: string; rut: string }, extra: DocumentoPdf["secciones"], titulo: string, folio: string): DocumentoPdf {
  return {
    titulo,
    folio,
    empresa: { razonSocial: empresa.razon_social, rut: formatearRut(empresa.rut) },
    secciones: [
      {
        titulo: "Charla",
        filas: [
          ["Tema", c.tema], ["Fecha", String(c.fecha)], ["Obra", c.obra], ["Modalidad", c.modalidad],
          ["Relator", c.relator ?? "-"], ["Lugar", c.lugar ?? "-"],
        ],
      },
      ...(c.contenido ? [{ titulo: "Contenido", parrafo: c.contenido as string }] : []),
      ...extra,
    ],
    pie: `${folio} · Registro de asistencia a charla; no acredita jornada ni horas trabajadas.`,
  };
}

export async function listarCharlas(actor: Actor) {
  const a = exigirLectorDocumentos(actor);
  return withActor(a, async (tx) => {
    const { rows } = await tx.query(
      `select c.id, c.folio, c.tema, c.relator, c.modalidad, c.lugar, c.obra, c.fecha, c.anulada_en, c.motivo_anulacion,
              count(ca.id)::int as asistentes,
              count(ca.id) filter (where ca.estado in ('firmada', 'papel_registrada'))::int as confirmados,
              json_agg(json_build_object('trabajador_id', ca.trabajador_id, 'estado', ca.estado, 'documento_id', ca.documento_id)) filter (where ca.id is not null) as detalle
       from dm.charlas c left join dm.charla_asistentes ca on ca.charla_id = c.id
       group by c.id order by c.fecha desc, c.folio desc`,
    );
    // Un trabajador solo ve las charlas a las que fue convocado.
    return a.tipo === "trabajador" ? rows.filter((r) => r.detalle?.length) : rows;
  });
}

export async function responderCharla(actor: Actor, charlaId: string, r: { clave: string; decision: "firma" | "rechazo"; motivo?: string }, red: ContextoRed) {
  const a = exigirTrabajador(actor);
  if (r.decision === "rechazo" && !r.motivo?.trim()) throw invalido("Indica el motivo");
  return withActor(a, async (tx) => {
    await verificarClave(tx, a.id, r.clave);
    const c = await cargarCharla(tx, charlaId);
    if (c.anulada_en) throw conflicto("La charla fue anulada; no se puede firmar");
    const { rows: as } = await tx.query(
      `select ca.*, t.rut, t.nombre, t.correo_personal from dm.charla_asistentes ca join dm.trabajadores t on t.id = ca.trabajador_id
       where ca.charla_id = $1 and ca.trabajador_id = $2`,
      [charlaId, a.id],
    );
    const asis = as[0];
    if (!asis) throw noEncontrado("No estás convocado a esta charla");
    if (asis.estado !== "pendiente" || asis.modalidad !== "electronica") throw conflicto("La asistencia no está pendiente de firma");
    const empresa = await obtenerEmpresa(tx);
    const contenidoSha = sha256(canonical(contenidoCharla(c, empresa.rut)));
    if (contenidoSha !== c.contenido_sha256) throw conflicto("El contenido de la charla cambió; no se puede firmar");
    const firma = await registrarFirma(tx, a, { objetoTipo: "charla_asistente", objetoId: asis.id, decision: r.decision, contenidoSha256: contenidoSha, motivo: r.motivo }, red);
    const folio = `${c.folio}-${formatearRut(asis.rut).replace(/\./g, "")}`;
    const extra: DocumentoPdf["secciones"] = [
      { titulo: "Asistente", filas: [["Nombre", asis.nombre], ["RUT", formatearRut(asis.rut)]] },
      seccionEvidencia(firma, { nombre: asis.nombre, rut: asis.rut }, red),
    ];
    if (r.motivo) extra.push({ titulo: "Observación del trabajador", parrafo: r.motivo });
    const pdf = await generarPdf(pdfCharla(c, empresa, extra, "Registro de asistencia a charla de seguridad", folio), firma.firmado_en);
    const doc = await emitirDocumento(tx, a, { tipo: "charla", objetoTipo: "charla_asistente", objetoId: asis.id, trabajadorId: a.id, folio, pdf });
    await tx.query("update dm.charla_asistentes set estado = $1, documento_id = $2, motivo_rechazo = $3 where id = $4", [
      r.decision === "firma" ? "firmada" : "rechazada", doc.id, r.motivo ?? null, asis.id,
    ]);
    await enviarCorreo({
      para: asis.correo_personal,
      asunto: `Copia de tu registro de charla ${c.folio}`,
      texto: `Adjuntamos tu registro firmado. Huella SHA-256 del PDF: ${doc.sha256}`,
      adjuntos: [{ nombre: `${folio}.pdf`, contenido: pdf }],
    });
    await auditar(tx, "correo.copia_enviada", { tipo: "documento", id: doc.id }, { destino: "correo_personal" }, red.ip);
    return { documentoId: doc.id, sha256: doc.sha256 };
  });
}

export async function registrarPapelCharla(actor: Actor, charlaId: string, trabajadorId: string, pdfEscaneado: Buffer, ip?: string) {
  const a = exigirUsuario(actor, "papel.registrar");
  if (pdfEscaneado.subarray(0, 5).toString() !== "%PDF-") throw invalido("El archivo debe ser un PDF");
  return withActor(a, async (tx) => {
    const c = await cargarCharla(tx, charlaId);
    const { rows } = await tx.query("select id, estado from dm.charla_asistentes where charla_id = $1 and trabajador_id = $2", [charlaId, trabajadorId]);
    if (!rows[0]) throw noEncontrado("Asistente no encontrado");
    if (rows[0].estado !== "papel_pendiente") throw conflicto("La asistencia no está pendiente de registro en papel");
    const doc = await emitirDocumento(tx, a, { tipo: "papel_escaneado", objetoTipo: "charla_asistente", objetoId: rows[0].id, trabajadorId, folio: c.folio, pdf: pdfEscaneado });
    await tx.query("update dm.charla_asistentes set estado = 'papel_registrada', documento_id = $1 where id = $2", [doc.id, rows[0].id]);
    await auditar(tx, "charla.papel_registrado", { tipo: "charla", id: charlaId }, { trabajador_id: trabajadorId, documento_id: doc.id }, ip);
    return { documentoId: doc.id };
  });
}

/** CHA-01: lista de asistencia exportable a PDF, con la huella de cada firma individual. */
export async function exportarListaCharla(actor: Actor, charlaId: string) {
  const a = exigirLectorDocumentos(actor);
  if (a.tipo === "trabajador") throw invalido("Disponible para la empresa y el fiscalizador");
  return withActor(a, async (tx) => {
    const c = await cargarCharla(tx, charlaId);
    const empresa = await obtenerEmpresa(tx);
    const { rows } = await tx.query(
      `select t.nombre, t.rut, ca.estado, ca.modalidad, d.sha256, f.firmado_en
       from dm.charla_asistentes ca join dm.trabajadores t on t.id = ca.trabajador_id
       left join dm.documentos d on d.id = ca.documento_id
       left join dm.firmas f on f.objeto_tipo = 'charla_asistente' and f.objeto_id = ca.id
       where ca.charla_id = $1 order by t.nombre`,
      [charlaId],
    );
    const pdf = await generarPdf(pdfCharla(c, empresa, [{
      titulo: "Asistentes",
      tabla: {
        columnas: ["Nombre", "RUT", "Estado", "Firmado (Chile)", "Huella PDF"],
        filas: rows.map((r) => [r.nombre, formatearRut(r.rut), r.estado, r.firmado_en ? fechaChile(new Date(r.firmado_en)) : "-", r.sha256 ? `${r.sha256.slice(0, 12)}...` : "-"]),
      },
    }], "Lista de asistencia a charla de seguridad", c.folio), new Date());
    await auditar(tx, "charla.lista_exportada", { tipo: "charla", id: charlaId });
    return { pdf, nombre: `${c.folio}-lista.pdf` };
  });
}

/** Una charla nunca se borra: se anula con motivo. Lo ya firmado se conserva tal cual. */
export async function anularCharla(actor: Actor, charlaId: string, motivo: string, ip?: string) {
  const a = exigirUsuario(actor, "registros.anular");
  if ((motivo ?? "").trim().length < 5) throw invalido("Indica el motivo de la anulación");
  return withActor(a, async (tx) => {
    const { rows } = await tx.query("select id, folio, anulada_en from dm.charlas where id = $1", [charlaId]);
    if (!rows[0]) throw noEncontrado("Charla no encontrada");
    if (rows[0].anulada_en) throw conflicto("La charla ya está anulada");
    await tx.query("update dm.charlas set anulada_en = now(), anulada_por = $1, motivo_anulacion = $2 where id = $3", [a.id, motivo.trim(), charlaId]);
    await auditar(tx, "charla.anulada", { tipo: "charla", id: charlaId }, { folio: rows[0].folio, motivo: motivo.trim() }, ip);
    return { ok: true, folio: rows[0].folio as string };
  });
}
