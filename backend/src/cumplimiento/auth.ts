import { config } from "./config";
import { getPool, withActor, type Actor, type Rol } from "./db";
import { hashPassword, sha256, token, verifyPassword } from "./crypto";
import { noAutorizado, prohibido } from "./errors";
import { normalizarRut } from "./rut";
import { auditar } from "./audit";

export interface Sesion {
  token: string;
  actor: Actor;
  /** Datos para mostrar en la app (solo usuarios de la empresa). */
  perfil?: { nombre: string; email: string };
}

async function crearSesion(actor: Exclude<Actor, { tipo: "anonimo" }>, ip: string | null): Promise<string> {
  const t = token();
  const ttl = `${config.sessionTtlHours[actor.tipo]} hours`;
  const id = "id" in actor ? actor.id : actor.empresaId;
  const rol = actor.tipo === "usuario" ? actor.rol : null;
  await withActor({ tipo: "anonimo" }, (tx) =>
    tx.query("select dm.sesion_crear($1, $2, $3, $4, $5, $6, $7::interval)", [sha256(t), actor.tipo, id, actor.empresaId, rol, ip, ttl]),
  );
  return t;
}

export async function actorDesdeToken(t: string | undefined | null): Promise<Actor> {
  if (!t) return { tipo: "anonimo" };
  const { rows } = await getPool().query(
    "select * from dm.sesion_buscar($1)", // función security definer; no expone la tabla
    [sha256(t)],
  );
  const s = rows[0];
  if (!s) return { tipo: "anonimo" };
  if (s.actor_tipo === "usuario") return { tipo: "usuario", id: s.actor_id, empresaId: s.empresa_id, rol: s.rol as Rol };
  if (s.actor_tipo === "trabajador") return { tipo: "trabajador", id: s.actor_id, empresaId: s.empresa_id };
  return { tipo: "fiscalizador", empresaId: s.empresa_id };
}

export async function cerrarSesion(t: string) {
  await getPool().query("select dm.sesion_revocar($1)", [sha256(t)]);
}

export async function loginUsuario(email: string, password: string, ip: string | null): Promise<Sesion> {
  const { rows } = await getPool().query("select * from dm.auth_usuario($1)", [email.trim()]);
  const u = rows[0];
  const ok = await verifyPassword(password, u?.password_hash);
  if (!u || !ok || !u.activo) throw noAutorizado("Correo o contraseña incorrectos");
  const actor: Actor = { tipo: "usuario", id: u.id, empresaId: u.empresa_id, rol: u.rol };
  const t = await crearSesion(actor, ip);
  await withActor(actor, (tx) => auditar(tx, "sesion.iniciar", { tipo: "usuario", id: u.id }, {}, ip));
  return { token: t, actor, perfil: { nombre: u.nombre ?? "", email: u.email ?? email.trim().toLowerCase() } };
}

export async function loginTrabajador(rutEmpresa: string, rut: string, clave: string, ip: string | null): Promise<Sesion> {
  const re = normalizarRut(rutEmpresa);
  const rt = normalizarRut(rut);
  const { rows } = re && rt ? await getPool().query("select * from dm.auth_trabajador($1, $2)", [re, rt]) : { rows: [] };
  const w = rows[0];
  const ok = await verifyPassword(clave, w?.clave_hash);
  if (!w || !ok || !w.activo) throw noAutorizado("RUT o clave incorrectos");
  const actor: Actor = { tipo: "trabajador", id: w.id, empresaId: w.empresa_id };
  const t = await crearSesion(actor, ip);
  await withActor(actor, (tx) => auditar(tx, "sesion.iniciar", { tipo: "trabajador", id: w.id }, {}, ip));
  return { token: t, actor };
}

/** DOC-01: acceso del fiscalizador con RUT del empleador + credencial. Cada intento queda auditado. */
export async function loginFiscalizador(rutEmpresa: string, credencial: string, ip: string | null): Promise<Sesion> {
  const re = normalizarRut(rutEmpresa);
  const { rows } = re ? await getPool().query("select * from dm.auth_fiscalizador($1)", [re]) : { rows: [] };
  const f = rows[0];
  const ok = await verifyPassword(credencial, f?.credencial_hash);
  if (f && !ok) {
    await withActor({ tipo: "fiscalizador", empresaId: f.empresa_id }, (tx) =>
      auditar(tx, "fiscalizador.acceso_fallido", undefined, {}, ip),
    );
  }
  if (!f || !ok) throw noAutorizado("RUT del empleador o credencial incorrectos");
  const actor: Actor = { tipo: "fiscalizador", empresaId: f.empresa_id };
  const t = await crearSesion(actor, ip);
  await withActor(actor, (tx) => auditar(tx, "fiscalizador.acceso", undefined, {}, ip));
  return { token: t, actor };
}

/** El trabajador define su propia clave con el enlace que le llegó al correo personal. */
export async function enrolarTrabajador(tokenEnrolamiento: string, clave: string, ip: string | null) {
  if (clave.length < 8) throw prohibido("La clave debe tener al menos 8 caracteres");
  const { rows } = await getPool().query("select * from dm.auth_enrolamiento($1)", [sha256(tokenEnrolamiento)]);
  const w = rows[0];
  if (!w || new Date(w.expira) < new Date()) throw noAutorizado("El enlace no es válido o expiró");
  const actor: Actor = { tipo: "trabajador", id: w.id, empresaId: w.empresa_id };
  const hash = await hashPassword(clave);
  await withActor(actor, async (tx) => {
    await tx.query(
      "update dm.trabajadores set clave_hash = $1, enrolamiento_token_hash = null, enrolamiento_expira = null where id = $2",
      [hash, w.id],
    );
    await auditar(tx, "trabajador.clave_definida", { tipo: "trabajador", id: w.id }, {}, ip);
  });
}
