import { withActor, withOwner, type Actor } from "../db";
import { hashPassword, token } from "../crypto";
import { invalido } from "../errors";
import { normalizarRut } from "../rut";
import { auditar } from "../audit";
import { exigirUsuario } from "../permisos";

export interface AltaEmpresa {
  rut: string;
  razonSocial: string;
  dominiosCorporativos?: string[];
  esDemo?: boolean;
  admin: { email: string; nombre: string; password: string };
}

/**
 * Alta de empresa (operación de plataforma). Crea el acceso del fiscalizador desde el primer
 * minuto (DOC-01) y devuelve la credencial inicial una sola vez.
 */
export async function crearEmpresa(a: AltaEmpresa) {
  const rut = normalizarRut(a.rut);
  if (!rut) throw invalido("RUT de empresa inválido");
  if (a.admin.password.length < 10) throw invalido("La contraseña del administrador debe tener al menos 10 caracteres");
  const credencialFiscalizador = token(18);
  const credHash = await hashPassword(credencialFiscalizador);
  const pwHash = await hashPassword(a.admin.password);
  return withOwner(async (tx) => {
    const { rows } = await tx.query("select dm.empresa_crear($1, $2, $3, $4, $5) as id", [
      rut,
      a.razonSocial,
      (a.dominiosCorporativos ?? []).map((d) => d.toLowerCase()),
      a.esDemo ?? false,
      credHash,
    ]);
    const empresaId: string = rows[0].id;
    const u = await tx.query(
      "insert into dm.usuarios (empresa_id, email, nombre, rol, password_hash) values ($1, $2, $3, 'admin', $4) returning id",
      [empresaId, a.admin.email.toLowerCase(), a.admin.nombre, pwHash],
    );
    await tx.query("select dm.epp_catalogo_inicial($1)", [empresaId]);
    await tx.query("select dm.auditar('empresa.creada', 'empresa', $1, '{}'::jsonb, null, $1, 'sistema', null)", [empresaId]);
    return { empresaId, adminId: u.rows[0].id as string, credencialFiscalizador };
  });
}

export async function crearUsuario(actor: Actor, d: { email: string; nombre: string; rol: string; password: string }, ip?: string) {
  const a = exigirUsuario(actor, "usuarios.gestionar");
  if (!["admin", "rrhh", "prevencionista", "supervisor"].includes(d.rol)) throw invalido("Rol inválido");
  if (d.password.length < 10) throw invalido("La contraseña debe tener al menos 10 caracteres");
  const hash = await hashPassword(d.password);
  return withActor(a, async (tx) => {
    const { rows } = await tx.query(
      "insert into dm.usuarios (empresa_id, email, nombre, rol, password_hash) values ($1, $2, $3, $4, $5) returning id, email, nombre, rol",
      [a.empresaId, d.email.toLowerCase(), d.nombre, d.rol, hash],
    );
    await auditar(tx, "usuario.creado", { tipo: "usuario", id: rows[0].id }, { rol: d.rol }, ip);
    return rows[0];
  });
}

export async function obtenerEmpresa(tx: import("../db").Tx) {
  const { rows } = await tx.query("select id, rut, razon_social, es_demo from dm.empresas where id = dm.ctx_empresa()");
  return rows[0] as { id: string; rut: string; razon_social: string; es_demo: boolean };
}
