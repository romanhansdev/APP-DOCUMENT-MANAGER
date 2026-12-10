import type { Actor, Rol } from "./db";
import { noAutorizado, prohibido } from "./errors";

/** Matriz de permisos por rol (SEG-02). Cubierta por tests/permisos.test.ts. */
export const PERMISOS = {
  "trabajadores.leer": ["admin", "rrhh", "prevencionista", "supervisor"],
  "trabajadores.gestionar": ["admin", "rrhh"],
  "consentimientos.registrar_papel": ["admin", "rrhh"],
  "epp.catalogo": ["admin", "prevencionista"],
  "epp.entregar": ["admin", "prevencionista", "supervisor"],
  "charlas.gestionar": ["admin", "prevencionista", "supervisor"],
  "papel.registrar": ["admin", "rrhh", "prevencionista"],
  "registros.anular": ["admin", "prevencionista"],
  "documentos.leer": ["admin", "rrhh", "prevencionista", "supervisor"],
  "usuarios.gestionar": ["admin"],
  "auditoria.leer": ["admin"],
  "fiscalizador.rotar": ["admin"],
  "asistencia.corregir": ["admin", "rrhh"],
  "asistencia.reportes": ["admin", "rrhh"],
} as const satisfies Record<string, readonly Rol[]>;

export type Permiso = keyof typeof PERMISOS;

export function puede(actor: Actor, permiso: Permiso): boolean {
  return actor.tipo === "usuario" && (PERMISOS[permiso] as readonly Rol[]).includes(actor.rol);
}

export function exigirUsuario(actor: Actor, permiso: Permiso): Extract<Actor, { tipo: "usuario" }> {
  if (actor.tipo === "anonimo") throw noAutorizado();
  if (actor.tipo !== "usuario" || !puede(actor, permiso)) throw prohibido();
  return actor;
}

export function exigirTrabajador(actor: Actor): Extract<Actor, { tipo: "trabajador" }> {
  if (actor.tipo === "anonimo") throw noAutorizado();
  if (actor.tipo !== "trabajador") throw prohibido("Solo el propio trabajador puede realizar esta acción");
  return actor;
}

export function exigirFiscalizador(actor: Actor): Extract<Actor, { tipo: "fiscalizador" }> {
  if (actor.tipo === "anonimo") throw noAutorizado();
  if (actor.tipo !== "fiscalizador") throw prohibido();
  return actor;
}

/** Lectura de documentos: usuarios con permiso, el propio trabajador (RLS filtra) o el fiscalizador. */
export function exigirLectorDocumentos(actor: Actor): Exclude<Actor, { tipo: "anonimo" }> {
  if (actor.tipo === "anonimo") throw noAutorizado();
  if (actor.tipo === "usuario" && !puede(actor, "documentos.leer")) throw prohibido();
  return actor;
}
