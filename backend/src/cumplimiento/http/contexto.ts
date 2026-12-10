import {
  CallHandler,
  createParamDecorator,
  ExecutionContext,
  Injectable,
  NestInterceptor,
} from '@nestjs/common';
import { from, Observable, switchMap } from 'rxjs';

import { actorDesdeToken } from '../auth';
import type { Actor } from '../db';
import { AppError } from '../errors';

/** Contexto de cada solicitud: actor autenticado (por token Bearer) y datos de red para la evidencia. */
export interface Ctx {
  actor: Actor;
  ip: string | null;
  userAgent: string | null;
  token: string | null;
}

interface SolicitudHttp {
  headers: Record<string, string | string[] | undefined>;
  socket?: { remoteAddress?: string };
  dmCtx?: Ctx;
}

function cabecera(req: SolicitudHttp, nombre: string): string | null {
  const v = req.headers[nombre];
  return (Array.isArray(v) ? v[0] : v) ?? null;
}

export function tokenDe(req: SolicitudHttp): string | null {
  const auth = cabecera(req, 'authorization');
  if (!auth?.startsWith('Bearer ')) return null;
  return auth.slice(7).trim() || null;
}

@Injectable()
export class ContextoInterceptor implements NestInterceptor {
  intercept(context: ExecutionContext, next: CallHandler): Observable<unknown> {
    const req = context.switchToHttp().getRequest<SolicitudHttp>();
    const token = tokenDe(req);
    const ip =
      cabecera(req, 'x-forwarded-for')?.split(',')[0]?.trim() ??
      cabecera(req, 'x-real-ip') ??
      req.socket?.remoteAddress ??
      null;
    return from(actorDesdeToken(token)).pipe(
      switchMap((actor) => {
        req.dmCtx = { actor, ip, userAgent: cabecera(req, 'user-agent'), token };
        return next.handle();
      }),
    );
  }
}

export const Contexto = createParamDecorator((_d: unknown, context: ExecutionContext): Ctx => {
  const req = context.switchToHttp().getRequest<SolicitudHttp>();
  if (!req.dmCtx) throw new AppError(500, 'interno', 'Contexto no inicializado');
  return req.dmCtx;
});

/** Límite simple de intentos de inicio de sesión por IP (en memoria; usar Redis si hay varias instancias). */
const intentos = new Map<string, { n: number; desde: number }>();
export function limitarIntentos(clave: string, max = 10, ventanaMs = 15 * 60_000) {
  const ahora = Date.now();
  const r = intentos.get(clave);
  if (!r || ahora - r.desde > ventanaMs) {
    intentos.set(clave, { n: 1, desde: ahora });
    return;
  }
  r.n++;
  if (r.n > max) throw new AppError(429, 'demasiados_intentos', 'Demasiados intentos. Espera unos minutos.');
}
