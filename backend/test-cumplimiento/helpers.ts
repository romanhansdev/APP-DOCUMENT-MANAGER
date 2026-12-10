import { randomUUID } from "node:crypto";
import { crearEmpresa } from "@/server/services/empresas";
import { crearTrabajador } from "@/server/services/trabajadores";
import { enrolarTrabajador, loginTrabajador, loginUsuario } from "@/server/auth";
import { aceptarConsentimiento } from "@/server/services/consentimiento";
import { dvRut } from "@/server/rut";
import type { Actor } from "@/server/db";

let n = 10_000_000 + Math.floor(Math.random() * 1_000_000);
export function rutFicticio() {
  const c = String(n++);
  return `${c}-${dvRut(c)}`;
}

export async function empresaDemo(nombre = "Constructora Prueba") {
  const rut = rutFicticio();
  const email = `admin-${randomUUID()}@prueba.cl`;
  const r = await crearEmpresa({ rut, razonSocial: nombre, dominiosCorporativos: ["prueba.cl"], esDemo: true, admin: { email, nombre: "Admin Prueba", password: "clave-admin-123" } });
  const s = await loginUsuario(email, "clave-admin-123", "127.0.0.1");
  return { ...r, rut, admin: s.actor as Extract<Actor, { tipo: "usuario" }> };
}

export async function trabajadorConClave(admin: Actor, empresaRut: string, opts: { consentir?: boolean; correo?: string } = {}) {
  const rut = rutFicticio();
  const w = await crearTrabajador(admin, { rut, nombre: `Trabajador ${rut}`, correoPersonal: opts.correo ?? `w${rut.replace("-", "")}@gmail.com` });
  await enrolarTrabajador(w.tokenEnrolamiento!, "clave-trabajador", "127.0.0.1");
  const s = await loginTrabajador(empresaRut, rut, "clave-trabajador", "127.0.0.1");
  const actor = s.actor as Extract<Actor, { tipo: "trabajador" }>;
  if (opts.consentir !== false) await aceptarConsentimiento(actor, "clave-trabajador", { ip: "127.0.0.1" });
  return { id: w.id as string, rut, actor };
}

export const red = { ip: "127.0.0.1", userAgent: "vitest" };
