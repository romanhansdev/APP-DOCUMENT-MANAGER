import { mkdir, readFile, writeFile, access } from "node:fs/promises";
import { constants } from "node:fs";
import * as path from "node:path";
import { config } from "./config";
import { sha256 } from "./crypto";
import { AppError } from "./errors";

/**
 * Almacenamiento de archivos. Hoy: disco local (con cifrado del volumen a cargo de la
 * infraestructura). Interfaz pensada para cambiar a Supabase Storage o S3 privado.
 */
export interface Storage {
  put(key: string, data: Buffer): Promise<void>;
  get(key: string): Promise<Buffer>;
}

class LocalStorage implements Storage {
  private ruta(key: string) {
    if (key.includes("..") || path.isAbsolute(key)) throw new Error("clave de almacenamiento inválida");
    return path.join(config.storageDir, key);
  }
  async put(key: string, data: Buffer) {
    const p = this.ruta(key);
    await mkdir(path.dirname(p), { recursive: true });
    // wx: nunca sobrescribir un archivo existente (inalterabilidad).
    await writeFile(p, data, { flag: "wx", mode: 0o440 });
  }
  async get(key: string) {
    const p = this.ruta(key);
    await access(p, constants.R_OK);
    return readFile(p);
  }
}

/**
 * Supabase Storage con un bucket privado. El servidor usa la clave service_role; la app
 * nunca habla directo con el bucket: pide los archivos a la API, que verifica permisos y hash.
 * Sin x-upsert: si la clave ya existe Supabase responde error y no se sobrescribe nada.
 */
export class SupabaseStorage implements Storage {
  constructor(
    private readonly url: string,
    private readonly serviceKey: string,
    private readonly bucket: string,
    private readonly fetchFn: typeof fetch = fetch,
  ) {}

  private objeto(key: string) {
    if (key.includes("..") || key.startsWith("/")) throw new Error("clave de almacenamiento inválida");
    const ruta = key.split("/").map(encodeURIComponent).join("/");
    return `${this.url}/storage/v1/object/${encodeURIComponent(this.bucket)}/${ruta}`;
  }

  private headers(extra: Record<string, string> = {}) {
    return { Authorization: `Bearer ${this.serviceKey}`, apikey: this.serviceKey, ...extra };
  }

  async put(key: string, data: Buffer) {
    const r = await this.fetchFn(this.objeto(key), {
      method: "POST",
      headers: this.headers({ "Content-Type": "application/octet-stream", "x-upsert": "false", "cache-control": "no-store" }),
      body: new Uint8Array(data),
    });
    if (r.ok) return;
    const cuerpo = await r.text().catch(() => "");
    if (r.status === 409 || /duplicate|already exists/i.test(cuerpo)) {
      throw new AppError(409, "archivo_existente", "Ya existe un archivo con esa clave; no se sobrescribe");
    }
    throw new Error(`Supabase Storage respondió ${r.status} al subir: ${cuerpo.slice(0, 300)}`);
  }

  async get(key: string) {
    const r = await this.fetchFn(this.objeto(key), { headers: this.headers() });
    if (r.status === 404 || r.status === 400) throw new AppError(404, "no_encontrado", "Archivo no encontrado en el almacenamiento");
    if (!r.ok) throw new Error(`Supabase Storage respondió ${r.status} al leer`);
    return Buffer.from(await r.arrayBuffer());
  }
}

function crearStorage(): Storage {
  if (config.storageDriver === "supabase") {
    return new SupabaseStorage(config.supabaseUrl, config.supabaseServiceKey, config.supabaseBucket);
  }
  return new LocalStorage();
}

let storage: Storage | undefined;
export const getStorage = () => (storage ??= crearStorage());
export const setStorage = (s: Storage) => {
  storage = s;
};

/** DOC-08: toda lectura verifica el hash guardado en la base de datos. */
export async function leerVerificado(key: string, sha: string): Promise<Buffer> {
  const data = await getStorage().get(key);
  if (sha256(data) !== sha) {
    throw new AppError(409, "integridad", "El archivo no coincide con su huella SHA-256 registrada");
  }
  return data;
}
