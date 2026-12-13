import { beforeAll, describe, expect, it } from "vitest";
import type { Actor } from "@/server/db";
import { crearUsuario } from "@/server/services/empresas";
import { loginUsuario } from "@/server/auth";
import { push } from "@/server/registros/registros";
import { digitoControlMrz, leerMrz, verificarCedula } from "@/server/registros/cedula";
import { dvRut } from "@/server/rut";
import { empresaDemo, rutFicticio } from "./helpers";

type Usuario = Extract<Actor, { tipo: "usuario" }>;

function reverso(o: { run?: string; nac?: string; sexo?: string; venc?: string; pais?: string; nombres?: string } = {}) {
  const numero = "123456789";
  const nac = o.nac ?? "850312", venc = o.venc ?? "310514";
  const l1 = `INCHL${numero}${digitoControlMrz(numero)}`.padEnd(30, "<");
  const base = `${nac}${digitoControlMrz(nac)}${o.sexo ?? "M"}${venc}${digitoControlMrz(venc)}${o.pais ?? "CHL"}${(o.run ?? "12345678<5").padEnd(11, "<")}`;
  return `REPUBLICA DE CHILE\n${l1}\n${base}${digitoControlMrz(base)}\n${(o.nombres ?? "PEREZ<SOTO<<JUAN<ANDRES").padEnd(30, "<")}\n`;
}

describe("Escáner de cédula", () => {
  let admin: Usuario;
  let sinModulos: Usuario;

  beforeAll(async () => {
    const emp = await empresaDemo("Constructora Cédula");
    admin = emp.admin;
    const email = `sinmod-${Date.now()}@prueba.cl`;
    await crearUsuario(admin, { email, nombre: "Sin módulos", rol: "supervisor", password: "clave-usuario-123" });
    sinModulos = (await loginUsuario(email, "clave-usuario-123", "127.0.0.1")).actor as Usuario;
  });

  it("lee el reverso y verifica los controles", () => {
    const d = leerMrz(reverso())!;
    expect(d).toMatchObject({
      run: "12345678-5", nombres: "Juan Andres", apellidos: "Perez Soto", nacionalidad: "Chilena", sexo: "Masculino",
      fechaNacimiento: "1985-03-12", vencimiento: "2031-05-14", numeroDocumento: "123456789", mrzVerificada: true, vigente: true,
    });
    const ruidoso = reverso().replace("850312", "85O312").replace("PEREZ<SOTO<<", "PEREZ<SOTO«");
    expect(leerMrz(ruidoso)).toMatchObject({ fechaNacimiento: "1985-03-12", apellidos: "Perez Soto" });
    expect(leerMrz("sin zona de lectura")).toBeNull();
  });

  it("no inventa datos con controles malos ni RUN inválido", () => {
    const malo = reverso().replace(`850312${digitoControlMrz("850312")}`, `850312${(Number(digitoControlMrz("850312")) + 1) % 10}`);
    const d = leerMrz(malo)!;
    expect(d.fechaNacimiento).toBeNull();
    expect(d.mrzVerificada).toBe(false);
    const sinRun = leerMrz(reverso({ run: "12345678<4", pais: "VEN", sexo: "F", venc: "200101" }))!;
    expect(sinRun).toMatchObject({ run: "", nacionalidad: "Venezolana", sexo: "Femenino", vigente: false });
  });

  it("verificar avisa si el trabajador ya está en RR.HH. y respeta permisos", async () => {
    const rut = rutFicticio();
    const [cuerpo, dv] = rut.split("-");
    expect(dvRut(cuerpo)).toBe(dv);
    const texto = reverso({ run: `${cuerpo}<${dv}` });
    let r = await verificarCedula(admin, { texto });
    expect(r.datos.run).toBe(rut);
    expect(r.existente).toBeNull();

    const ficha = {
      id: rut, rut, nombres: "Juan Andrés", apellidos: "Pérez Soto", hito: "obra-a", estado: "Vigente",
      nacionalidad: "Chilena", fecha_nacimiento: "1985-03-12", sexo: "Masculino", cedula_numero: "123456789",
      cedula_vencimiento: "2031-05-14", origen_datos: "cedula",
    };
    const g = await push(admin, [{ operacion: "guardar", modulo: "rrhh", entidad: "trabajadores", id: rut, version: 0, datos: ficha }]);
    expect(g.resultados[0].estado).toBe("aceptado");
    r = await verificarCedula(admin, { texto });
    expect(r.existente).toMatchObject({ id: rut });

    await expect(verificarCedula(admin, { texto: "nada" })).rejects.toMatchObject({ status: 422 });
    await expect(verificarCedula(admin, { texto: "" })).rejects.toMatchObject({ status: 400 });
    await expect(verificarCedula(sinModulos, { texto })).rejects.toMatchObject({ status: 403 });
  });

  it("la ficha rechaza menores de 15 y sexo fuera de lista", async () => {
    const rut = rutFicticio();
    const base = { id: rut, rut, nombres: "Ana", apellidos: "Soto", hito: "obra-a", estado: "Vigente" };
    const nino = new Date(); nino.setFullYear(nino.getFullYear() - 10);
    const r = await push(admin, [
      { operacion: "guardar", modulo: "rrhh", entidad: "trabajadores", id: rut, version: 0, datos: { ...base, fecha_nacimiento: nino.toISOString().slice(0, 10) } },
      { operacion: "guardar", modulo: "rrhh", entidad: "trabajadores", id: rut, version: 0, datos: { ...base, sexo: "X" } },
    ]);
    expect(r.resultados[0]).toMatchObject({ estado: "rechazado", error: "regla_negocio" });
    expect(r.resultados[1].estado).toBe("rechazado");
  });
});
