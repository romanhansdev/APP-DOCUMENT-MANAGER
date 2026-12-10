/**
 * Datos de DEMOSTRACIÓN, todos ficticios (empresa marcada es_demo). Nunca usar con trabajadores reales.
 * Para la demo, la clave de los trabajadores ficticios se fija aquí; en producción la define
 * cada trabajador con el enlace que le llega a su correo personal.
 */
import { closePool, withOwner } from "../src/cumplimiento/db";
import { crearEmpresa, crearUsuario } from "../src/cumplimiento/services/empresas";
import { crearTrabajador } from "../src/cumplimiento/services/trabajadores";
import { crearItemCatalogo, crearEntrega, responderEntrega } from "../src/cumplimiento/services/epp";
import { crearCharla, responderCharla } from "../src/cumplimiento/services/charlas";
import { aceptarConsentimiento } from "../src/cumplimiento/services/consentimiento";
import { hashPassword, token } from "../src/cumplimiento/crypto";
import { loginTrabajador, loginUsuario } from "../src/cumplimiento/auth";
import { dvRut } from "../src/cumplimiento/rut";

const rut = (c: string) => `${c}-${dvRut(c)}`;
// Claves aleatorias en cada ejecución: no quedan claves de demostración escritas en el repositorio.
const CLAVE_DEMO = token(9);
const CLAVE_ADMIN = token(12);
const CLAVE_PREV = token(12);

async function main() {
  const empresaRut = rut("76999001");
  const e = await crearEmpresa({
    rut: empresaRut,
    razonSocial: "Constructora Andes SpA (DEMO)",
    dominiosCorporativos: ["andes-demo.cl"],
    esDemo: true,
    admin: { email: "admin@andes-demo.cl", nombre: "Administración Demo", password: CLAVE_ADMIN },
  });
  const admin = (await loginUsuario("admin@andes-demo.cl", CLAVE_ADMIN, null)).actor;
  await crearUsuario(admin, { email: "prevencion@andes-demo.cl", nombre: "Carlos Fuentes (demo)", rol: "prevencionista", password: CLAVE_PREV });
  const prev = (await loginUsuario("prevencion@andes-demo.cl", CLAVE_PREV, null)).actor;

  await crearItemCatalogo(prev, { nombre: "Cabo de vida doble", categoria: "Altura" });

  const nombres = ["Juan Pérez Soto", "María González Rojas", "Pedro Muñoz Díaz", "Luis Rojas Vera", "Ana Torres Lagos"];
  const trabajadores = [];
  for (let i = 0; i < nombres.length; i++) {
    const r = rut(String(20111000 + i * 7));
    const w = await crearTrabajador(admin, { rut: r, nombre: nombres[i], cargo: "Maestro", correoPersonal: `trabajador${i + 1}@demo-personal.cl` });
    const hash = await hashPassword(CLAVE_DEMO);
    await withOwner((tx) => tx.query("update dm.trabajadores set clave_hash = $1, enrolamiento_token_hash = null where id = $2", [hash, w.id]));
    const actor = (await loginTrabajador(empresaRut, r, CLAVE_DEMO, null)).actor;
    if (i !== 2) await aceptarConsentimiento(actor, CLAVE_DEMO, { ip: "demo" }); // Pedro usa papel
    trabajadores.push({ id: w.id as string, rut: r, actor });
  }

  const hoy = new Date().toISOString().slice(0, 10);
  for (const [i, w] of trabajadores.entries()) {
    const ent = await crearEntrega(prev, { trabajadorId: w.id, obra: "Edificio Los Aromos", fecha: hoy, items: [{ descripcion: "Casco", cantidad: 1 }, { descripcion: "Guantes", cantidad: 2, observacion: "Talla L" }] });
    if (ent.modalidad === "electronica" && i % 2 === 0) await responderEntrega(w.actor, ent.id, { clave: CLAVE_DEMO, decision: "firma" }, { ip: "demo" });
  }
  const charla = await crearCharla(prev, { tema: "Trabajo en altura", relator: "Carlos Fuentes", modalidad: "presencial", lugar: "Instalación de faena", obra: "Edificio Los Aromos", fecha: hoy, trabajadorIds: trabajadores.map((t) => t.id) });
  await responderCharla(trabajadores[0].actor, charla.id, { clave: CLAVE_DEMO, decision: "firma" }, { ip: "demo" });

  console.log("\nDemo creada (datos ficticios):");
  console.log(`  Admin:          admin@andes-demo.cl / ${CLAVE_ADMIN}`);
  console.log(`  Prevencionista: prevencion@andes-demo.cl / ${CLAVE_PREV}`);
  console.log(`  Trabajadores:   RUT empresa ${empresaRut}, RUT ${trabajadores.map((t) => t.rut).join(", ")} / clave ${CLAVE_DEMO}`);
  console.log(`  Fiscalizador:   RUT empresa ${empresaRut} / credencial ${e.credencialFiscalizador}`);
}

main()
  .catch((err) => {
    console.error(err);
    process.exitCode = 1;
  })
  .finally(closePool);
