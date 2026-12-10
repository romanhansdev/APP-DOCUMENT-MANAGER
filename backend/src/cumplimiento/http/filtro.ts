import { ArgumentsHost, Catch, ExceptionFilter, Logger } from '@nestjs/common';
import { ZodError } from 'zod';

import { AppError } from '../errors';

interface RespuestaHttp {
  status(code: number): RespuestaHttp;
  json(body: unknown): void;
}

/** Traduce los errores del dominio de cumplimiento a respuestas JSON con el mismo formato en toda la API. */
@Catch(AppError, ZodError)
export class CumplimientoErrorFilter implements ExceptionFilter {
  private readonly logger = new Logger('Cumplimiento');

  catch(e: AppError | ZodError, host: ArgumentsHost) {
    const res = host.switchToHttp().getResponse<RespuestaHttp>();
    if (e instanceof ZodError) {
      res.status(400).json({ error: 'invalido', mensaje: 'Datos inválidos', detalle: e.issues });
      return;
    }
    if (e.status === 500) this.logger.error(e.message);
    const servidor = (e as AppError & { servidor?: unknown }).servidor;
    res.status(e.status).json({ error: e.code, mensaje: e.message, ...(servidor ? { servidor } : {}) });
  }
}
