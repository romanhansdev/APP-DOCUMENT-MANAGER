// Lectura de la cédula de identidad en el servidor. La app lee la cédula con la cámara
// (sin enviar la imagen a internet) y manda aquí el texto del reverso para confirmarlo:
// se verifican los dígitos de control de la zona de lectura (OACI 9303, TD1) y el dígito
// verificador del RUN, y se avisa si el trabajador ya existe en RR.HH.
// Misma lógica que la app: lib/rr_hh/cedula/datos_cedula.dart.
import type { Actor } from "../db";
import { AppError, invalido } from "../errors";
import { dvRut, normalizarRut } from "../rut";
import { obtener } from "./registros";

export interface DatosCedula {
  run: string;
  nombres: string;
  apellidos: string;
  nacionalidad: string;
  codigoNacionalidad: string;
  sexo: "Masculino" | "Femenino" | "";
  fechaNacimiento: string | null;
  vencimiento: string | null;
  numeroDocumento: string;
  mrzVerificada: boolean;
  vigente: boolean;
  avisos: string[];
}

const NACIONALIDADES: Record<string, string> = {
  CHL: "Chilena", PER: "Peruana", VEN: "Venezolana", COL: "Colombiana", BOL: "Boliviana", HTI: "Haitiana",
  ARG: "Argentina", ECU: "Ecuatoriana", DOM: "Dominicana", CUB: "Cubana", PRY: "Paraguaya", BRA: "Brasileña",
  URY: "Uruguaya", CHN: "China", ESP: "Española", USA: "Estadounidense", MEX: "Mexicana",
};

export function digitoControlMrz(campo: string): string {
  const pesos = [7, 3, 1];
  let s = 0;
  for (let i = 0; i < campo.length; i++) {
    const c = campo.charCodeAt(i);
    const v = c >= 48 && c <= 57 ? c - 48 : c >= 65 && c <= 90 ? c - 55 : 0;
    s += v * pesos[i % 3];
  }
  return String(s % 10);
}

const numerico = (s: string) =>
  s.replace(/[OQD]/g, "0").replace(/[IL]/g, "1").replace(/Z/g, "2").replace(/S/g, "5").replace(/B/g, "8").replace(/G/g, "6");
const numericoRun = (s: string) => [...s].map((c) => (c === "K" || c === "<" ? c : numerico(c))).join("");
const limpiar = (l: string) => l.toUpperCase().replace(/«/g, "<<").replace(/‹/g, "<").replace(/ /g, "").replace(/[^A-Z0-9<]/g, "");
const titulo = (s: string) =>
  s.split(/\s+/).filter(Boolean).map((p) => p[0].toUpperCase() + p.slice(1).toLowerCase()).join(" ");

function fechaMrz(yymmdd: string, nacimiento: boolean): string | null {
  if (!/^\d{6}$/.test(yymmdd)) return null;
  const yy = Number(yymmdd.slice(0, 2)), mm = Number(yymmdd.slice(2, 4)), dd = Number(yymmdd.slice(4, 6));
  if (mm < 1 || mm > 12 || dd < 1 || dd > 31) return null;
  const actual = new Date().getFullYear() % 100;
  const anio = (nacimiento ? (yy > actual ? 1900 : 2000) : 2000) + yy;
  return `${anio}-${String(mm).padStart(2, "0")}-${String(dd).padStart(2, "0")}`;
}

const LINEA2 = /^(\d{6})(\d)([MF<])(\d{6})(\d)([A-Z<]{3})([0-9A-Z<]{11})(\d)$/;

/** Lee el reverso desde el texto reconocido. null si no aparece la línea 2. */
export function leerMrz(texto: string): DatosCedula | null {
  const lineas = texto.split(/[\r\n]+/).map(limpiar).filter((l) => l.length >= 25);
  for (let i = 0; i < lineas.length; i++) {
    const l = lineas[i];
    if (l.length < 28 || l.length > 32) continue;
    const cand = l.length >= 30 ? l.slice(0, 30) : l.padEnd(30, "<");
    const fija = numerico(cand.slice(0, 15)) + cand.slice(15, 18) + cand.slice(18, 29) + numerico(cand.slice(29));
    const m = LINEA2.exec(fija);
    if (!m) continue;
    const avisos: string[] = [];
    const [, nac, cNac, sexo, venc, cVenc, pais, opcional] = m;
    const okNac = digitoControlMrz(nac) === cNac;
    const okVenc = digitoControlMrz(venc) === cVenc;
    if (!okNac) avisos.push("Revisa la fecha de nacimiento");
    if (!okVenc) avisos.push("Revisa la fecha de vencimiento");

    const l1 = i > 0 ? lineas[i - 1] : "";
    const l3 = i + 1 < lineas.length ? lineas[i + 1] : "";
    let numero = "", okNumero = false;
    if (l1.length >= 15 && l1.startsWith("I")) {
      numero = numerico(l1.slice(5, 14)).replace(/</g, "");
      okNumero = digitoControlMrz(numerico(l1.slice(5, 14))) === numerico(l1.slice(14, 15));
    }

    let run = "";
    for (const zona of [opcional, l1.length > 15 ? l1.slice(15) : ""]) {
      const r = /(\d{7,8})<?([0-9K])/.exec(numericoRun(zona));
      const n = r ? normalizarRut(`${r[1]}-${r[2]}`) : null;
      if (n) { run = n; break; }
    }
    if (!run) avisos.push("No se pudo leer el RUT: ingrésalo a mano");

    let apellidos = "", nombres = "";
    const l3n = l3.replace(/[0-9]/g, "");
    if (l3n.includes("<<")) {
      const [ap, ...resto] = l3n.split("<<");
      apellidos = titulo(ap.replace(/</g, " "));
      nombres = titulo(resto.join(" ").replace(/</g, " "));
    } else avisos.push("No se pudieron leer los nombres");

    const codigo = pais.replace(/</g, "");
    const vencimiento = okVenc ? fechaMrz(venc, false) : null;
    const hoy = new Date().toISOString().slice(0, 10);
    return {
      run, nombres, apellidos,
      codigoNacionalidad: codigo, nacionalidad: NACIONALIDADES[codigo] ?? codigo,
      sexo: sexo === "M" ? "Masculino" : sexo === "F" ? "Femenino" : "",
      fechaNacimiento: okNac ? fechaMrz(nac, true) : null,
      vencimiento, vigente: vencimiento === null || vencimiento >= hoy,
      numeroDocumento: numero,
      mrzVerificada: okNac && okVenc && (numero === "" || okNumero) && run !== "",
      avisos,
    };
  }
  return null;
}

export { dvRut };

/**
 * POST /cumplimiento/rrhh/cedula: recibe el texto del reverso, devuelve los datos
 * verificados y, si el RUN ya está en RR.HH., la ficha existente.
 */
export async function verificarCedula(actor: Actor, cuerpo: { texto?: unknown }) {
  const texto = typeof cuerpo?.texto === "string" ? cuerpo.texto : "";
  if (!texto.trim() || texto.length > 5000) throw invalido('Envía "texto" con lo leído del reverso de la cédula');
  const datos = leerMrz(texto);
  if (!datos) throw new AppError(422, "cedula_ilegible", "No se encontró la zona de lectura del reverso");
  let existente: unknown = null;
  if (datos.run) {
    try {
      existente = await obtener(actor, "rrhh", "trabajadores", datos.run);
    } catch (e) {
      if (!(e instanceof AppError) || e.status !== 404) throw e;
    }
  }
  return { datos, existente };
}
