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

let storage: Storage = new LocalStorage();
export const getStorage = () => storage;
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
