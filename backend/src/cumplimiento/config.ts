// Configuración del servidor. Los secretos solo vienen de variables de entorno (SEG-04).
export type AsistenciaModo = "apagado" | "demo" | "autorizado";

function req(name: string, fallback?: string): string {
  const v = process.env[name] ?? fallback;
  if (v === undefined || v === "") throw new Error(`Falta la variable de entorno ${name}`);
  return v;
}

export const config = {
  get databaseUrl() {
    return req("DATABASE_URL");
  },
  get appSecret() {
    const s = req("APP_SECRET");
    if (s.length < 32) throw new Error("APP_SECRET debe tener al menos 32 caracteres");
    return s;
  },
  get appUrl() {
    return req("APP_URL", "http://localhost:3000");
  },
  get storageDir() {
    return req("STORAGE_DIR", "./storage");
  },
  /** "local" (disco, por defecto) o "supabase" (Supabase Storage, bucket privado). */
  get storageDriver(): "local" | "supabase" {
    return process.env.STORAGE_DRIVER === "supabase" ? "supabase" : "local";
  },
  get supabaseUrl() {
    return req("SUPABASE_URL").replace(/\/+$/, "");
  },
  /** Clave service_role: solo en el servidor, nunca en la app. */
  get supabaseServiceKey() {
    return req("SUPABASE_SERVICE_ROLE_KEY");
  },
  get supabaseBucket() {
    return req("SUPABASE_BUCKET", "document-manager");
  },
  get asistenciaModo(): AsistenciaModo {
    const m = process.env.ASISTENCIA_MODO ?? "apagado";
    return m === "demo" || m === "autorizado" ? m : "apagado";
  },
  get mailTransport(): "console" | "resend" | "memory" {
    const t = process.env.MAIL_TRANSPORT ?? "console";
    return t === "resend" || t === "memory" ? t : "console";
  },
  get mailFrom() {
    return req("MAIL_FROM", "Document Manager <no-responder@example.com>");
  },
  get resendApiKey() {
    return req("RESEND_API_KEY");
  },
  sessionTtlHours: { usuario: 12, trabajador: 2, fiscalizador: 8 } as const,
};
