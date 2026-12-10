import { PDFDocument, StandardFonts, rgb, type PDFFont, type PDFPage } from "pdf-lib";

export interface SeccionPdf {
  titulo: string;
  filas?: [string, string][];
  tabla?: { columnas: string[]; filas: string[][]; anchos?: number[] };
  parrafo?: string;
}

export interface DocumentoPdf {
  titulo: string;
  folio: string;
  empresa: { razonSocial: string; rut: string };
  secciones: SeccionPdf[];
  pie?: string;
}

// Las fuentes estándar usan WinAnsi: se reemplazan caracteres fuera de ese juego.
const seguro = (s: string) => s.replace(/[^\x20-\x7E\xA0-\xFF\n]/g, "?");

/** Genera un PDF determinista (fechas de metadatos fijas) a partir de datos estructurados. */
export async function generarPdf(d: DocumentoPdf, fechaMetadatos: Date): Promise<Buffer> {
  const doc = await PDFDocument.create();
  doc.setTitle(seguro(`${d.titulo} ${d.folio}`));
  doc.setProducer("Document Manager");
  doc.setCreator("Document Manager");
  doc.setCreationDate(fechaMetadatos);
  doc.setModificationDate(fechaMetadatos);
  const font = await doc.embedFont(StandardFonts.Helvetica);
  const bold = await doc.embedFont(StandardFonts.HelveticaBold);

  let page = doc.addPage([595, 842]);
  let y = 790;
  const margen = 50;
  const ancho = 595 - margen * 2;

  const nuevaPagina = () => {
    page = doc.addPage([595, 842]);
    y = 790;
  };
  const asegurar = (alto: number) => {
    if (y - alto < 60) nuevaPagina();
  };
  const texto = (s: string, opts: { size?: number; f?: PDFFont; x?: number; color?: [number, number, number] } = {}) => {
    const size = opts.size ?? 10;
    const f = opts.f ?? font;
    const lineas = envolver(seguro(s), f, size, ancho - ((opts.x ?? margen) - margen));
    for (const l of lineas) {
      asegurar(size + 4);
      page.drawText(l, { x: opts.x ?? margen, y, size, font: f, color: rgb(...(opts.color ?? [0.1, 0.1, 0.12])) });
      y -= size + 4;
    }
  };

  texto(d.empresa.razonSocial, { size: 9, color: [0.35, 0.37, 0.4] });
  texto(`RUT ${d.empresa.rut}`, { size: 9, color: [0.35, 0.37, 0.4] });
  y -= 8;
  texto(d.titulo, { size: 18, f: bold });
  texto(`Folio ${d.folio}`, { size: 11, color: [0.35, 0.37, 0.4] });
  y -= 10;

  for (const s of d.secciones) {
    asegurar(40);
    y -= 6;
    texto(s.titulo, { size: 12, f: bold });
    linea(page, margen, y + 6, ancho);
    y -= 4;
    for (const [k, v] of s.filas ?? []) {
      asegurar(16);
      page.drawText(seguro(k), { x: margen, y, size: 10, font: bold, color: rgb(0.25, 0.27, 0.3) });
      const lineas = envolver(seguro(v), font, 10, ancho - 160);
      for (const l of lineas) {
        asegurar(14);
        page.drawText(l, { x: margen + 160, y, size: 10, font });
        y -= 14;
      }
    }
    if (s.tabla) {
      // Tabla con bordes y celdas de varias líneas, como la hoja de papel que se usa en obra.
      const n = s.tabla.columnas.length;
      const pesos = s.tabla.anchos ?? s.tabla.columnas.map(() => 1);
      const total = pesos.reduce((a, b) => a + b, 0);
      const anchos = pesos.map((p) => (ancho * p) / total);
      const xs = anchos.map((_, i) => margen + anchos.slice(0, i).reduce((a, b) => a + b, 0));
      const fila = (celdas: string[], f: PDFFont, fondo?: [number, number, number]) => {
        const lineas = celdas.map((c, i) => envolver(seguro(c ?? ""), f, 8, anchos[i] - 6));
        const alto = Math.max(...lineas.map((l) => l.length)) * 10 + 6;
        asegurar(alto + 2);
        const top = y + 10;
        for (let i = 0; i < n; i++) {
          page.drawRectangle({
            x: xs[i], y: top - alto, width: anchos[i], height: alto,
            borderColor: rgb(0.55, 0.57, 0.6), borderWidth: 0.5,
            color: fondo ? rgb(...fondo) : undefined,
          });
          lineas[i].forEach((l, k) => page.drawText(l, { x: xs[i] + 3, y: top - 10 - k * 10, size: 8, font: f }));
        }
        y -= alto;
      };
      fila(s.tabla.columnas, bold, [0.85, 0.86, 0.88]);
      for (const f of s.tabla.filas) fila(f, font);
      y -= 6;
    }
    if (s.parrafo) texto(s.parrafo, { size: 10 });
  }

  if (d.pie) {
    const pie = seguro(d.pie);
    for (const p of doc.getPages()) {
      p.drawText(envolver(pie, font, 7, ancho)[0] ?? "", { x: margen, y: 30, size: 7, font, color: rgb(0.45, 0.47, 0.5) });
    }
  }
  return Buffer.from(await doc.save({ useObjectStreams: false }));
}

function linea(page: PDFPage, x: number, y: number, w: number) {
  page.drawLine({ start: { x, y }, end: { x: x + w, y }, thickness: 0.5, color: rgb(0.8, 0.8, 0.82) });
}

function envolver(s: string, f: PDFFont, size: number, max: number): string[] {
  const out: string[] = [];
  for (const parrafo of s.split("\n")) {
    let actual = "";
    for (const palabra of parrafo.split(/\s+/)) {
      const prueba = actual ? `${actual} ${palabra}` : palabra;
      if (f.widthOfTextAtSize(prueba, size) > max && actual) {
        out.push(actual);
        actual = palabra;
      } else actual = prueba;
    }
    out.push(actual);
  }
  return out;
}
