export class AppError extends Error {
  constructor(
    public status: number,
    public code: string,
    message: string,
  ) {
    super(message);
  }
}
export const noAutorizado = (m = "No autenticado") => new AppError(401, "no_autenticado", m);
export const prohibido = (m = "No tienes permiso para esta acción") => new AppError(403, "prohibido", m);
export const noEncontrado = (m = "No encontrado") => new AppError(404, "no_encontrado", m);
export const invalido = (m: string) => new AppError(400, "invalido", m);
export const conflicto = (m: string) => new AppError(409, "conflicto", m);

// Traduce errores de Postgres lanzados por triggers/RLS a errores de la API.
export function desdePg(e: unknown): unknown {
  const err = e as { code?: string; message?: string };
  if (err?.code === "42501") return new AppError(403, "prohibido", err.message ?? "Prohibido");
  if (err?.code === "23514") return new AppError(400, "invalido", err.message ?? "Dato inválido");
  if (err?.code === "23505") return new AppError(409, "conflicto", "Registro duplicado");
  return e;
}
