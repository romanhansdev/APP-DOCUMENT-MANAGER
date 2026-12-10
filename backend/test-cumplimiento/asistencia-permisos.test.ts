import { afterAll, afterEach, describe, expect, it } from "vitest";
import { closePool, withActor } from "@/server/db";
import { marcar, corregirMarca, aceptarCorreccion, reporteMarcas } from "@/server/services/asistencia";
import { crearUsuario } from "@/server/services/empresas";
import { crearTrabajador } from "@/server/services/trabajadores";
import { crearEntrega } from "@/server/services/epp";
import { crearEmpresa } from "@/server/services/empresas";
import { loginUsuario } from "@/server/auth";
import { PERMISOS, puede } from "@/server/permisos";
import { empresaDemo, rutFicticio, trabajadorConClave } from "./helpers";

afterAll(closePool);
afterEach(() => {
  process.env.ASISTENCIA_MODO = "apagado";
});

describe("Asistencia apagada hasta certificación (Res. Exenta 38)", () => {
  it("la API rechaza marcaciones con el módulo apagado", async () => {
    const e = await empresaDemo();
    const w = await trabajadorConClave(e.admin, e.rut);
    await expect(marcar(w.actor, { tipo: "entrada" })).rejects.toMatchObject({ status: 503, code: "asistencia_deshabilitada" });
  });

  it("la base de datos también rechaza la marca aunque se salte la API", async () => {
    const e = await empresaDemo();
    const w = await trabajadorConClave(e.admin, e.rut);
    await expect(
      withActor(w.actor, (tx) =>
        tx.query(
          "insert into dm.marcaciones (empresa_id, trabajador_id, tipo, marcado_en, origen, codigo_verificacion) values ($1, $2, 'entrada', now(), 'online', 'X')",
          [e.empresaId, w.id],
        ),
      ),
    ).rejects.toMatchObject({ status: 403 });
  });

  it("en modo demo solo marcan empresas ficticias", async () => {
    process.env.ASISTENCIA_MODO = "demo";
    const demo = await empresaDemo();
    const wd = await trabajadorConClave(demo.admin, demo.rut);
    const m = await marcar(wd.actor, { tipo: "entrada" });
    expect(m.codigo).toHaveLength(16);

    const rut = rutFicticio();
    const real = await crearEmpresa({ rut, razonSocial: "Empresa real", esDemo: false, admin: { email: `real-${rut}@x.cl`, nombre: "Admin", password: "clave-admin-123" } });
    const s = await loginUsuario(`real-${rut}@x.cl`, "clave-admin-123", null);
    const wr = await trabajadorConClave(s.actor, rut);
    await expect(marcar(wr.actor, { tipo: "entrada" })).rejects.toMatchObject({ status: 403 });
    expect(real.empresaId).toBeTruthy();
  });

  it("ASI-03/04: marca offline conserva su hora; la corrección es un registro nuevo aceptado por el trabajador", async () => {
    process.env.ASISTENCIA_MODO = "demo";
    const e = await empresaDemo();
    const w = await trabajadorConClave(e.admin, e.rut);
    const hora = "2026-12-07T08:00:00-03:00";
    const m = await marcar(w.actor, { tipo: "entrada", marcadoEn: hora });
    expect(m.origen).toBe("offline_sincronizada");
    expect(new Date(m.marcadoEn).toISOString()).toBe(new Date(hora).toISOString());
    await expect(marcar(w.actor, { tipo: "entrada", marcadoEn: hora })).rejects.toMatchObject({ status: 409 });
    const c = await corregirMarca(e.admin, m.id, { marcadoEn: "2026-12-07T07:55:00-03:00", motivo: "Reloj del teléfono atrasado" });
    await aceptarCorreccion(w.actor, c.id);
    const rep = await reporteMarcas(e.admin, { desde: "2026-12-07", hasta: "2026-12-07" });
    expect(rep).toHaveLength(2);
    await expect(withActor(e.admin, (tx) => tx.query("update dm.marcaciones set tipo = 'salida' where id = $1", [m.id]))).rejects.toMatchObject({ status: 403 });
  });
});

describe("Matriz de permisos por rol (SEG-02)", () => {
  it("cada permiso solo lo tienen los roles de la matriz", () => {
    const roles = ["admin", "rrhh", "prevencionista", "supervisor"] as const;
    for (const [permiso, permitidos] of Object.entries(PERMISOS)) {
      for (const rol of roles) {
        const actor = { tipo: "usuario" as const, id: "x", empresaId: "y", rol };
        expect(puede(actor, permiso as keyof typeof PERMISOS)).toBe((permitidos as readonly string[]).includes(rol));
      }
      expect(puede({ tipo: "fiscalizador", empresaId: "y" }, permiso as keyof typeof PERMISOS)).toBe(false);
      expect(puede({ tipo: "trabajador", id: "x", empresaId: "y" }, permiso as keyof typeof PERMISOS)).toBe(false);
    }
  });

  it("supervisor no crea trabajadores y RR.HH. no registra entregas de EPP", async () => {
    const e = await empresaDemo();
    for (const rol of ["supervisor", "rrhh"]) {
      await crearUsuario(e.admin, { email: `${rol}-${e.empresaId}@prueba.cl`, nombre: rol, rol, password: "clave-rol-1234" });
    }
    const sup = (await loginUsuario(`supervisor-${e.empresaId}@prueba.cl`, "clave-rol-1234", null)).actor;
    const rrhh = (await loginUsuario(`rrhh-${e.empresaId}@prueba.cl`, "clave-rol-1234", null)).actor;
    await expect(crearTrabajador(sup, { rut: rutFicticio(), nombre: "Nadie Nunca", correoPersonal: "n@gmail.com" })).rejects.toMatchObject({ status: 403 });
    const w = await trabajadorConClave(e.admin, e.rut);
    await expect(crearEntrega(rrhh, { trabajadorId: w.id, obra: "Obra", fecha: "2026-12-07", items: [{ descripcion: "Casco", cantidad: 1 }] })).rejects.toMatchObject({ status: 403 });
    await expect(crearEntrega(w.actor, { trabajadorId: w.id, obra: "Obra", fecha: "2026-12-07", items: [{ descripcion: "Casco", cantidad: 1 }] })).rejects.toMatchObject({ status: 403 });
  });
});
