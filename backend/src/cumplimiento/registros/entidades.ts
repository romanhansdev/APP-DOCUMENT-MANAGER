import { z } from "zod";
import { dvRut } from "../rut";

/**
 * Catálogo de entidades que la app sincroniza con el servidor.
 *
 * Cada entidad declara:
 *   - el esquema mínimo que el servidor valida (los campos que la app usa para
 *     decidir flujos; campos extra se aceptan para no romper versiones nuevas de la app);
 *   - qué roles del módulo pueden leer, escribir y anular;
 *   - el campo que la ata a una obra o proyecto, para limitar a supervisores a lo suyo;
 *   - si depende de la asistencia (apagada hasta certificar).
 *
 * El administrador de la empresa (rol de plataforma "admin") puede todo en todos los módulos.
 */

export type Modulo = "prevencion" | "calidad" | "rrhh" | "avance";

export const ROLES_MODULO = {
  prevencion: ["jefePrevencion", "prevencionista", "supervisor"],
  calidad: ["administrador", "supervisor"],
  rrhh: ["administrador", "supervisorObra"],
  avance: ["editor", "lector"],
} as const satisfies Record<Modulo, readonly string[]>;

export type RolModulo<M extends Modulo = Modulo> = (typeof ROLES_MODULO)[M][number];

export interface DefinicionEntidad {
  modulo: Modulo;
  entidad: string;
  esquema: z.ZodType<Record<string, unknown>>;
  leer: readonly string[];
  escribir: readonly string[];
  anular: readonly string[];
  /** Campo de datos con la obra o proyecto. */
  ambito?: string;
  /** Una vez creado no se edita (bitácoras, eventos). Solo se anula. */
  soloAgregar?: boolean;
  /** Registro de asistencia o derivado: bloqueado mientras ASISTENCIA_MODO=apagado. */
  requiereAsistencia?: boolean;
  /**
   * Reglas de negocio que el esquema no expresa (transiciones de estado, quién aprueba).
   * Recibe los datos nuevos ya validados, los anteriores (null si el registro es nuevo)
   * y el rol del usuario en el módulo ("*" = administrador de la empresa).
   * Devuelve un mensaje si el cambio no se permite.
   */
  validar?: (nuevo: Record<string, unknown>, anterior: Record<string, unknown> | null, rol: string) => string | null;
}

// Tipos base ----------------------------------------------------------------------------
const id = z.string().trim().min(1).max(120);
const texto = (max = 2000) => z.string().max(max);
const fecha = z
  .string()
  .regex(/^\d{4}-\d{2}-\d{2}(T\d{2}:\d{2}(:\d{2}(\.\d{1,6})?)?(Z|[+-]\d{2}:?\d{2})?)?$/, "Fecha ISO inválida");
const listaTexto = z.array(texto(500)).max(500);
/** RUT sin puntos, con guion y dígito verificador correcto: 12345678-5. */
export const normalizarRut = (v: string) => v.replace(/[.\s]/g, "").toUpperCase();
const rutValido = (v: string) => {
  const m = /^(\d{1,8})-([\dK])$/.exec(normalizarRut(v));
  return !!m && dvRut(m[1]) === m[2];
};
const rutNormalizado = z.string().regex(/^\d{1,8}-[\dK]$/, "Use el RUT sin puntos (12345678-5)").refine(rutValido, "RUT con dígito verificador incorrecto");
/** Como lo escribió el usuario (con o sin puntos), pero con dígito verificador correcto. */
const rutFlexible = z.string().max(14).refine(rutValido, "RUT inválido o con dígito verificador incorrecto");
const ruta = z.string().max(1000);
const objeto = <T extends z.ZodRawShape>(shape: T) => z.looseObject(shape);

// Prevención --------------------------------------------------------------------------
const J = "jefePrevencion", P = "prevencionista", S = "supervisor";
const asistenteCharla = objeto({
  nombre: texto(200).min(1),
  // Visitas pueden no traer RUT o traerlo con puntos; se guarda como lo escribió el supervisor.
  rut: texto(20).nullish(),
  tipo: z.enum(["trabajadorObra", "visita", "prestamo"]),
  firmaPath: ruta.nullish(),
});

const prevencion: DefinicionEntidad[] = [
  {
    modulo: "prevencion", entidad: "obras", leer: [J, P, S], escribir: [J], anular: [J], ambito: "id",
    esquema: objeto({ id, nombre: texto(200).min(1), ubicacion: texto(300), mandante: texto(200), prevencionistaId: texto(120), supervisorIds: z.array(id).max(200) }),
  },
  {
    modulo: "prevencion", entidad: "riesgos", leer: [J, P, S], escribir: [J, P, S], anular: [J, P], ambito: "obraId",
    esquema: objeto({
      id, obraId: id, area: texto(200), ubicacion: texto(300), descripcion: texto(4000).min(1),
      nivel: z.enum(["bajo", "medio", "alto", "critico"]), estado: z.enum(["pendiente", "enRevision", "controlado"]),
      responsable: texto(200), fecha, fotoPaths: z.array(ruta).max(30),
      evidenciaLevantamientoPaths: z.array(ruta).max(30).optional(),
      fechaLevantamiento: fecha.nullish(),
    }),
  },
  {
    modulo: "prevencion", entidad: "charlas", leer: [J, P, S], escribir: [J, P, S], anular: [J, P], ambito: "obraId",
    esquema: objeto({
      id, obraId: id, tema: texto(300).min(1), supervisor: texto(200), sector: texto(200), fecha,
      estado: z.enum(["pendiente", "realizada", "cerrada"]),
      asistentesDetalle: z.array(asistenteCharla).max(500),
      // Firma con clave: id del documento en el servidor de cumplimiento.
      servidorId: z.uuid().nullish(),
    }),
  },
  {
    modulo: "prevencion", entidad: "plantillas_charla", leer: [J, P, S], escribir: [J, P], anular: [J, P],
    esquema: objeto({ id, categoria: texto(200), tema: texto(300).min(1), objetivo: texto(4000), riesgosClaves: listaTexto, medidasPrevencion: listaTexto }),
  },
  {
    modulo: "prevencion", entidad: "programas_charla", leer: [J, P, S], escribir: [J, P], anular: [J, P], ambito: "obraId",
    esquema: objeto({ id, obraId: id, nombre: texto(200).min(1), anio: z.int().min(2000).max(2100), mes: z.int().min(1).max(12) }),
  },
  {
    // Accidentes e incidentes: bitácora; se corrige anulando y registrando de nuevo.
    modulo: "prevencion", entidad: "eventos_seguridad", leer: [J, P, S], escribir: [J, P], anular: [J], ambito: "obraId", soloAgregar: true,
    esquema: objeto({
      id, obraId: id, fecha, categoria: texto(200), sector: texto(200), descripcion: texto(4000).min(1),
      severidad: z.enum(["leve", "conTiempoPerdido", "grave"]), diasPerdidos: z.int().min(0).max(10000),
    }),
  },
];

// Calidad ------------------------------------------------------------------------------
const A = "administrador", CS = "supervisor";
const esAdminCalidad = (rol: string) => rol === "*" || rol === A;
const eventoCalidad = objeto({ fecha, texto: texto(1000), autor: texto(200).nullish() });
/** Foto o documento: ruta local del dispositivo (solo referencia) y el id del archivo subido. */
const adjunto = objeto({ path: ruta.nullish(), archivoId: z.uuid().nullish(), fecha: fecha.nullish() });
const tieneArchivo = (a: unknown) => {
  const x = a as { path?: unknown; archivoId?: unknown } | null | undefined;
  return !!x && (!!x.archivoId || !!x.path);
};

function validarObservacion(n: Record<string, unknown>, ant: Record<string, unknown> | null, rol: string): string | null {
  const aprobadaAntes = !!ant?.fechaAprobacion;
  const aprobadaAhora = !!n.fechaAprobacion;
  if (aprobadaAhora && n.estado !== "levantada") return "Solo se aprueba una observación levantada";
  if (aprobadaAhora && !aprobadaAntes && !esAdminCalidad(rol)) return "Solo el administrador de Calidad aprueba levantamientos";
  if (aprobadaAntes && !esAdminCalidad(rol)) return "La observación ya fue aprobada: solo el administrador puede modificarla";
  if (n.estado === "levantada" && ant?.estado !== "levantada" && !n.evidenciaArchivoId && !n.evidenciaLevantamientoPath)
    return "Para levantar la observación se necesita la foto corregida";
  return null;
}

function validarProduccion(n: Record<string, unknown>, ant: Record<string, unknown> | null, rol: string): string | null {
  if (ant?.aprobacion === "aprobado" && !esAdminCalidad(rol)) return "El registro ya fue aprobado y no se edita";
  if (n.aprobacion === "aprobado") {
    if (n.estadoEntrega !== "entregado") return "Solo se aprueba un trabajo entregado";
    if (ant?.aprobacion !== "aprobado" && !esAdminCalidad(rol)) return "Solo el administrador de Calidad aprueba producción";
  }
  if (n.aprobacion === "rechazado" && ant?.aprobacion !== "rechazado") {
    if (!esAdminCalidad(rol)) return "Solo el administrador de Calidad rechaza producción";
    if (!String(n.motivoRechazo ?? "").trim()) return "Indica el motivo del rechazo";
  }
  if (n.estadoEntrega === "entregado" && !tieneArchivo(n.fotoEntrega)) return "Para entregar se necesita la foto del trabajo terminado";
  const reparto = Array.isArray(n.reparto) ? (n.reparto as { trabajadorId: string; porcentaje: number }[]) : [];
  if (reparto.length > 0) {
    if (new Set(reparto.map((r) => r.trabajadorId)).size !== reparto.length) return "Un trabajador aparece dos veces en el reparto";
    if (reparto.reduce((s, r) => s + r.porcentaje, 0) !== 100) return "El reparto del monto debe sumar 100%";
  }
  return null;
}
const calidad: DefinicionEntidad[] = [
  {
    modulo: "calidad", entidad: "equipos_produccion", leer: [A, CS], escribir: [A, CS], anular: [A, CS],
    esquema: objeto({ id, nombre: texto(200).min(1), trabajadorIds: z.array(id).min(1).max(200), obra: texto(200).nullish() }),
  },
  {
    modulo: "calidad", entidad: "proyectos", leer: [A, CS], escribir: [A], anular: [A], ambito: "id",
    esquema: objeto({ id, nombre: texto(200).min(1), etapas: z.array(objeto({ id, nombre: texto(200).min(1) })).max(200), fechaInicio: fecha.nullish(), fechaEntrega: fecha.nullish() }),
  },
  {
    modulo: "calidad", entidad: "partidas", leer: [A, CS], escribir: [A], anular: [A],
    esquema: objeto({ id, codigo: texto(60), nombre: texto(200).min(1), activa: z.boolean() }),
  },
  {
    modulo: "calidad", entidad: "casas", leer: [A, CS], escribir: [A], anular: [A], ambito: "proyectoId",
    esquema: objeto({ id, proyectoId: id, numero: texto(60).min(1), tipo: texto(100), planoId: texto(120), partidaIds: z.array(id).max(500), estadoGeneral: texto(40) }),
  },
  {
    modulo: "calidad", entidad: "elementos_plano", leer: [A, CS], escribir: [A], anular: [A],
    esquema: objeto({
      id, planoId: texto(120), codigo: texto(60), nombre: texto(200), tipo: texto(40),
      left: z.number(), top: z.number(), width: z.number().nonnegative(), height: z.number().nonnegative(),
      partidaIds: z.array(id).max(500),
    }),
  },
  {
    modulo: "calidad", entidad: "espacios", leer: [A, CS], escribir: [A, CS], anular: [A],
    esquema: objeto({ id, casaId: id, nombre: texto(200).min(1), nivel: texto(40), fechaCreacion: fecha }),
  },
  {
    modulo: "calidad", entidad: "niveles_casa", leer: [A, CS], escribir: [A, CS], anular: [A],
    esquema: objeto({ id, casaId: id, niveles: z.array(texto(40)).max(20) }),
  },
  {
    modulo: "calidad", entidad: "revisiones_espacio", leer: [A, CS], escribir: [A, CS], anular: [A],
    esquema: objeto({ id, casaId: id, espacioId: id, partidaId: id, estado: texto(40), fechaActualizacion: fecha }),
  },
  {
    modulo: "calidad", entidad: "observaciones", leer: [A, CS], escribir: [A, CS], anular: [A],
    esquema: objeto({
      id, casaId: id, partidaId: id, elementoPlanoId: texto(120), descripcion: texto(4000).min(1),
      estado: z.enum(["pendiente", "enProceso", "levantada"]), fechaCreacion: fecha,
      fotoPath: ruta.nullish(), evidenciaLevantamientoPath: ruta.nullish(), fechaLevantamiento: fecha.nullish(),
      // Hoja de levantamiento: fotos subidas a /archivos, responsable, aprobación y bitácora.
      fotoArchivoId: z.uuid().nullish(), evidenciaArchivoId: z.uuid().nullish(),
      responsableId: texto(120).nullish(), responsableNombre: texto(200).nullish(),
      fechaAprobacion: fecha.nullish(), aprobadaPor: texto(200).nullish(),
      historial: z.array(eventoCalidad).max(500).nullish(),
    }),
    validar: validarObservacion,
  },
  {
    // Avance y producción: lo que hizo cada trabajador, por cuánto (CLP) y con qué evidencia.
    modulo: "calidad", entidad: "produccion", leer: [A, CS], escribir: [A, CS], anular: [A], ambito: "proyectoId",
    esquema: objeto({
      id, proyectoId: id, proyectoNombre: texto(200).nullish(), torre: texto(60), piso: texto(60), unidad: texto(60),
      casaId: texto(120).nullish(), esRecintoComun: z.boolean(), partida: texto(200).min(1), partidaId: texto(120).nullish(),
      trabajadorId: texto(120).min(1), trabajadorNombre: texto(200).min(1),
      montoClp: z.int().min(0).max(1_000_000_000), esExtra: z.boolean(), descripcion: texto(2000).nullish(),
      fechaRegistro: fecha,
      estadoEntrega: z.enum(["pendiente", "enProceso", "entregado"]),
      aprobacion: z.enum(["sinRevisar", "aprobado", "rechazado"]),
      evidenciaExtra: adjunto.nullish(), fotoEntrega: adjunto.nullish(), manifiesto: adjunto.nullish(),
      fechaEntrega: fecha.nullish(), fechaAprobacion: fecha.nullish(), aprobadoPor: texto(200).nullish(),
      motivoRechazo: texto(1000).nullish(), registradoPor: texto(200).nullish(),
      historial: z.array(eventoCalidad).max(500).nullish(),
      // Cuadrilla que hizo el trabajo y cómo se reparte el monto (vacío = 100% al responsable).
      cuadrillaId: texto(120).nullish(),
      reparto: z.array(objeto({ trabajadorId: texto(120).min(1), trabajadorNombre: texto(200).min(1), porcentaje: z.int().min(1).max(100) })).max(50).nullish(),
    }),
    validar: validarProduccion,
  },
  {
    // Cuadrillas (equipos) de un proyecto: base de la liquidación de pago por equipo.
    modulo: "calidad", entidad: "cuadrillas", leer: [A, CS], escribir: [A, CS], anular: [A], ambito: "proyectoId",
    esquema: objeto({
      id, proyectoId: id, nombre: texto(200).min(1),
      miembros: z.array(objeto({ trabajadorId: texto(120).min(1), nombre: texto(200).min(1) })).min(1).max(100),
      activa: z.boolean(), fechaCreacion: fecha,
    }),
  },
  {
    modulo: "calidad", entidad: "avances_elemento", leer: [A, CS], escribir: [A, CS], anular: [A],
    esquema: objeto({ id, casaId: id, partidaId: id, elementoPlanoId: texto(120), porcentaje: z.int().min(0).max(100), estado: texto(40), fechaActualizacion: fecha }),
  },
  {
    modulo: "calidad", entidad: "planes_partida", leer: [A, CS], escribir: [A, CS], anular: [A],
    esquema: objeto({
      id, casaId: id, partidaId: id, orden: z.int().min(0), estado: texto(40),
      fechaInicio: fecha.nullish(), fechaTermino: fecha.nullish(),
      tareasDiarias: z.array(objeto({ id, descripcion: texto(1000), fecha, completada: z.boolean() })).max(1000),
    }),
  },
  {
    modulo: "calidad", entidad: "planilla_programacion", leer: [A, CS], escribir: [A, CS], anular: [A], ambito: "proyectoId",
    esquema: objeto({
      id, proyectoId: id, casaId: id, partidaId: id, fechaInicio: fecha, fechaTermino: fecha, meta: texto(500), estado: texto(40),
      celdas: z.array(objeto({ fecha, valor: texto(200), estado: texto(40) })).max(1000),
    }),
  },
];

// RR.HH. -------------------------------------------------------------------------------
const RA = "administrador", RO = "supervisorObra";
function validarTrabajador(n: Record<string, unknown>): string | null {
  const nac = typeof n.fecha_nacimiento === "string" ? new Date(n.fecha_nacimiento) : null;
  if (nac && !Number.isNaN(nac.getTime())) {
    const hoy = new Date();
    let edad = hoy.getFullYear() - nac.getFullYear();
    if (hoy.getMonth() < nac.getMonth() || (hoy.getMonth() === nac.getMonth() && hoy.getDate() < nac.getDate())) edad--;
    // Código del Trabajo: menores de 15 no pueden ser contratados.
    if (edad < 15) return "La fecha de nacimiento indica menos de 15 años";
    if (edad > 100) return "Revisa la fecha de nacimiento";
  }
  return null;
}

const rrhh: DefinicionEntidad[] = [
  {
    // La ficha usa las mismas claves que la app (lib/data/trabajadores_data.dart). id = RUT sin puntos.
    modulo: "rrhh", entidad: "trabajadores", leer: [RA, RO], escribir: [RA], anular: [RA], ambito: "hito",
    esquema: objeto({
      id: rutNormalizado, rut: rutFlexible, nombres: texto(200).min(1), apellidos: texto(200), cargo: texto(200).nullish(),
      hito: texto(200).nullish(), estado: texto(60), fecha_inicio: fecha.nullish(), fecha_termino: fecha.nullish(),
      // Datos que llena el escáner de cédula (o se ingresan a mano).
      nacionalidad: texto(100).nullish(), fecha_nacimiento: fecha.nullish(), sexo: z.enum(["Masculino", "Femenino", ""]).nullish(),
      cedula_numero: texto(20).nullish(), cedula_vencimiento: fecha.nullish(),
      cedula_frente_archivo_id: z.uuid().nullish(), cedula_reverso_archivo_id: z.uuid().nullish(),
      origen_datos: z.enum(["cedula", "manual"]).nullish(),
    }),
    validar: validarTrabajador,
  },
  {
    modulo: "rrhh", entidad: "contratos", leer: [RA], escribir: [RA], anular: [RA],
    esquema: objeto({
      id, rutTrabajador: rutFlexible, tipo: texto(100).min(1), esAnexo: z.boolean(), estado: texto(60),
      fechaInicio: fecha.nullish(), fechaTermino: fecha.nullish(), archivoPath: ruta.nullish(),
    }),
  },
  {
    modulo: "rrhh", entidad: "documentos_trabajador", leer: [RA, RO], escribir: [RA], anular: [RA],
    esquema: objeto({
      id, rutTrabajador: rutFlexible, tipoDocumento: texto(100).min(1), nombreArchivo: texto(300).min(1),
      descripcion: texto(2000).nullish(), fechaCarga: fecha, archivoPath: ruta.nullish(),
      archivoId: z.uuid().nullish(),
    }),
  },
  {
    // Término de la relación laboral: solicitud, firma y archivo del finiquito.
    modulo: "rrhh", entidad: "finiquitos", leer: [RA], escribir: [RA], anular: [RA],
    esquema: objeto({
      id, rut: rutFlexible, fechaSolicitud: fecha, causal: texto(500).min(1),
      estado: z.enum(["por_finiquitar", "finiquito_en_proceso", "finiquitado"]),
      fechaTermino: fecha.nullish(), archivoId: z.uuid().nullish(),
    }),
  },
  {
    // Préstamo de un trabajador a otra obra: es una autorización, no una marcación de asistencia.
    modulo: "rrhh", entidad: "prestamos", leer: [RA, RO], escribir: [RA, RO], anular: [RA], ambito: "obraDestino", soloAgregar: true,
    esquema: objeto({
      id, rut: rutFlexible, nombreTrabajador: texto(200), cargo: texto(200).nullish(), obraOrigen: texto(200).min(1), obraDestino: texto(200).min(1), fecha,
      estadoDestino: texto(40), autorizadoPor: texto(200).min(1), fechaRegistro: fecha.nullish(), observacion: texto(1000).nullish(),
    }),
  },
  // Asistencia y lo que se calcula desde ella: apagado hasta la certificación.
  ...(["asistencia_diaria", "tarjas", "solicitudes_cambio_asistencia", "planilla_sueldos", "tarifas"] as const).map(
    (entidad): DefinicionEntidad => ({
      modulo: "rrhh", entidad, leer: [RA], escribir: [RA], anular: [RA], requiereAsistencia: true,
      esquema: objeto({ id }),
    }),
  ),
];

// Avance --------------------------------------------------------------------------------
const E = "editor", L = "lector";
const numId = z.int().positive();
const avance: DefinicionEntidad[] = [
  {
    modulo: "avance", entidad: "planos", leer: [E, L], escribir: [E], anular: [E],
    esquema: objeto({ id: numId, proyectoId: numId, piso: z.int(), nombre: texto(200).min(1), imageUrl: texto(1000) }),
  },
  {
    modulo: "avance", entidad: "departamentos", leer: [E, L], escribir: [E], anular: [E],
    esquema: objeto({ id: numId, numero: texto(60).min(1), piso: z.int(), proyectoId: numId, poligono: z.array(objeto({ x: z.number(), y: z.number() })).max(500) }),
  },
  {
    modulo: "avance", entidad: "partidas", leer: [E, L], escribir: [E], anular: [E],
    esquema: objeto({ id: numId, nombre: texto(200).min(1), fechaInicio: fecha, fechaTermino: fecha, proyectoId: numId }),
  },
  {
    modulo: "avance", entidad: "avances", leer: [E, L], escribir: [E], anular: [E],
    esquema: objeto({
      id: z.string().regex(/^\d+:\d+$/), departamentoId: numId, partidaId: numId,
      estado: z.enum(["sin_datos", "por_hacer", "en_proceso", "realizado"]), observacion: texto(2000).nullish(), updatedAt: fecha,
    }),
  },
];

export const ENTIDADES: readonly DefinicionEntidad[] = [...prevencion, ...calidad, ...rrhh, ...avance];

const porClave = new Map(ENTIDADES.map((e) => [`${e.modulo}/${e.entidad}`, e]));

export function definicion(modulo: string, entidad: string): DefinicionEntidad | undefined {
  return porClave.get(`${modulo}/${entidad}`);
}

export const MODULOS = Object.keys(ROLES_MODULO) as Modulo[];
