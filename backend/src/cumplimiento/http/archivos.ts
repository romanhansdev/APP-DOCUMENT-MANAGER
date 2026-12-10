import { AppError } from '../errors';

export interface ArchivoSubido {
  buffer: Buffer;
  size: number;
  mimetype?: string;
}

export const LIMITE_PDF = 20 * 1024 * 1024;

export function exigirPdf(f: ArchivoSubido | undefined): Buffer {
  if (!f) throw new AppError(400, 'invalido', 'Falta el archivo "archivo"');
  if (f.size > LIMITE_PDF) throw new AppError(413, 'muy_grande', 'El archivo supera 20 MB');
  return f.buffer;
}

export interface RespuestaArchivo {
  set(cabeceras: Record<string, string>): void;
  send(cuerpo: Buffer): void;
}

export function enviarPdf(res: RespuestaArchivo, buf: Buffer, nombre: string, extra: Record<string, string> = {}) {
  res.set({
    'Content-Type': 'application/pdf',
    'Content-Disposition': `inline; filename="${nombre.replace(/[^\w.-]/g, '_')}"`,
    'Cache-Control': 'no-store',
    ...extra,
  });
  res.send(buf);
}
