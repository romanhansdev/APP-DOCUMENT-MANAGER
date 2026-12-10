import 'reflect-metadata';
import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { Test } from "@nestjs/testing";
import type { INestApplication } from "@nestjs/common";
import { CumplimientoModule } from "@/server/cumplimiento.module";
import { crearEmpresa } from "@/server/services/empresas";
import { rutFicticio } from "./helpers";

let app: INestApplication;
let base = "";

beforeAll(async () => {
  const mod = await Test.createTestingModule({ imports: [CumplimientoModule] }).compile();
  app = mod.createNestApplication();
  app.setGlobalPrefix("api");
  await app.listen(0);
  base = `${await app.getUrl()}/api/cumplimiento`.replace("[::1]", "localhost");
});
afterAll(async () => app?.close());

const post = (ruta: string, body: unknown, token?: string) =>
  fetch(`${base}/${ruta}`, { method: "POST", headers: { "Content-Type": "application/json", ...(token ? { Authorization: `Bearer ${token}` } : {}) }, body: JSON.stringify(body) });
const get = (ruta: string, token?: string) => fetch(`${base}/${ruta}`, { headers: token ? { Authorization: `Bearer ${token}` } : {} });

describe("API HTTP de cumplimiento", () => {
  let rut = "";
  let adminToken = "";
  let credencial = "";
  beforeAll(async () => {
    rut = rutFicticio();
    const email = `admin-http-${Date.now()}@prueba.cl`;
    const r = await crearEmpresa({ rut, razonSocial: "Constructora HTTP", dominiosCorporativos: ["prueba.cl"], esDemo: true, admin: { email, nombre: "Admin", password: "clave-admin-http-1" } });
    credencial = r.credencialFiscalizador;
    const res = await post("auth/login", { email, password: "clave-admin-http-1" });
    expect(res.status).toBe(200);
    adminToken = (await res.json()).token;
  });

  it("sin token no hay acceso", async () => {
    expect((await get("trabajadores")).status).toBe(401);
  });

  it("con token Bearer el administrador lee trabajadores", async () => {
    const r = await get("trabajadores", adminToken);
    expect(r.status).toBe(200);
  });

  it("datos inválidos responden 400 con detalle", async () => {
    const r = await post("trabajadores", { rut: "1", nombre: "", correoPersonal: "no-es-correo" }, adminToken);
    expect(r.status).toBe(400);
  });

  it("la asistencia está apagada en el servidor: la API rechaza marcaciones (503)", async () => {
    const r = await post("asistencia/marcas", { tipo: "entrada" }, adminToken);
    expect(r.status).toBe(503);
    expect((await r.json()).error).toBe("asistencia_deshabilitada");
    expect((await (await get("salud")).json()).asistencia).toBe("deshabilitada");
  });

  it("el portal fiscalizador está publicado y es solo lectura", async () => {
    const page = await get("portal");
    expect(page.status).toBe(200);
    expect(page.headers.get("content-security-policy")).toContain("script-src 'self'");
    const login = await post("fiscalizador/login", { rutEmpresa: rut, credencial });
    expect(login.status).toBe(200);
    const t = (await login.json()).token;
    expect((await get("documentos", t)).status).toBe(200);
    expect((await get("auditoria/verificar", t)).status).toBe(200);
    expect((await post("charlas", { tema: "x" }, t)).status).toBe(403);
    expect((await post("fiscalizador/credencial", {}, t)).status).toBe(403);
  });

  it("la página de activación se publica sin referer ni caché, y un token falso no activa", async () => {
    const page = await get("activar");
    expect(page.status).toBe(200);
    expect(page.headers.get("referrer-policy")).toBe("no-referrer");
    expect(page.headers.get("cache-control")).toBe("no-store");
    expect(await page.text()).toContain("Crea tu clave personal");
    expect((await get("activar.js")).status).toBe(200);
    const r = await post("trabajador/activar", { token: "token-falso", clave: "clave-larga-123" });
    expect(r.status).toBeGreaterThanOrEqual(400);
    expect(r.status).toBeLessThan(500);
  });

  it("sincronización por HTTP: push, pull, conflicto 409 y anulación", async () => {
    const obra = { id: "obra-http", nombre: "Obra HTTP", ubicacion: "Temuco", mandante: "M", prevencionistaId: "p", supervisorIds: [] };
    const p = await post("sync/push", { cambios: [{ operacion: "guardar", modulo: "prevencion", entidad: "obras", id: "obra-http", version: 0, datos: obra }] }, adminToken);
    expect(p.status).toBe(200);
    expect((await p.json()).resultados[0].estado).toBe("aceptado");
    const pull = await (await get("sync/pull?cursor=0", adminToken)).json();
    expect(pull.cambios.some((c: { id: string }) => c.id === "obra-http")).toBe(true);
    const put = (version: number) =>
      fetch(`${base}/registros/prevencion/obras/obra-http`, { method: "PUT", headers: { "Content-Type": "application/json", Authorization: `Bearer ${adminToken}` }, body: JSON.stringify({ version, datos: { ...obra, nombre: "Obra HTTP 2" } }) });
    expect((await put(1)).status).toBe(200);
    const viejo = await put(1);
    expect(viejo.status).toBe(409);
    expect((await viejo.json()).servidor.version).toBe(2);
    const anular = await post("registros/prevencion/obras/obra-http/anular", { version: 2, motivo: "Obra cerrada por error" }, adminToken);
    expect(anular.status).toBe(200);
    expect((await get("registros/prevencion/obras/obra-http/historial", adminToken)).status).toBe(200);
    expect((await post("sync/push", { cambios: [] }, adminToken)).status).toBe(400);
    expect((await get("sync/pull")).status).toBe(401);
  });

  it("archivos por HTTP: sube una foto y la descarga con su huella", async () => {
    const png = Buffer.concat([Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]), Buffer.from("foto")]);
    const fd = new FormData();
    fd.append("modulo", "calidad");
    fd.append("archivo", new Blob([png], { type: "image/png" }), "obs.png");
    const up = await fetch(`${base}/archivos`, { method: "POST", headers: { Authorization: `Bearer ${adminToken}` }, body: fd });
    expect(up.status).toBe(201);
    const { id, sha256 } = await up.json();
    const down = await get(`archivos/${id}`, adminToken);
    expect(down.status).toBe(200);
    expect(down.headers.get("x-sha256")).toBe(sha256);
    expect(Buffer.from(await down.arrayBuffer()).equals(png)).toBe(true);
  });

  it("credencial de fiscalizador incorrecta: 401", async () => {
    expect((await post("fiscalizador/login", { rutEmpresa: rut, credencial: "mala" })).status).toBe(401);
  });
});
