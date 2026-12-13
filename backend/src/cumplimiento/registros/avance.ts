import { withActor, type Actor } from "../db";
import { AppError, invalido, noAutorizado, noEncontrado } from "../errors";
import { listar, push, subirArchivo, type ResultadoCambio } from "./registros";

/**
 * Avance por plano (departamentos dibujados sobre el plano y estado de cada partida).
 * Mantiene el contrato HTTP que ya usa la app, pero guarda en dm.registros:
 * versionado, auditado, por empresa y sin borrados (eliminar = anular con motivo).
 */
export type EstadoAvance = "sin_datos" | "por_hacer" | "en_proceso" | "realizado";
const ESTADOS: EstadoAvance[] = ["sin_datos", "por_hacer", "en_proceso", "realizado"];

type Datos = Record<string, unknown> & { _version?: number };

/** La app identifica cada avance con un entero; se deriva del par departamento/partida. */
const idNumerico = (departamentoId: number, partidaId: number) => departamentoId * 1_000_000 + partidaId;

async function todos(actor: Actor, entidad: string): Promise<Datos[]> {
  return (await listar(actor, "avance", entidad)).map((r) => ({ ...(r.datos as Datos), _version: r.version }));
}

const limpiar = (datos: Datos): Record<string, unknown> => {
  const copia = { ...datos };
  delete copia._version;
  return copia;
};

function exigirAceptado(r: ResultadoCambio) {
  if (r.estado === "aceptado") return r;
  if (r.estado === "conflicto") throw new AppError(409, "conflicto", "Otro usuario cambió este registro; recarga e intenta de nuevo");
  const status = r.error === "prohibido" ? 403 : r.error === "no_encontrado" ? 404 : 400;
  throw new AppError(status, r.error, r.mensaje);
}

/** Siguiente id numérico de la entidad, serializado por empresa para no repetir. */
async function siguienteId(actor: Actor, entidad: string): Promise<number> {
  if (actor.tipo !== "usuario") throw noAutorizado();
  return withActor(actor, async (tx) => {
    await tx.query("select pg_advisory_xact_lock(hashtext('avance:' || dm.ctx_empresa()::text || ':' || $1))", [entidad]);
    const { rows } = await tx.query(
      "select coalesce(max((id)::bigint), 0) + 1 as n from dm.registros where modulo = 'avance' and entidad = $1 and id ~ '^[0-9]+$'",
      [entidad],
    );
    return Number(rows[0].n);
  });
}

async function guardar(actor: Actor, entidad: string, id: string, version: number, datos: Datos) {
  const r = await push(actor, [{ operacion: "guardar", modulo: "avance", entidad, id, version, datos }]);
  exigirAceptado(r.resultados[0]);
  return datos;
}

async function anular(actor: Actor, entidad: string, id: string, version: number, motivo: string) {
  const r = await push(actor, [{ operacion: "anular", modulo: "avance", entidad, id, version, motivo }]);
  exigirAceptado(r.resultados[0]);
}

export async function listarPlanos(actor: Actor, proyectoId: number) {
  return (await todos(actor, "planos")).filter((p) => p.proyectoId === proyectoId).map(limpiar);
}

export async function crearPlano(actor: Actor, proyectoId: number, d: Datos) {
  const id = await siguienteId(actor, "planos");
  return guardar(actor, "planos", String(id), 0, {
    id, proyectoId, piso: Number(d.piso ?? 1), nombre: String(d.nombre ?? "").trim() || `Plano ${id}`, imageUrl: String(d.imageUrl ?? ""),
  });
}

export async function subirImagenPlano(actor: Actor, planoId: number, nombre: string, data: Buffer) {
  const plano = (await todos(actor, "planos")).find((p) => p.id === planoId);
  if (!plano) throw noEncontrado("Plano no encontrado");
  const a = await subirArchivo(actor, "avance", nombre, data);
  if (!a.tipoMime.startsWith("image/")) throw invalido("El plano debe ser una imagen");
  return guardar(actor, "planos", String(planoId), plano._version ?? 0, { ...limpiar(plano), imageUrl: `/api/cumplimiento/archivos/${a.id}` });
}

export async function listarDepartamentos(actor: Actor, planoId: number) {
  const plano = (await todos(actor, "planos")).find((p) => p.id === planoId);
  if (!plano) throw noEncontrado("Plano no encontrado");
  return (await todos(actor, "departamentos")).filter((d) => d.proyectoId === plano.proyectoId && d.piso === plano.piso).map(limpiar);
}

export async function guardarDepartamento(actor: Actor, body: Datos) {
  const poligono = Array.isArray(body.poligono) ? body.poligono.map((p: Datos) => ({ x: Number(p?.x ?? 0), y: Number(p?.y ?? 0) })) : [];
  const existente = typeof body.id === "number" ? (await todos(actor, "departamentos")).find((d) => d.id === body.id) : undefined;
  if (existente) {
    return guardar(actor, "departamentos", String(existente.id), existente._version ?? 0, {
      ...limpiar(existente),
      ...(body.numero !== undefined ? { numero: String(body.numero) } : {}),
      ...(body.piso !== undefined ? { piso: Number(body.piso) } : {}),
      ...(body.proyectoId !== undefined ? { proyectoId: Number(body.proyectoId) } : {}),
      ...(Array.isArray(body.poligono) ? { poligono } : {}),
    });
  }
  const id = await siguienteId(actor, "departamentos");
  return guardar(actor, "departamentos", String(id), 0, {
    id, numero: String(body.numero ?? "S/N"), piso: Number(body.piso ?? 1), proyectoId: Number(body.proyectoId ?? 1), poligono,
  });
}

export async function eliminarDepartamento(actor: Actor, id: number, motivo?: string) {
  const d = (await todos(actor, "departamentos")).find((x) => x.id === id);
  if (!d) throw noEncontrado("Departamento no encontrado");
  await anular(actor, "departamentos", String(id), d._version ?? 0, motivo?.trim() || "Eliminado desde el plano de avance");
  return { ok: true };
}

export async function listarPartidas(actor: Actor, proyectoId: number) {
  return (await todos(actor, "partidas")).filter((p) => p.proyectoId === proyectoId).map(limpiar);
}

export async function guardarPartida(actor: Actor, body: Datos) {
  const hoy = new Date().toISOString().slice(0, 10);
  const existente = typeof body.id === "number" ? (await todos(actor, "partidas")).find((p) => p.id === body.id) : undefined;
  if (existente) {
    return guardar(actor, "partidas", String(existente.id), existente._version ?? 0, {
      ...limpiar(existente),
      ...(body.nombre !== undefined ? { nombre: String(body.nombre) } : {}),
      ...(body.fechaInicio !== undefined ? { fechaInicio: String(body.fechaInicio) } : {}),
      ...(body.fechaTermino !== undefined ? { fechaTermino: String(body.fechaTermino) } : {}),
    });
  }
  const id = await siguienteId(actor, "partidas");
  return guardar(actor, "partidas", String(id), 0, {
    id, nombre: String(body.nombre ?? "Nueva partida"), fechaInicio: String(body.fechaInicio ?? hoy), fechaTermino: String(body.fechaTermino ?? hoy), proyectoId: Number(body.proyectoId ?? 1),
  });
}

export async function eliminarPartida(actor: Actor, id: number, motivo?: string) {
  const p = (await todos(actor, "partidas")).find((x) => x.id === id);
  if (!p) throw noEncontrado("Partida no encontrada");
  await anular(actor, "partidas", String(id), p._version ?? 0, motivo?.trim() || "Eliminada desde el plano de avance");
  return { ok: true };
}

export async function obtenerAvanceDepartamento(actor: Actor, departamentoId: number) {
  const dep = (await todos(actor, "departamentos")).find((d) => d.id === departamentoId);
  if (!dep) throw noEncontrado("Departamento no encontrado");
  const avances = await todos(actor, "avances");
  return (await listarPartidas(actor, Number(dep.proyectoId))).map((p) => {
    const a = avances.find((x) => x.departamentoId === departamentoId && x.partidaId === p.id);
    return a
      ? { ...limpiar(a), id: idNumerico(departamentoId, Number(p.id)) }
      : { id: 0, departamentoId, partidaId: p.id, estado: "sin_datos", updatedAt: new Date().toISOString(), observacion: null };
  });
}

export async function actualizarAvance(actor: Actor, departamentoId: number, partidaId: number, estado: string, observacion?: string | null) {
  if (!ESTADOS.includes(estado as EstadoAvance)) throw invalido("Estado de avance inválido");
  const id = `${departamentoId}:${partidaId}`;
  const actual = (await todos(actor, "avances")).find((x) => x.id === id);
  const datos = { id, departamentoId, partidaId, estado, updatedAt: new Date().toISOString(), observacion: observacion ?? null };
  await guardar(actor, "avances", id, actual?._version ?? 0, datos);
  return { ...datos, id: idNumerico(departamentoId, partidaId) };
}

export async function resumenAvance(actor: Actor, proyectoId: number) {
  const deps = (await todos(actor, "departamentos")).filter((d) => d.proyectoId === proyectoId);
  const avances = await todos(actor, "avances");
  const total = Math.max(deps.length, 1);
  return (await listarPartidas(actor, proyectoId)).map((p) => {
    const realizados = deps.filter((d) => avances.some((a) => a.departamentoId === d.id && a.partidaId === p.id && a.estado === "realizado")).length;
    return { partidaId: p.id, nombre: p.nombre, fechaInicio: p.fechaInicio, fechaTermino: p.fechaTermino, porcentaje: Math.round((realizados / total) * 100) };
  });
}
