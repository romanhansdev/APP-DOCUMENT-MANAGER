import { withActor, type Actor } from "../db";
import { canonical, sha256 } from "../crypto";
import { conflicto, noEncontrado } from "../errors";
import { auditar } from "../audit";
import { exigirTrabajador, exigirUsuario } from "../permisos";
import { generarPdf } from "../pdf";
import { enviarCorreo } from "../mail";
import { formatearRut } from "../rut";
import { emitirDocumento, nuevoFolio, registrarFirma, seccionEvidencia, verificarClave, type ContextoRed } from "./firma";
import { obtenerEmpresa } from "./empresas";

export const CONSENTIMIENTO_VERSION = "anexo-consentimiento-v1-2026-12";

/** Texto del anexo (DOC-05). Revisar con abogado laboral antes de producción. */
export function textoConsentimiento(empresa: string) {
  return [
    `Por el presente anexo, el trabajador acepta expresamente que ${empresa} utilice el sistema Document Manager para`,
    "emitir, firmar y almacenar en formato electrónico los comprobantes de entrega de elementos de protección personal",
    "y los registros de asistencia a charlas de seguridad, conforme al Dictamen N° 789/15 de la Dirección del Trabajo.",
    "El trabajador firmará siempre con su propia clave personal, que la empresa no conoce ni administra.",
    "Cada documento firmado se enviará automáticamente a su correo electrónico personal.",
    "La Dirección del Trabajo podrá consultar estos documentos en cualquier momento a través del portal de fiscalización.",
    "El trabajador puede revocar este consentimiento en cualquier momento; desde entonces sus documentos se emitirán en papel.",
  ].join(" ");
}

/** El trabajador acepta el anexo con su clave (firma electrónica). */
export async function aceptarConsentimiento(actor: Actor, clave: string, red: ContextoRed) {
  const a = exigirTrabajador(actor);
  return withActor(a, async (tx) => {
    await verificarClave(tx, a.id, clave);
    const vigente = await tx.query("select id from dm.consentimientos where trabajador_id = $1 and revocado_en is null", [a.id]);
    if (vigente.rowCount) throw conflicto("Ya existe un consentimiento vigente; revócalo antes de cambiarlo");
    const empresa = await obtenerEmpresa(tx);
    const { rows: w } = await tx.query("select id, rut, nombre, correo_personal from dm.trabajadores where id = $1", [a.id]);
    const texto = textoConsentimiento(empresa.razon_social);
    const { rows: c } = await tx.query("select gen_random_uuid() as id");
    const consentimientoId: string = c[0].id;
    const contenido = sha256(canonical({ version: CONSENTIMIENTO_VERSION, texto, empresa: empresa.rut, trabajador: w[0].rut }));
    const firma = await registrarFirma(tx, a, { objetoTipo: "consentimiento", objetoId: consentimientoId, decision: "firma", contenidoSha256: contenido }, red);
    const folio = await nuevoFolio(tx, "CON");
    const pdf = await generarPdf({
      titulo: "Anexo de consentimiento para documentación electrónica",
      folio,
      empresa: { razonSocial: empresa.razon_social, rut: formatearRut(empresa.rut) },
      secciones: [
        { titulo: "Trabajador", filas: [["Nombre", w[0].nombre], ["RUT", formatearRut(w[0].rut)], ["Correo personal", w[0].correo_personal]] },
        { titulo: "Texto aceptado", parrafo: texto },
        { titulo: "Versión", filas: [["Versión del texto", CONSENTIMIENTO_VERSION]] },
        seccionEvidencia(firma, w[0], red),
      ],
      pie: `Documento ${folio} · huella de contenido ${contenido}`,
    }, firma.firmado_en);
    const doc = await emitirDocumento(tx, a, { tipo: "consentimiento", objetoTipo: "consentimiento", objetoId: consentimientoId, trabajadorId: a.id, folio, pdf });
    await tx.query(
      `insert into dm.consentimientos (id, empresa_id, trabajador_id, modalidad, version_texto, documento_id) values ($1, $2, $3, 'electronica', $4, $5)`,
      [consentimientoId, a.empresaId, a.id, CONSENTIMIENTO_VERSION, doc.id],
    );
    await auditar(tx, "consentimiento.aceptado", { tipo: "consentimiento", id: consentimientoId }, { documento_id: doc.id }, red.ip);
    await enviarCorreo({
      para: w[0].correo_personal,
      asunto: `Copia de tu anexo de consentimiento ${folio}`,
      texto: `Adjuntamos copia del anexo que aceptaste. Huella SHA-256 del PDF: ${doc.sha256}`,
      adjuntos: [{ nombre: `${folio}.pdf`, contenido: pdf }],
    });
    return { consentimientoId, documentoId: doc.id, folio };
  });
}

/** El trabajador revoca su consentimiento: desde ahora todo se emite en papel. */
export async function revocarConsentimiento(actor: Actor, clave: string, red: ContextoRed) {
  const a = exigirTrabajador(actor);
  return withActor(a, async (tx) => {
    await verificarClave(tx, a.id, clave);
    const r = await tx.query(
      "update dm.consentimientos set revocado_en = now() where trabajador_id = $1 and revocado_en is null returning id",
      [a.id],
    );
    if (!r.rowCount) throw noEncontrado("No hay consentimiento vigente");
    await auditar(tx, "consentimiento.revocado", { tipo: "consentimiento", id: r.rows[0].id }, {}, red.ip);
  });
}

/** DOC-06: el trabajador no acepta la vía electrónica; RR.HH. registra la alternativa en papel. */
export async function registrarModalidadPapel(actor: Actor, trabajadorId: string, ip?: string) {
  const a = exigirUsuario(actor, "consentimientos.registrar_papel");
  return withActor(a, async (tx) => {
    const vigente = await tx.query("select id from dm.consentimientos where trabajador_id = $1 and revocado_en is null", [trabajadorId]);
    if (vigente.rowCount) throw conflicto("El trabajador ya tiene una modalidad vigente");
    const { rows } = await tx.query(
      `insert into dm.consentimientos (empresa_id, trabajador_id, modalidad, version_texto) values ($1, $2, 'papel', $3) returning id`,
      [a.empresaId, trabajadorId, CONSENTIMIENTO_VERSION],
    );
    await auditar(tx, "consentimiento.papel", { tipo: "consentimiento", id: rows[0].id }, { trabajador_id: trabajadorId }, ip);
    return { consentimientoId: rows[0].id };
  });
}
