import { beforeAll, describe, expect, it } from "vitest";
import { loginFiscalizador, loginUsuario } from "@/server/auth";
import type { Actor } from "@/server/db";
import { withActor } from "@/server/db";
import { crearUsuario } from "@/server/services/empresas";
import { asignarModulo, historial, leerArchivo, listar, misModulos, pull, push, subirArchivo } from "@/server/registros/registros";
import { empresaDemo, rutFicticio } from "./helpers";

type Usuario = Extract<Actor, { tipo: "usuario" }>;

async function usuario(admin: Actor, rol: string, nombre: string) {
  const email = `${nombre}-${Date.now()}-${Math.random().toString(36).slice(2)}@prueba.cl`;
  await crearUsuario(admin, { email, nombre, rol, password: "clave-usuario-123" });
  return (await loginUsuario(email, "clave-usuario-123", "127.0.0.1")).actor as Usuario;
}

const obra = (id: string) => ({ id, nombre: `Obra ${id}`, ubicacion: "Santiago", mandante: "Mandante", prevencionistaId: "p1", supervisorIds: [] });
const riesgo = (id: string, obraId: string, extra: Record<string, unknown> = {}) => ({
  id, obraId, area: "Excavación", ubicacion: "Eje 4", descripcion: "Borde sin baranda", nivel: "alto", estado: "pendiente",
  responsable: "Jefe de terreno", fecha: "2026-12-07T09:30:00.000", fotoPaths: [], ...extra,
});
const conPuntos = (r: string) => {
  const [n, dv] = r.split("-");
  return `${n.replace(/\B(?=(\d{3})+(?!\d))/g, ".")}-${dv}`;
};
const guardar = (modulo: string, entidad: string, datos: Record<string, any>, version = 0) =>
  ({ operacion: "guardar", modulo, entidad, id: String(datos.id), version, datos });

describe("registros sincronizados de los módulos", () => {
  let emp: Awaited<ReturnType<typeof empresaDemo>>;
  let admin: Usuario;
  let supervisor: Usuario;
  let sinModulos: Usuario;

  beforeAll(async () => {
    emp = await empresaDemo("Constructora Registros");
    admin = emp.admin;
    supervisor = await usuario(admin, "supervisor", "supervisor");
    sinModulos = await usuario(admin, "supervisor", "sinmodulos");
    await asignarModulo(admin, supervisor.id, "prevencion", { rol: "supervisor", alcance: ["obra-a"] });
  });

  it("el admin crea obras y riesgos, y los trae por pull", async () => {
    const r = await push(admin, [
      guardar("prevencion", "obras", obra("obra-a")),
      guardar("prevencion", "obras", obra("obra-b")),
      guardar("prevencion", "riesgos", riesgo("r-1", "obra-a")),
      guardar("prevencion", "riesgos", riesgo("r-2", "obra-b")),
    ]);
    expect(r.resultados.map((x) => x.estado)).toEqual(["aceptado", "aceptado", "aceptado", "aceptado"]);
    const p = await pull(admin, { cursor: "0" });
    expect(p.cambios.map((c) => c.id)).toEqual(expect.arrayContaining(["obra-a", "obra-b", "r-1", "r-2"]));
    const p2 = await pull(admin, { cursor: p.cursor });
    expect(p2.cambios).toHaveLength(0);
  });

  it("bloqueo optimista: una edición sobre una versión vieja vuelve como conflicto con la copia del servidor", async () => {
    const v2 = await push(admin, [guardar("prevencion", "riesgos", riesgo("r-1", "obra-a", { estado: "enRevision" }), 1)]);
    expect(v2.resultados[0]).toMatchObject({ estado: "aceptado", version: 2 });
    const viejo = await push(admin, [guardar("prevencion", "riesgos", riesgo("r-1", "obra-a", { estado: "controlado" }), 1)]);
    expect(viejo.resultados[0].estado).toBe("conflicto");
    expect((viejo.resultados[0] as any).servidor.datos.estado).toBe("enRevision");
  });

  it("un registro no se borra: se anula con motivo, queda visible y ya no admite cambios", async () => {
    const corto = await push(admin, [{ operacion: "anular", modulo: "prevencion", entidad: "riesgos", id: "r-1", version: 2, motivo: "x" }]);
    expect(corto.resultados[0].estado).toBe("rechazado");
    const ok = await push(admin, [{ operacion: "anular", modulo: "prevencion", entidad: "riesgos", id: "r-1", version: 2, motivo: "Registrado en la obra equivocada" }]);
    expect(ok.resultados[0]).toMatchObject({ estado: "aceptado", version: 3 });
    const editar = await push(admin, [guardar("prevencion", "riesgos", riesgo("r-1", "obra-a"), 3)]);
    expect(editar.resultados[0].estado).toBe("conflicto");
    const visibles = await listar(admin, "prevencion", "riesgos", { incluirAnulados: true });
    expect(visibles.find((x) => x.id === "r-1")?.anulacion?.motivo).toBe("Registrado en la obra equivocada");
    expect((await listar(admin, "prevencion", "riesgos")).find((x) => x.id === "r-1")).toBeUndefined();
    await expect(withActor(admin, (tx) => tx.query("delete from dm.registros where id = 'r-1'"))).rejects.toThrow();
    const h = await historial(admin, "prevencion", "riesgos", "r-1");
    expect(h.map((x) => x.operacion)).toEqual(["crear", "actualizar", "anular"]);
  });

  it("el supervisor solo ve y escribe en su obra, y no puede anular", async () => {
    const p = await pull(supervisor, { cursor: "0" });
    const ids = p.cambios.map((c) => c.id);
    expect(ids).toContain("obra-a");
    expect(ids).not.toContain("r-2");
    expect(ids).not.toContain("obra-b");
    const r = await push(supervisor, [
      guardar("prevencion", "riesgos", riesgo("r-sup", "obra-a")),
      guardar("prevencion", "riesgos", riesgo("r-sup-b", "obra-b")),
      guardar("prevencion", "obras", obra("obra-c")),
    ]);
    expect(r.resultados.map((x) => x.estado)).toEqual(["aceptado", "rechazado", "rechazado"]);
    const anular = await push(supervisor, [{ operacion: "anular", modulo: "prevencion", entidad: "riesgos", id: "r-sup", version: 1, motivo: "Prueba de permisos" }]);
    expect(anular.resultados[0]).toMatchObject({ estado: "rechazado", error: "prohibido" });
    const calidad = await push(supervisor, [guardar("calidad", "partidas", { id: "p1", codigo: "01", nombre: "Moldaje", activa: true })]);
    expect(calidad.resultados[0]).toMatchObject({ estado: "rechazado", error: "prohibido" });
  });

  it("un usuario sin módulos asignados no ve ni escribe nada", async () => {
    expect((await pull(sinModulos, {})).cambios).toHaveLength(0);
    expect((await misModulos(sinModulos)).modulos).toHaveLength(0);
    const r = await push(sinModulos, [guardar("prevencion", "riesgos", riesgo("r-x", "obra-a"))]);
    expect(r.resultados[0]).toMatchObject({ estado: "rechazado", error: "prohibido" });
  });

  it("valida los datos con el esquema de cada entidad", async () => {
    const rutOk = rutFicticio();
    const [num, dv] = rutOk.split("-");
    const rutMalo = `${num}-${dv === "0" ? "1" : "0"}`;
    const r = await push(admin, [
      guardar("prevencion", "riesgos", riesgo("r-malo", "obra-a", { nivel: "altisimo" })),
      guardar("rrhh", "trabajadores", { id: conPuntos(rutOk), rut: conPuntos(rutOk), nombres: "Ana", apellidos: "Pérez", cargo: "Maestra", hito: "obra-a", estado: "Vigente" }),
      guardar("rrhh", "trabajadores", { id: rutOk, rut: conPuntos(rutOk), nombres: "Ana", apellidos: "Pérez", cargo: "Maestra", hito: "obra-a", estado: "Vigente" }),
      guardar("rrhh", "trabajadores", { id: rutMalo, rut: rutMalo, nombres: "Ana", apellidos: "Pérez", cargo: "Maestra", hito: "obra-a", estado: "Vigente" }),
      { operacion: "guardar", modulo: "prevencion", entidad: "no_existe", id: "1", version: 0, datos: {} },
    ]);
    expect(r.resultados.map((x) => x.estado)).toEqual(["rechazado", "rechazado", "aceptado", "rechazado", "rechazado"]);
  });

  it("la asistencia sigue apagada: la API y la base rechazan sus registros", async () => {
    const r = await push(admin, [guardar("rrhh", "asistencia_diaria", { id: "a-1" })]);
    expect(r.resultados[0]).toMatchObject({ estado: "rechazado", error: "asistencia_deshabilitada" });
    await expect(
      withActor(admin, (tx) =>
        tx.query("insert into dm.registros (empresa_id, modulo, entidad, id, datos, creado_por, actualizado_por) values (dm.ctx_empresa(), 'rrhh', 'asistencia_diaria', 'a-2', '{}', $1, $1)", [admin.id]),
      ),
    ).rejects.toThrow(/asistencia_deshabilitada/);
    const mods = await misModulos(admin);
    const ent = mods.modulos.find((m) => m.modulo === "rrhh")!.entidades.find((e) => e.entidad === "asistencia_diaria")!;
    expect(ent.escribir).toBe(false);
  });

  it("los préstamos de trabajadores no se editan: se anulan y se registran de nuevo", async () => {
    const prestamo = { id: "pr-1", rut: rutFicticio(), nombreTrabajador: "Ana", obraOrigen: "obra-a", obraDestino: "obra-b", fecha: "2026-12-07", estadoDestino: "presente", autorizadoPor: "Jefe RR.HH." };
    expect((await push(admin, [guardar("rrhh", "prestamos", prestamo)])).resultados[0].estado).toBe("aceptado");
    const editar = await push(admin, [guardar("rrhh", "prestamos", { ...prestamo, estadoDestino: "medioDia" }, 1)]);
    expect(editar.resultados[0]).toMatchObject({ estado: "rechazado", error: "solo_agregar" });
  });

  it("el avance usa ids numéricos y estados del plano", async () => {
    const r = await push(admin, [
      guardar("avance", "departamentos", { id: 7, numero: "101", piso: 1, proyectoId: 1, poligono: [{ x: 0.1, y: 0.2 }] }),
      guardar("avance", "avances", { id: "7:3", departamentoId: 7, partidaId: 3, estado: "en_proceso", updatedAt: "2026-12-07T10:00:00Z" }),
    ]);
    expect(r.resultados.map((x) => x.estado)).toEqual(["aceptado", "aceptado"]);
  });

  it("el fiscalizador lee pero no escribe", async () => {
    const f = (await loginFiscalizador(emp.rut, emp.credencialFiscalizador, "127.0.0.1")).actor;
    expect((await pull(f, {})).cambios.length).toBeGreaterThan(0);
    await expect(push(f, [guardar("prevencion", "riesgos", riesgo("r-f", "obra-a"))])).rejects.toMatchObject({ status: 403 });
  });

  it("otra empresa no ve nada de esta", async () => {
    const otra = await empresaDemo("Otra Constructora");
    const p = await pull(otra.admin, {});
    expect(p.cambios.find((c) => c.id === "obra-a")).toBeUndefined();
    const r = await push(otra.admin, [guardar("prevencion", "obras", obra("obra-a"))]);
    expect(r.resultados[0].estado).toBe("aceptado");
  });

  it("los archivos se guardan con su huella y solo se aceptan fotos o PDF", async () => {
    const png = Buffer.concat([Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]), Buffer.from("contenido")]);
    const a = await subirArchivo(admin, "prevencion", "foto.png", png);
    expect(a.tipoMime).toBe("image/png");
    const l = await leerArchivo(supervisor, a.id);
    expect(l.data.equals(png)).toBe(true);
    await expect(subirArchivo(admin, "prevencion", "x.html", Buffer.from("<html>"))).rejects.toMatchObject({ status: 400 });
    await expect(leerArchivo(sinModulos, a.id)).rejects.toMatchObject({ status: 403 });
  });
});

describe("avance por plano sobre la base", () => {
  it("crea plano, departamento, partida y avance; eliminar deja el registro anulado", async () => {
    const av = await import("@/server/registros/avance");
    const { admin } = await empresaDemo("Constructora Avance");
    const plano = await av.crearPlano(admin, 1, { piso: 1, nombre: "Torre 2" });
    expect(plano.id).toBe(1);
    const dep = await av.guardarDepartamento(admin, { numero: "101", piso: 1, proyectoId: 1, poligono: [{ x: 0.1, y: 0.1 }] });
    const part = await av.guardarPartida(admin, { nombre: "Yeso", fechaInicio: "2026-07-01", fechaTermino: "2026-07-10", proyectoId: 1 });
    expect((await av.listarDepartamentos(admin, plano.id)).map((d) => d.numero)).toEqual(["101"]);
    await av.actualizarAvance(admin, dep.id, part.id, "en_proceso");
    await av.actualizarAvance(admin, dep.id, part.id, "realizado", "Revisado");
    const estado = await av.obtenerAvanceDepartamento(admin, dep.id);
    expect(estado[0]).toMatchObject({ estado: "realizado", observacion: "Revisado" });
    expect((await av.resumenAvance(admin, 1))[0].porcentaje).toBe(100);
    await expect(av.actualizarAvance(admin, dep.id, part.id, "listo")).rejects.toMatchObject({ status: 400 });
    await av.eliminarDepartamento(admin, dep.id);
    expect(await av.listarDepartamentos(admin, plano.id)).toHaveLength(0);
    const anulados = await listar(admin, "avance", "departamentos", { incluirAnulados: true });
    expect(anulados[0].anulacion?.motivo).toBe("Eliminado desde el plano de avance");
  });
});
