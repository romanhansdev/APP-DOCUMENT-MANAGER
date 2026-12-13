import { beforeAll, describe, expect, it } from "vitest";
import { loginUsuario } from "@/server/auth";
import type { Actor } from "@/server/db";
import { crearUsuario } from "@/server/services/empresas";
import { asignarModulo, pull, push } from "@/server/registros/registros";
import { empresaDemo } from "./helpers";

type Usuario = Extract<Actor, { tipo: "usuario" }>;

async function usuario(admin: Actor, nombre: string) {
  const email = `${nombre}-${Date.now()}-${Math.random().toString(36).slice(2)}@prueba.cl`;
  await crearUsuario(admin, { email, nombre, rol: "supervisor", password: "clave-usuario-123" });
  return (await loginUsuario(email, "clave-usuario-123", "127.0.0.1")).actor as Usuario;
}
const guardar = (entidad: string, datos: Record<string, any>, version = 0) =>
  ({ operacion: "guardar", modulo: "calidad", entidad, id: String(datos.id), version, datos });

const uuid = "6f1c2b0e-8a7d-4c1e-9f3a-2b5d7e9c0a11";
const observacion = (extra: Record<string, unknown> = {}) => ({
  id: "obs-1", casaId: "casa-1", partidaId: "pt-1", elementoPlanoId: "M1", descripcion: "Fisura en muro",
  estado: "pendiente", fechaCreacion: "2026-12-10T10:00:00.000", fotoArchivoId: uuid, historial: [], ...extra,
});
const produccion = (extra: Record<string, unknown> = {}) => ({
  id: "prod-1", proyectoId: "proy-a", proyectoNombre: "Edificio A", torre: "A", piso: "3", unidad: "302",
  esRecintoComun: false, partida: "Tabiquería", trabajadorId: "12345678-5", trabajadorNombre: "Juan Pérez",
  montoClp: 45000, esExtra: false, fechaRegistro: "2026-12-10T10:00:00.000",
  estadoEntrega: "pendiente", aprobacion: "sinRevisar", historial: [], ...extra,
});
const foto = { path: "/local/foto.jpg", archivoId: uuid, fecha: "2026-12-11T12:00:00.000" };

describe("Calidad: hojas de levantamiento y producción", () => {
  let admin: Usuario;
  let sup: Usuario;
  let adminCalidad: Usuario;

  beforeAll(async () => {
    const emp = await empresaDemo("Constructora Calidad");
    admin = emp.admin;
    sup = await usuario(admin, "supcal");
    adminCalidad = await usuario(admin, "admcal");
    await asignarModulo(admin, sup.id, "calidad", { rol: "supervisor", alcance: ["proy-a"] });
    await asignarModulo(admin, adminCalidad.id, "calidad", { rol: "administrador" });
  });

  it("observación: el supervisor asigna y levanta con foto; solo el administrador aprueba", async () => {
    let r = await push(sup, [guardar("observaciones", observacion())]);
    expect(r.resultados[0].estado).toBe("aceptado");
    r = await push(sup, [guardar("observaciones", observacion({ estado: "levantada" }), 1)]);
    expect(r.resultados[0]).toMatchObject({ estado: "rechazado", error: "regla_negocio" });
    r = await push(sup, [guardar("observaciones", observacion({
      estado: "levantada", responsableId: "12345678-5", responsableNombre: "Juan Pérez",
      evidenciaArchivoId: uuid, fechaLevantamiento: "2026-12-11T12:00:00.000",
      historial: [{ fecha: "2026-12-11T12:00:00.000", texto: "Levantada", autor: "Sup" }],
    }), 1)]);
    expect(r.resultados[0]).toMatchObject({ estado: "aceptado", version: 2 });
    const aprobada = observacion({ estado: "levantada", evidenciaArchivoId: uuid, fechaAprobacion: "2026-12-12T09:00:00.000", aprobadaPor: "Adm" });
    r = await push(sup, [guardar("observaciones", aprobada, 2)]);
    expect(r.resultados[0]).toMatchObject({ estado: "rechazado", error: "regla_negocio" });
    r = await push(adminCalidad, [guardar("observaciones", aprobada, 2)]);
    expect(r.resultados[0]).toMatchObject({ estado: "aceptado", version: 3 });
    r = await push(sup, [guardar("observaciones", { ...aprobada, descripcion: "cambio" }, 3)]);
    expect(r.resultados[0]).toMatchObject({ estado: "rechazado", error: "regla_negocio" });
  });

  it("producción: valida montos en CLP, exige foto para entregar y aprobación del administrador", async () => {
    let r = await push(sup, [guardar("produccion", produccion({ montoClp: 10.5 }))]);
    expect(r.resultados[0].estado).toBe("rechazado");
    r = await push(sup, [guardar("produccion", produccion())]);
    expect(r.resultados[0].estado).toBe("aceptado");
    r = await push(sup, [guardar("produccion", produccion({ estadoEntrega: "entregado" }), 1)]);
    expect(r.resultados[0]).toMatchObject({ estado: "rechazado", error: "regla_negocio" });
    r = await push(sup, [guardar("produccion", produccion({ estadoEntrega: "entregado", fotoEntrega: foto, fechaEntrega: foto.fecha }), 1)]);
    expect(r.resultados[0]).toMatchObject({ estado: "aceptado", version: 2 });
    const aprobado = produccion({ estadoEntrega: "entregado", fotoEntrega: foto, aprobacion: "aprobado", aprobadoPor: "Adm" });
    r = await push(sup, [guardar("produccion", aprobado, 2)]);
    expect(r.resultados[0]).toMatchObject({ estado: "rechazado", error: "regla_negocio" });
    r = await push(adminCalidad, [guardar("produccion", aprobado, 2)]);
    expect(r.resultados[0]).toMatchObject({ estado: "aceptado", version: 3 });
    r = await push(sup, [guardar("produccion", { ...aprobado, montoClp: 99000 }, 3)]);
    expect(r.resultados[0]).toMatchObject({ estado: "rechazado", error: "regla_negocio" });
  });

  it("producción: rechazar exige motivo y el supervisor solo ve su proyecto", async () => {
    await push(admin, [guardar("produccion", produccion({ id: "prod-b", proyectoId: "proy-b" }))]);
    const fuera = await push(sup, [guardar("produccion", produccion({ id: "prod-c", proyectoId: "proy-b" }))]);
    expect(fuera.resultados[0].estado).toBe("rechazado");
    let r = await push(adminCalidad, [guardar("produccion", produccion({ id: "prod-b", proyectoId: "proy-b", aprobacion: "rechazado" }), 1)]);
    expect(r.resultados[0]).toMatchObject({ estado: "rechazado", error: "regla_negocio" });
    r = await push(adminCalidad, [guardar("produccion", produccion({ id: "prod-b", proyectoId: "proy-b", aprobacion: "rechazado", motivoRechazo: "Falta terminación" }), 1)]);
    expect(r.resultados[0].estado).toBe("aceptado");
    const p = await pull(sup, { cursor: "0", modulos: ["calidad"] });
    const ids = p.cambios.filter((c) => c.entidad === "produccion").map((c) => c.id);
    expect(ids).toContain("prod-1");
    expect(ids).not.toContain("prod-b");
  });

  it("equipos: el supervisor agrupa varios trabajadores y sincroniza el equipo", async () => {
    const equipo = {
      id: "equipo-terminaciones",
      nombre: "Terminaciones Torre C",
      trabajadorIds: ["12345678-5", "11111111-1"],
      obra: "Edificio A",
    };
    const r = await push(sup, [guardar("equipos_produccion", equipo)]);
    expect(r.resultados[0]).toMatchObject({ estado: "aceptado", version: 1 });

    const p = await pull(sup, { cursor: "0", modulos: ["calidad"] });
    const guardado = p.cambios.find(
      (c) => c.entidad === "equipos_produccion" && c.id === equipo.id,
    );
    expect(guardado?.datos).toMatchObject(equipo);
  });

  it("cuadrillas y reparto: el monto se reparte en 100% y la cuadrilla respeta el proyecto", async () => {
    const cuadrilla = (extra: Record<string, unknown> = {}) => ({
      id: "cu-1", proyectoId: "proy-a", nombre: "Equipo Norte", activa: true, fechaCreacion: "2026-12-10T10:00:00.000",
      miembros: [{ trabajadorId: "12345678-5", nombre: "Juan Pérez" }, { trabajadorId: "11111111-1", nombre: "Pedro Soto" }], ...extra,
    });
    let r = await push(sup, [guardar("cuadrillas", cuadrilla({ miembros: [] }))]);
    expect(r.resultados[0].estado).toBe("rechazado");
    r = await push(sup, [guardar("cuadrillas", cuadrilla())]);
    expect(r.resultados[0].estado).toBe("aceptado");
    r = await push(sup, [guardar("cuadrillas", cuadrilla({ id: "cu-2", proyectoId: "proy-b" }))]);
    expect(r.resultados[0].estado).toBe("rechazado");

    const reparto = (a: number, b: number) => [
      { trabajadorId: "12345678-5", trabajadorNombre: "Juan Pérez", porcentaje: a },
      { trabajadorId: "11111111-1", trabajadorNombre: "Pedro Soto", porcentaje: b },
    ];
    r = await push(sup, [guardar("produccion", produccion({ id: "prod-r", cuadrillaId: "cu-1", reparto: reparto(50, 40) }))]);
    expect(r.resultados[0]).toMatchObject({ estado: "rechazado", error: "regla_negocio" });
    r = await push(sup, [guardar("produccion", produccion({ id: "prod-r", cuadrillaId: "cu-1", reparto: [reparto(50, 50)[0], reparto(50, 50)[0]] }))]);
    expect(r.resultados[0]).toMatchObject({ estado: "rechazado", error: "regla_negocio" });
    r = await push(sup, [guardar("produccion", produccion({ id: "prod-r", cuadrillaId: "cu-1", reparto: reparto(60, 40) }))]);
    expect(r.resultados[0].estado).toBe("aceptado");
    const p = await pull(sup, { cursor: "0", modulos: ["calidad"] });
    const cambio = p.cambios.find((c) => c.entidad === "produccion" && c.id === "prod-r") as { datos: Record<string, any> } | undefined;
    expect(cambio?.datos.reparto).toHaveLength(2);
    expect(p.cambios.some((c) => c.entidad === "cuadrillas" && c.id === "cu-1")).toBe(true);
  });
});
