import { z } from "zod";
import { withActor, type Actor, type Tx } from "../db";
import { canonical, sha256 } from "../crypto";
import { conflicto, invalido, noEncontrado } from "../errors";
import { auditar } from "../audit";
import { exigirTrabajador, exigirUsuario } from "../permisos";
import { generarPdf, type DocumentoPdf } from "../pdf";
import { enviarCorreo } from "../mail";
import { formatearRut } from "../rut";
import { config } from "../config";
import { emitirDocumento, nuevoFolio, registrarFirma, seccionEvidencia, verificarClave, type ContextoRed } from "./firma";
import { obtenerEmpresa } from "./empresas";

export const EntregaInput = z.object({
  trabajadorId: z.uuid(),
  obra: z.string().min(2).max(200),
  fecha: z.iso.date(),
  items: z
    .array(z.object({ eppId: z.uuid().optional(), descripcion: z.string().min(2).max(200), cantidad: z.number().int().positive().max(1000), observacion: z.string().max(300).optional() }))
    .min(1)
    .max(50),
});

export async function crearItemCatalogo(actor: Actor, d: { nombre: string; categoria?: string }, ip?: string) {
  const a = exigirUsuario(actor, "epp.catalogo");
  return withActor(a, async (tx) => {
    const { rows } = await tx.query(
      "insert into dm.epp_catalogo (empresa_id, nombre, categoria) values ($1, $2, $3) returning id, nombre, categoria",
      [a.empresaId, d.nombre, d.categoria ?? null],
    );
    await auditar(tx, "epp.catalogo_creado", { tipo: "epp", id: rows[0].id }, { nombre: d.nombre }, ip);
    return rows[0];
  });
}

export async function listarCatalogo(actor: Actor) {
  const a = exigirUsuario(actor, "epp.entregar");
  return withActor(a, async (tx) => (await tx.query("select id, nombre, categoria from dm.epp_catalogo where activo order by nombre")).rows);
}

async function cargarEntrega(tx: Tx, id: string) {
  const { rows } = await tx.query(
    `select e.*, t.rut as trabajador_rut, t.nombre as trabajador_nombre, t.correo_personal
     from dm.entregas_epp e join dm.trabajadores t on t.id = e.trabajador_id where e.id = $1`,
    [id],
  );
  if (!rows[0]) throw noEncontrado("Entrega no encontrada");
  const items = await tx.query("select descripcion, cantidad, observacion from dm.entrega_epp_items where entrega_id = $1 order by descripcion, cantidad", [id]);
  return { ...rows[0], items: items.rows as ItemEntrega[] };
}

type ItemEntrega = { descripcion: string; cantidad: number; observacion?: string | null };

function contenidoEntrega(e: { folio: string; obra: string; fecha: string | Date; entregado_por_nombre: string; items: ItemEntrega[] },
  empresaRut: string, trabajadorRut: string) {
  return {
    tipo: "entrega_epp",
    folio: e.folio,
    empresa: empresaRut,
    trabajador: trabajadorRut,
    obra: e.obra,
    fecha: typeof e.fecha === "string" ? e.fecha : e.fecha.toISOString().slice(0, 10),
    entregado_por: e.entregado_por_nombre,
    items: [...e.items]
      .sort((x, y) => x.descripcion.localeCompare(y.descripcion) || Number(x.cantidad) - Number(y.cantidad))
      .map((i) => ({ descripcion: i.descripcion, cantidad: Number(i.cantidad), observacion: i.observacion ?? "" })),
  };
}

function pdfEntrega(e: Awaited<ReturnType<typeof cargarEntrega>>, empresa: { razon_social: string; rut: string }, extra: DocumentoPdf["secciones"], contenidoSha: string): DocumentoPdf {
  return {
    titulo: "Comprobante de entrega de elementos de protección personal",
    folio: e.folio,
    empresa: { razonSocial: empresa.razon_social, rut: formatearRut(empresa.rut) },
    secciones: [
      {
        titulo: "Datos de la entrega",
        filas: [
          ["Trabajador", `${e.trabajador_nombre}, RUT ${formatearRut(e.trabajador_rut)}`],
          ["Empleador", `${empresa.razon_social}, RUT ${formatearRut(empresa.rut)}`],
          ["Obra", e.obra],
          ["Fecha de entrega", String(e.fecha)],
          ["Responsable de la entrega", e.entregado_por_nombre],
        ],
      },
      { titulo: "Elementos entregados", tabla: { columnas: ["Elemento", "Cantidad", "Observación"], filas: e.items.map((i: ItemEntrega) => [i.descripcion, String(i.cantidad), i.observacion ?? ""]) } },
      ...extra,
    ],
    pie: `Comprobante ${e.folio} · huella de contenido ${contenidoSha}`,
  };
}

/** EPP-01: registra la entrega. Sin consentimiento electrónico vigente se va por la vía en papel (DOC-05/06). */
export async function crearEntrega(actor: Actor, input: unknown, ip?: string) {
  const a = exigirUsuario(actor, "epp.entregar");
  const d = EntregaInput.parse(input);
  return withActor(a, async (tx) => {
    const empresa = await obtenerEmpresa(tx);
    const { rows: tw } = await tx.query("select id, rut, nombre, correo_personal, activo from dm.trabajadores where id = $1", [d.trabajadorId]);
    if (!tw[0]?.activo) throw noEncontrado("Trabajador no encontrado");
    const { rows: u } = await tx.query("select nombre from dm.usuarios where id = $1", [a.id]);
    const { rows: c } = await tx.query("select dm.consentimiento_electronico($1) as ok", [d.trabajadorId]);
    const modalidad = c[0].ok ? "electronica" : "papel";
    const folio = await nuevoFolio(tx, "EPP");
    const contenido = contenidoEntrega({ folio, obra: d.obra, fecha: d.fecha, entregado_por_nombre: u[0].nombre, items: d.items }, empresa.rut, tw[0].rut);
    const contenidoSha = sha256(canonical(contenido));
    const { rows } = await tx.query(
      `insert into dm.entregas_epp (empresa_id, folio, trabajador_id, entregado_por, entregado_por_nombre, obra, fecha, modalidad, estado, contenido_sha256)
       values ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10) returning id`,
      [a.empresaId, folio, d.trabajadorId, a.id, u[0].nombre, d.obra, d.fecha, modalidad, modalidad === "electronica" ? "pendiente" : "papel_pendiente", contenidoSha],
    );
    const id: string = rows[0].id;
    for (const it of d.items) {
      await tx.query(
        "insert into dm.entrega_epp_items (empresa_id, entrega_id, epp_id, descripcion, cantidad, observacion) values ($1, $2, $3, $4, $5, $6)",
        [a.empresaId, id, it.eppId ?? null, it.descripcion, it.cantidad, it.observacion ?? null],
      );
    }
    await auditar(tx, "epp.entrega_creada", { tipo: "entrega_epp", id }, { folio, modalidad, contenido_sha256: contenidoSha }, ip);
    let documentoPapelId: string | undefined;
    if (modalidad === "papel") {
      const e = await cargarEntrega(tx, id);
      const pdf = await generarPdf(pdfEntrega(e, empresa, [{
        titulo: "Firma manuscrita del trabajador",
        filas: [["Firma", "_______________________________"], ["Fecha", "____ / ____ / ________"]],
      }], contenidoSha), new Date());
      documentoPapelId = (await emitirDocumento(tx, a, { tipo: "papel_para_firma", objetoTipo: "entrega_epp", objetoId: id, trabajadorId: d.trabajadorId, folio, pdf })).id;
    } else {
      await enviarCorreo({
        para: tw[0].correo_personal,
        asunto: `Tienes una entrega de EPP por firmar (${folio})`,
        texto: `Hola ${tw[0].nombre}: revisa y firma tu comprobante en la app Document Manager (opción "Soy trabajador")`,
      });
    }
    return { id, folio, modalidad, contenidoSha256: contenidoSha, documentoPapelId };
  });
}

export async function listarEntregas(actor: Actor, f: { estado?: string; trabajadorId?: string } = {}) {
  if (actor.tipo === "usuario") exigirUsuario(actor, "documentos.leer");
  else exigirTrabajador(actor);
  return withActor(actor, async (tx) => {
    const { rows } = await tx.query(
      `select e.id, e.folio, e.fecha, e.obra, e.estado, e.modalidad, e.entregado_por_nombre, e.documento_id, e.creada_en, e.anulada_en, e.motivo_anulacion,
              t.id as trabajador_id, t.rut as trabajador_rut, t.nombre as trabajador_nombre,
              (select json_agg(json_build_object('descripcion', i.descripcion, 'cantidad', i.cantidad)) from dm.entrega_epp_items i where i.entrega_id = e.id) as items
       from dm.entregas_epp e join dm.trabajadores t on t.id = e.trabajador_id
       where ($1::text is null or e.estado = $1) and ($2::uuid is null or e.trabajador_id = $2)
       order by e.creada_en desc`,
      [f.estado ?? null, f.trabajadorId ?? null],
    );
    return rows;
  });
}

/** El trabajador firma (o rechaza) su comprobante con su clave. Genera el PDF sellado y le envía copia. */
export async function responderEntrega(actor: Actor, entregaId: string, r: { clave: string; decision: "firma" | "rechazo"; motivo?: string }, red: ContextoRed) {
  const a = exigirTrabajador(actor);
  if (r.decision === "rechazo" && !r.motivo?.trim()) throw invalido("Indica el motivo del rechazo");
  return withActor(a, async (tx) => {
    await verificarClave(tx, a.id, r.clave);
    const e = await cargarEntrega(tx, entregaId);
    if (e.trabajador_id !== a.id) throw noEncontrado("Entrega no encontrada");
    if (e.anulada_en) throw conflicto("La entrega fue anulada; no se puede firmar");
    if (e.estado !== "pendiente" || e.modalidad !== "electronica") throw conflicto("La entrega no está pendiente de firma electrónica");
    const empresa = await obtenerEmpresa(tx);
    const contenidoSha = sha256(canonical(contenidoEntrega(e, empresa.rut, e.trabajador_rut)));
    if (contenidoSha !== e.contenido_sha256) throw conflicto("El contenido de la entrega cambió desde que se emitió; no se puede firmar");
    const firma = await registrarFirma(tx, a, { objetoTipo: "entrega_epp", objetoId: entregaId, decision: r.decision, contenidoSha256: contenidoSha, motivo: r.motivo }, red);
    const extra: DocumentoPdf["secciones"] = [seccionEvidencia(firma, { nombre: e.trabajador_nombre, rut: e.trabajador_rut }, red)];
    if (r.decision === "rechazo") extra.push({ titulo: "Motivo del rechazo", parrafo: r.motivo! });
    const pdf = await generarPdf(pdfEntrega(e, empresa, extra, contenidoSha), firma.firmado_en);
    const doc = await emitirDocumento(tx, a, { tipo: "entrega_epp", objetoTipo: "entrega_epp", objetoId: entregaId, trabajadorId: a.id, folio: e.folio, pdf });
    await tx.query("update dm.entregas_epp set estado = $1, documento_id = $2, motivo_rechazo = $3 where id = $4", [
      r.decision === "firma" ? "firmada" : "rechazada", doc.id, r.motivo ?? null, entregaId,
    ]);
    await enviarCorreo({
      para: e.correo_personal,
      asunto: `Copia de tu comprobante de EPP ${e.folio}`,
      texto: `Adjuntamos tu comprobante ${r.decision === "firma" ? "firmado" : "con el rechazo registrado"}. Huella SHA-256 del PDF: ${doc.sha256}`,
      adjuntos: [{ nombre: `${e.folio}.pdf`, contenido: pdf }],
    });
    await auditar(tx, "correo.copia_enviada", { tipo: "documento", id: doc.id }, { destino: "correo_personal" }, red.ip);
    return { documentoId: doc.id, sha256: doc.sha256, firmaId: firma.id };
  });
}

/** DOC-06: registra la copia escaneada de una entrega firmada a mano. */
export async function registrarPapelEntrega(actor: Actor, entregaId: string, pdfEscaneado: Buffer, ip?: string) {
  const a = exigirUsuario(actor, "papel.registrar");
  if (pdfEscaneado.subarray(0, 5).toString() !== "%PDF-") throw invalido("El archivo debe ser un PDF");
  return withActor(a, async (tx) => {
    const e = await cargarEntrega(tx, entregaId);
    if (e.estado !== "papel_pendiente") throw conflicto("La entrega no está pendiente de registro en papel");
    const doc = await emitirDocumento(tx, a, { tipo: "papel_escaneado", objetoTipo: "entrega_epp", objetoId: entregaId, trabajadorId: e.trabajador_id, folio: e.folio, pdf: pdfEscaneado });
    await tx.query("update dm.entregas_epp set estado = 'papel_registrada', documento_id = $1 where id = $2", [doc.id, entregaId]);
    await auditar(tx, "epp.papel_registrado", { tipo: "entrega_epp", id: entregaId }, { documento_id: doc.id }, ip);
    return { documentoId: doc.id, sha256: doc.sha256 };
  });
}

/** Una entrega de EPP nunca se borra: se anula con motivo. Lo ya firmado se conserva tal cual. */
export async function anularEntrega(actor: Actor, entregaId: string, motivo: string, ip?: string) {
  const a = exigirUsuario(actor, "registros.anular");
  if ((motivo ?? "").trim().length < 5) throw invalido("Indica el motivo de la anulación");
  return withActor(a, async (tx) => {
    const { rows } = await tx.query("select id, folio, anulada_en from dm.entregas_epp where id = $1", [entregaId]);
    if (!rows[0]) throw noEncontrado("Entrega no encontrada");
    if (rows[0].anulada_en) throw conflicto("La entrega ya está anulada");
    await tx.query("update dm.entregas_epp set anulada_en = now(), anulada_por = $1, motivo_anulacion = $2 where id = $3", [a.id, motivo.trim(), entregaId]);
    await auditar(tx, "epp.entrega_anulada", { tipo: "entrega_epp", id: entregaId }, { folio: rows[0].folio, motivo: motivo.trim() }, ip);
    return { ok: true, folio: rows[0].folio as string };
  });
}

/** Bodega registra la devolución de un elemento a su nombre (columnas "Fecha devolución" y "Firma de bodega"). */
export async function registrarDevolucion(actor: Actor, itemId: string, d: { fecha: string; observacion?: string }, ip?: string) {
  const a = exigirUsuario(actor, "epp.entregar");
  const fecha = z.iso.date().parse(d.fecha);
  return withActor(a, async (tx) => {
    const { rows } = await tx.query(
      `select i.id, i.descripcion, e.folio, e.estado, e.anulada_en from dm.entrega_epp_items i join dm.entregas_epp e on e.id = i.entrega_id where i.id = $1`,
      [itemId],
    );
    const it = rows[0];
    if (!it) throw noEncontrado("Elemento no encontrado");
    if (it.anulada_en) throw conflicto("La entrega fue anulada");
    if (!["firmada", "papel_registrada"].includes(it.estado)) throw conflicto("Solo se registra la devolución de una entrega firmada");
    const { rows: u } = await tx.query("select nombre from dm.usuarios where id = $1", [a.id]);
    const { rows: dv } = await tx.query(
      `insert into dm.devoluciones_epp (empresa_id, item_id, fecha, recibido_por, recibido_por_nombre, observacion)
       values ($1, $2, $3, $4, $5, $6) returning id, fecha, recibido_por_nombre, observacion`,
      [a.empresaId, itemId, fecha, a.id, u[0].nombre, d.observacion?.trim() || null],
    );
    await auditar(tx, "epp.devolucion_registrada", { tipo: "entrega_epp_item", id: itemId }, { folio: it.folio, elemento: it.descripcion, fecha }, ip);
    return dv[0];
  });
}

const ESTADO_FIRMA: Record<string, string> = {
  firmada: "Firmada con clave",
  rechazada: "Rechazada",
  pendiente: "Pendiente",
  papel_pendiente: "Papel pendiente",
  papel_registrada: "Firmada en papel",
};

/** Ficha "Control de EPP" del trabajador: la misma hoja que se usa en obra, armada desde las entregas firmadas. */
export async function fichaEpp(actor: Actor, trabajadorId: string) {
  if (actor.tipo === "usuario") exigirUsuario(actor, "documentos.leer");
  else exigirTrabajador(actor);
  return withActor(actor, async (tx) => {
    const { rows: tw } = await tx.query("select id, rut, nombre, cargo, fecha_ingreso, fecha_salida from dm.trabajadores where id = $1", [trabajadorId]);
    if (!tw[0]) throw noEncontrado("Trabajador no encontrado");
    const { rows } = await tx.query(
      `select i.id as item_id, i.descripcion as elemento, i.cantidad, i.observacion, e.id as entrega_id, e.folio, e.fecha as fecha_entrega,
              e.estado, e.anulada_en, e.documento_id, d.sha256 as documento_sha256,
              dv.fecha as fecha_devolucion, dv.recibido_por_nombre, dv.observacion as observacion_devolucion
       from dm.entrega_epp_items i
       join dm.entregas_epp e on e.id = i.entrega_id
       left join dm.documentos d on d.id = e.documento_id
       left join dm.devoluciones_epp dv on dv.item_id = i.id
       where e.trabajador_id = $1
       order by e.fecha, e.folio, i.descripcion`,
      [trabajadorId],
    );
    const empresa = await obtenerEmpresa(tx);
    return {
      empresa: { razonSocial: empresa.razon_social as string, rut: empresa.rut as string },
      trabajador: tw[0],
      filas: rows.map((r) => ({ ...r, firma: r.anulada_en ? "Anulada" : (ESTADO_FIRMA[r.estado] ?? r.estado) })),
    };
  });
}

export async function fichaEppPdf(actor: Actor, trabajadorId: string) {
  const f = await fichaEpp(actor, trabajadorId);
  const t = f.trabajador;
  const pdf = await generarPdf(
    {
      titulo: "Control de EPP",
      folio: `FICHA-${formatearRut(t.rut).replace(/\./g, "")}`,
      empresa: { razonSocial: f.empresa.razonSocial, rut: formatearRut(f.empresa.rut) },
      secciones: [
        {
          titulo: "Trabajador",
          filas: [
            ["Nombre", t.nombre],
            ["RUN", formatearRut(t.rut)],
            ["Cargo", t.cargo ?? ""],
            ["Fecha ingreso", t.fecha_ingreso ?? ""],
            ["Fecha salida", t.fecha_salida ?? ""],
          ],
        },
        {
          titulo: "Elementos",
          tabla: {
            columnas: ["Elemento", "Cant.", "Fecha entrega", "Firma trabajador", "Fecha devolución", "Firma de bodega", "Obs."],
            anchos: [1.3, 0.5, 1, 1.5, 1, 1.2, 1.3],
            filas: f.filas.map((r) => [
              r.elemento, String(r.cantidad), String(r.fecha_entrega), `${r.firma} (${r.folio})`,
              r.fecha_devolucion ? String(r.fecha_devolucion) : "", r.recibido_por_nombre ?? "",
              [r.observacion, r.observacion_devolucion].filter(Boolean).join(" / "),
            ]),
          },
        },
        { titulo: "Verificación", parrafo: "Cada entrega tiene su propio comprobante firmado por el trabajador con su clave personal, con huella SHA-256 verificable en el portal de fiscalización." },
      ],
    },
    new Date(),
  );
  return { pdf, nombre: `control-epp-${t.rut}.pdf` };
}
