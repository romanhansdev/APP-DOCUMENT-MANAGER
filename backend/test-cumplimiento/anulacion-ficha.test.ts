import { afterAll, beforeAll, describe, expect, it } from "vitest";
import { closePool, withActor } from "@/server/db";
import { anularEntrega, crearEntrega, fichaEpp, fichaEppPdf, listarCatalogo, registrarDevolucion, responderEntrega } from "@/server/services/epp";
import { anularCharla, crearCharla, responderCharla } from "@/server/services/charlas";
import { listarAuditoria } from "@/server/services/fiscalizador";
import { crearUsuario } from "@/server/services/empresas";
import { loginUsuario } from "@/server/auth";
import { empresaDemo, red, trabajadorConClave } from "./helpers";

afterAll(closePool);

const items = [{ descripcion: "Casco", cantidad: 1 }, { descripcion: "Guantes", cantidad: 2, observacion: "Talla L" }];

describe("Registros firmados: no se borran, solo se anulan con motivo", () => {
  let e: Awaited<ReturnType<typeof empresaDemo>>;
  let w: Awaited<ReturnType<typeof trabajadorConClave>>;
  beforeAll(async () => {
    e = await empresaDemo();
    w = await trabajadorConClave(e.admin, e.rut);
  });

  it("una charla firmada no se puede borrar ni editar, ni siquiera con SQL directo del rol de la app", async () => {
    const c = await crearCharla(e.admin, { tema: "Orden y aseo", relator: "D. Flores", modalidad: "presencial", lugar: "Faena", obra: "Obra", fecha: "2026-12-07", trabajadorIds: [w.id] });
    await responderCharla(w.actor, c.id, { clave: "clave-trabajador", decision: "firma" }, red);
    await expect(withActor(e.admin, (tx) => tx.query("delete from dm.charlas where id = $1", [c.id]))).rejects.toMatchObject({ status: 403 });
    await expect(withActor(e.admin, (tx) => tx.query("update dm.charlas set tema = 'otro' where id = $1", [c.id]))).rejects.toMatchObject({ status: 403 });
  });

  it("anular exige motivo, queda auditado y bloquea nuevas firmas", async () => {
    const w2 = await trabajadorConClave(e.admin, e.rut);
    const c = await crearCharla(e.admin, { tema: "Trabajo en altura", relator: "D. Flores", modalidad: "presencial", lugar: "Faena", obra: "Obra", fecha: "2026-12-07", trabajadorIds: [w.id, w2.id] });
    await responderCharla(w.actor, c.id, { clave: "clave-trabajador", decision: "firma" }, red);
    await expect(anularCharla(e.admin, c.id, "")).rejects.toMatchObject({ status: 400 });
    await anularCharla(e.admin, c.id, "Se registró en la obra equivocada");
    await expect(responderCharla(w2.actor, c.id, { clave: "clave-trabajador", decision: "firma" }, red)).rejects.toMatchObject({ status: 409 });
    await expect(anularCharla(e.admin, c.id, "Otra vez")).rejects.toMatchObject({ status: 409 });
    const log = await listarAuditoria(e.admin, { limite: 500 });
    expect(log.some((x: { accion: string; objeto_id: string }) => x.accion === "charla.anulada" && x.objeto_id === c.id)).toBe(true);
  });

  it("un supervisor no puede anular; una entrega anulada no se puede firmar", async () => {
    await crearUsuario(e.admin, { email: `sup-${Date.now()}@prueba.cl`, nombre: "Supervisor", rol: "supervisor", password: "clave-supervisor-1" });
    const ent = await crearEntrega(e.admin, { trabajadorId: w.id, obra: "Obra", fecha: "2026-12-07", items });
    await anularEntrega(e.admin, ent.id, "Error en la talla de los guantes");
    await expect(responderEntrega(w.actor, ent.id, { clave: "clave-trabajador", decision: "firma" }, red)).rejects.toMatchObject({ status: 409 });
    await expect(withActor(e.admin, (tx) => tx.query("delete from dm.entregas_epp where id = $1", [ent.id]))).rejects.toMatchObject({ status: 403 });
  });

  it("un supervisor no tiene permiso para anular", async () => {
    const email = `sup2-${Date.now()}@prueba.cl`;
    await crearUsuario(e.admin, { email, nombre: "Supervisor 2", rol: "supervisor", password: "clave-supervisor-2" });
    const sup = (await loginUsuario(email, "clave-supervisor-2", null)).actor;
    const ent = await crearEntrega(e.admin, { trabajadorId: w.id, obra: "Obra", fecha: "2026-12-07", items });
    await expect(anularEntrega(sup, ent.id, "No corresponde")).rejects.toMatchObject({ status: 403 });
  });
});

describe("Ficha Control de EPP (hoja de obra)", () => {
  let e: Awaited<ReturnType<typeof empresaDemo>>;
  let w: Awaited<ReturnType<typeof trabajadorConClave>>;
  beforeAll(async () => {
    e = await empresaDemo();
    w = await trabajadorConClave(e.admin, e.rut);
  });

  it("la empresa parte con el catálogo de la hoja: casco, guantes, antiparra, zapatos, tapón, arnés y mascarilla", async () => {
    const cat = (await listarCatalogo(e.admin)).map((x: { nombre: string }) => x.nombre);
    for (const n of ["Casco", "Guantes", "Antiparra", "Zapatos de seguridad", "Tapón auditivo", "Arnés", "Mascarilla"]) expect(cat).toContain(n);
  });

  it("arma la ficha con entrega firmada, devolución firmada por bodega y observaciones; genera el PDF", async () => {
    const ent = await crearEntrega(e.admin, { trabajadorId: w.id, obra: "Obra", fecha: "2026-12-01", items });
    await expect(withActor(e.admin, async (tx) => {
      const { rows } = await tx.query("select id from dm.entrega_epp_items where entrega_id = $1 limit 1", [ent.id]);
      return registrarDevolucion(e.admin, rows[0].id, { fecha: "2026-12-05" });
    })).rejects.toMatchObject({ status: 409 }); // sin firma no hay devolución
    await responderEntrega(w.actor, ent.id, { clave: "clave-trabajador", decision: "firma" }, red);
    let ficha = await fichaEpp(e.admin, w.id);
    const casco = ficha.filas.find((f: { elemento: string }) => f.elemento === "Casco")!;
    expect(casco.firma).toBe("Firmada con clave");
    await registrarDevolucion(e.admin, casco.item_id, { fecha: "2026-12-06", observacion: "Casco trizado" });
    await expect(registrarDevolucion(e.admin, casco.item_id, { fecha: "2026-12-07" })).rejects.toMatchObject({ status: 409 });
    ficha = await fichaEpp(w.actor, w.id); // el propio trabajador ve su ficha
    const fila = ficha.filas.find((f: { elemento: string }) => f.elemento === "Casco")!;
    expect(fila.fecha_devolucion).toBe("2026-12-06");
    expect(fila.recibido_por_nombre).toBe("Admin Prueba");
    expect(ficha.filas.find((f: { elemento: string }) => f.elemento === "Guantes")!.observacion).toBe("Talla L");
    const { pdf } = await fichaEppPdf(e.admin, w.id);
    expect(pdf.subarray(0, 5).toString()).toBe("%PDF-");
  });

  it("un trabajador no ve la ficha de otro", async () => {
    const otro = await trabajadorConClave(e.admin, e.rut);
    await expect(fichaEpp(otro.actor, w.id)).rejects.toMatchObject({ status: 404 });
  });
});
