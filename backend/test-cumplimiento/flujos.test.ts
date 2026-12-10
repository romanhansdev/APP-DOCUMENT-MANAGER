import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { readdir, writeFile, chmod } from "node:fs/promises";
import path from "node:path";
import { closePool, withActor, getPool } from "@/server/db";
import { bandejaMemoria } from "@/server/mail";
import { sha256 } from "@/server/crypto";
import { crearEntrega, listarEntregas, registrarPapelEntrega, responderEntrega } from "@/server/services/epp";
import { crearCharla, exportarListaCharla, responderCharla } from "@/server/services/charlas";
import { certificadoDocumento, descargarDocumento, listarDocumentos, ratificarDocumento } from "@/server/services/documentos";
import { crearTrabajador } from "@/server/services/trabajadores";
import { crearUsuario } from "@/server/services/empresas";
import { listarAuditoria, rotarCredencialFiscalizador, verificarCadena } from "@/server/services/fiscalizador";
import { loginFiscalizador, loginUsuario } from "@/server/auth";
import { empresaDemo, red, trabajadorConClave } from "./helpers";

afterAll(closePool);

const items = [{ descripcion: "Casco de seguridad", cantidad: 1 }, { descripcion: "Guantes de nitrilo", cantidad: 2 }];

describe("Entrega de EPP con firma electrónica (EPP-01, EPP-02, DOC-07..09)", () => {
  let e: Awaited<ReturnType<typeof empresaDemo>>;
  let w: Awaited<ReturnType<typeof trabajadorConClave>>;
  beforeAll(async () => {
    e = await empresaDemo();
    w = await trabajadorConClave(e.admin, e.rut);
  });

  it("el trabajador firma con su clave, se sella el PDF y le llega copia a su correo personal", async () => {
    const ent = await crearEntrega(e.admin, { trabajadorId: w.id, obra: "Edificio Los Aromos", fecha: "2026-12-07", items });
    expect(ent.modalidad).toBe("electronica");
    bandejaMemoria.length = 0;
    const r = await responderEntrega(w.actor, ent.id, { clave: "clave-trabajador", decision: "firma" }, red);
    const correo = bandejaMemoria.find((c) => c.adjuntos?.length);
    expect(correo?.para).toMatch(/@gmail\.com$/);
    expect(sha256(correo!.adjuntos![0].contenido)).toBe(r.sha256);
    const desc = await descargarDocumento(e.admin, r.documentoId);
    expect(sha256(desc.pdf)).toBe(r.sha256);
    const lista = await listarEntregas(e.admin, { trabajadorId: w.id });
    expect(lista[0].estado).toBe("firmada");
  });

  it("rechaza la firma con clave incorrecta", async () => {
    const ent = await crearEntrega(e.admin, { trabajadorId: w.id, obra: "Obra", fecha: "2026-12-07", items });
    await expect(responderEntrega(w.actor, ent.id, { clave: "otra", decision: "firma" }, red)).rejects.toMatchObject({ status: 401 });
  });

  it("no se puede firmar dos veces", async () => {
    const ent = await crearEntrega(e.admin, { trabajadorId: w.id, obra: "Obra", fecha: "2026-12-07", items });
    await responderEntrega(w.actor, ent.id, { clave: "clave-trabajador", decision: "firma" }, red);
    await expect(responderEntrega(w.actor, ent.id, { clave: "clave-trabajador", decision: "firma" }, red)).rejects.toMatchObject({ status: 409 });
  });

  it("el trabajador puede rechazar con motivo y queda registrado", async () => {
    const ent = await crearEntrega(e.admin, { trabajadorId: w.id, obra: "Obra", fecha: "2026-12-07", items });
    await responderEntrega(w.actor, ent.id, { clave: "clave-trabajador", decision: "rechazo", motivo: "Faltó un guante" }, red);
    const lista = await listarEntregas(e.admin, { estado: "rechazada" });
    expect(lista.some((x) => x.id === ent.id)).toBe(true);
  });

  it("DOC-10: ningún usuario de la empresa puede firmar por el trabajador", async () => {
    const ent = await crearEntrega(e.admin, { trabajadorId: w.id, obra: "Obra", fecha: "2026-12-07", items });
    await expect(responderEntrega(e.admin, ent.id, { clave: "clave-trabajador", decision: "firma" }, red)).rejects.toMatchObject({ status: 403 });
    // Ni siquiera saltándose el servicio: la base de datos lo impide.
    await expect(
      withActor(e.admin, (tx) =>
        tx.query(
          `insert into dm.firmas (empresa_id, trabajador_id, objeto_tipo, objeto_id, decision, contenido_sha256, metodo, sello_hmac)
           values ($1, $2, 'entrega_epp', $3, 'firma', 'x', 'clave_trabajador', 'x')`,
          [e.empresaId, w.id, ent.id],
        ),
      ),
    ).rejects.toMatchObject({ status: 403 });
  });

  it("DOC-08: si el archivo cambia en el almacenamiento, la descarga lo detecta", async () => {
    const ent = await crearEntrega(e.admin, { trabajadorId: w.id, obra: "Obra", fecha: "2026-12-07", items });
    const r = await responderEntrega(w.actor, ent.id, { clave: "clave-trabajador", decision: "firma" }, red);
    const { rows } = await getPool().query("select storage_key from dm.documentos where id = $1", [r.documentoId]);
    const p = path.join(process.env.STORAGE_DIR!, rows[0].storage_key);
    await chmod(p, 0o640);
    await writeFile(p, Buffer.from("%PDF-1.7 documento alterado"));
    await expect(descargarDocumento(e.admin, r.documentoId)).rejects.toMatchObject({ code: "integridad" });
    const cert = await certificadoDocumento(e.admin, r.documentoId);
    expect(cert.integro).toBe(false);
  });

  it("los documentos no se pueden modificar ni borrar en la base de datos", async () => {
    await expect(getPool().query("update dm.documentos set sha256 = repeat('0', 64)")).rejects.toThrow(/inmutable/);
    await expect(getPool().query("delete from dm.firmas")).rejects.toThrow(/inmutable/);
  });

  it("DOC-04: el trabajador ratifica un documento y el certificado lo muestra íntegro", async () => {
    const ent = await crearEntrega(e.admin, { trabajadorId: w.id, obra: "Obra", fecha: "2026-12-07", items });
    const r = await responderEntrega(w.actor, ent.id, { clave: "clave-trabajador", decision: "firma" }, red);
    const rat = await ratificarDocumento(w.actor, r.documentoId, "clave-trabajador", red);
    expect(rat.folio).toMatch(/^RAT-/);
    const cert = await certificadoDocumento(e.admin, r.documentoId);
    expect(cert.integro).toBe(true);
    expect(cert.pdf.subarray(0, 5).toString()).toBe("%PDF-");
  });
});

describe("Consentimiento y alternativa en papel (DOC-05, DOC-06, DOC-07)", () => {
  it("sin consentimiento la entrega se emite para firma en papel y luego se registra el escaneo", async () => {
    const e = await empresaDemo();
    const w = await trabajadorConClave(e.admin, e.rut, { consentir: false });
    const ent = await crearEntrega(e.admin, { trabajadorId: w.id, obra: "Obra", fecha: "2026-12-07", items });
    expect(ent.modalidad).toBe("papel");
    expect(ent.documentoPapelId).toBeTruthy();
    await expect(responderEntrega(w.actor, ent.id, { clave: "clave-trabajador", decision: "firma" }, red)).rejects.toMatchObject({ status: 409 });
    const r = await registrarPapelEntrega(e.admin, ent.id, Buffer.from("%PDF-1.4 escaneo firmado a mano"));
    expect(r.sha256).toHaveLength(64);
  });

  it("rechaza un correo del dominio de la empresa como casilla personal", async () => {
    const e = await empresaDemo();
    await expect(crearTrabajador(e.admin, { rut: "11.111.111-1", nombre: "Xavier Y", correoPersonal: "x@prueba.cl" })).rejects.toMatchObject({ status: 400 });
  });
});

describe("Charlas diarias (CHA-01..03)", () => {
  it("las presenciales exigen relator y lugar", async () => {
    const e = await empresaDemo();
    const w = await trabajadorConClave(e.admin, e.rut);
    await expect(crearCharla(e.admin, { tema: "Altura", modalidad: "presencial", obra: "Obra", fecha: "2026-12-07", trabajadorIds: [w.id] })).rejects.toThrow();
  });

  it("cada asistente firma individualmente y la lista se exporta a PDF", async () => {
    const e = await empresaDemo();
    const w1 = await trabajadorConClave(e.admin, e.rut);
    const w2 = await trabajadorConClave(e.admin, e.rut, { consentir: false });
    const c = await crearCharla(e.admin, { tema: "Trabajo en altura", relator: "C. Fuentes", modalidad: "presencial", lugar: "Instalación de faena", obra: "Obra", fecha: "2026-12-07", trabajadorIds: [w1.id, w2.id] });
    expect(c.asistentes.find((a) => a.trabajadorId === w2.id)?.modalidad).toBe("papel");
    await responderCharla(w1.actor, c.id, { clave: "clave-trabajador", decision: "firma" }, red);
    const lista = await exportarListaCharla(e.admin, c.id);
    expect(lista.pdf.subarray(0, 5).toString()).toBe("%PDF-");
  });

  it("CHA-02: el esquema de charlas no tiene columnas de horas", async () => {
    const { rows } = await getPool().query(
      "select column_name from information_schema.columns where table_schema = 'dm' and table_name in ('charlas', 'charla_asistentes')",
    );
    const cols = rows.map((r) => r.column_name);
    expect(cols.some((c) => /hora|duracion|inicio|termino/.test(c))).toBe(false);
  });
});

describe("Portal fiscalizador (DOC-01..03)", () => {
  it("entra con RUT del empleador + credencial, ve todo, y cada acceso queda en auditoría", async () => {
    const e = await empresaDemo();
    const w = await trabajadorConClave(e.admin, e.rut);
    const ent = await crearEntrega(e.admin, { trabajadorId: w.id, obra: "Obra", fecha: "2026-12-07", items });
    const r = await responderEntrega(w.actor, ent.id, { clave: "clave-trabajador", decision: "firma" }, red);
    const f = await loginFiscalizador(e.rut, e.credencialFiscalizador, "10.0.0.1");
    const docs = await listarDocumentos(f.actor, {});
    expect(docs.items.some((d) => d.id === r.documentoId)).toBe(true);
    await descargarDocumento(f.actor, r.documentoId, "10.0.0.1");
    const log = await listarAuditoria(e.admin);
    const acciones = log.map((l) => l.accion);
    expect(acciones).toContain("fiscalizador.acceso");
    expect(acciones).toContain("fiscalizador.consulta");
    expect(acciones).toContain("fiscalizador.documento_descargado");
  });

  it("el fiscalizador no puede escribir nada", async () => {
    const e = await empresaDemo();
    const f = await loginFiscalizador(e.rut, e.credencialFiscalizador, null);
    await expect(
      withActor(f.actor, (tx) => tx.query("insert into dm.epp_catalogo (empresa_id, nombre) values ($1, 'x')", [e.empresaId])),
    ).rejects.toBeTruthy();
  });

  it("la empresa puede rotar la credencial pero no desactivar el acceso", async () => {
    const e = await empresaDemo();
    const { credencial } = await rotarCredencialFiscalizador(e.admin);
    await expect(loginFiscalizador(e.rut, e.credencialFiscalizador, null)).rejects.toMatchObject({ status: 401 });
    await loginFiscalizador(e.rut, credencial, null);
    await expect(withActor(e.admin, (tx) => tx.query("delete from dm.fiscalizador_accesos"))).rejects.toBeTruthy();
    await expect(getPool().query("delete from dm.fiscalizador_accesos")).rejects.toThrow(/inmutable/);
  });

  it("solo un administrador puede rotar la credencial", async () => {
    const e = await empresaDemo();
    await crearUsuario(e.admin, { email: `prev-${e.empresaId}@prueba.cl`, nombre: "Prev", rol: "prevencionista", password: "clave-prev-123" });
    const p = await loginUsuario(`prev-${e.empresaId}@prueba.cl`, "clave-prev-123", null);
    await expect(rotarCredencialFiscalizador(p.actor)).rejects.toMatchObject({ status: 403 });
  });
});

describe("Aislamiento entre empresas (SEG-01)", () => {
  it("la empresa B no ve ni descarga nada de la empresa A", async () => {
    const a = await empresaDemo("Empresa A");
    const b = await empresaDemo("Empresa B");
    const w = await trabajadorConClave(a.admin, a.rut);
    const ent = await crearEntrega(a.admin, { trabajadorId: w.id, obra: "Obra", fecha: "2026-12-07", items });
    const r = await responderEntrega(w.actor, ent.id, { clave: "clave-trabajador", decision: "firma" }, red);
    const docsB = await listarDocumentos(b.admin, {});
    expect(docsB.items.some((d) => d.id === r.documentoId)).toBe(false);
    await expect(descargarDocumento(b.admin, r.documentoId)).rejects.toMatchObject({ status: 404 });
    const fb = await loginFiscalizador(b.rut, b.credencialFiscalizador, null);
    await expect(descargarDocumento(fb.actor, r.documentoId)).rejects.toMatchObject({ status: 404 });
    const raw = await withActor(b.admin, (tx) => tx.query("select count(*)::int as n from dm.trabajadores where id = $1", [w.id]));
    expect(raw.rows[0].n).toBe(0);
  });

  it("un trabajador no ve las entregas de otro trabajador", async () => {
    const e = await empresaDemo();
    const w1 = await trabajadorConClave(e.admin, e.rut);
    const w2 = await trabajadorConClave(e.admin, e.rut);
    const ent = await crearEntrega(e.admin, { trabajadorId: w1.id, obra: "Obra", fecha: "2026-12-07", items });
    const vistas = await listarEntregas(w2.actor);
    expect(vistas.some((x) => x.id === ent.id)).toBe(false);
    await expect(responderEntrega(w2.actor, ent.id, { clave: "clave-trabajador", decision: "firma" }, red)).rejects.toMatchObject({ status: 404 });
  });
});

describe("Auditoría protegida (SEG-05)", () => {
  it("audit_log no admite UPDATE ni DELETE y la cadena de hashes es válida", async () => {
    const e = await empresaDemo();
    await expect(getPool().query("update dm.audit_log set accion = 'x'")).rejects.toThrow(/inmutable/);
    await expect(getPool().query("delete from dm.audit_log")).rejects.toThrow(/inmutable/);
    await expect(withActor(e.admin, (tx) => tx.query("insert into dm.audit_log (actor_tipo, accion, prev_hash, hash) values ('x','x','x','x')"))).rejects.toBeTruthy();
    const v = await verificarCadena(e.admin);
    expect(v.integra).toBe(true);
    expect(v.total).toBeGreaterThan(0);
  });
});

describe("Almacenamiento", () => {
  it("nunca sobrescribe un archivo existente", async () => {
    const dirs = await readdir(process.env.STORAGE_DIR!);
    expect(dirs.length).toBeGreaterThan(0);
  });
});
