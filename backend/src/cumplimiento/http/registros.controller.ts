import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  Param,
  ParseUUIDPipe,
  Post,
  Put,
  Query,
  Res,
  UploadedFile,
  UseInterceptors,
} from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';

import { AppError } from '../errors';
import {
  asignarModulo,
  historial,
  leerArchivo,
  listar,
  listarAccesos,
  misModulos,
  obtener,
  pull,
  push,
  quitarModulo,
  subirArchivo,
} from '../registros/registros';
import { verificarCedula } from '../registros/cedula';
import type { ArchivoSubido, RespuestaArchivo } from './archivos';
import { Contexto, Ctx } from './contexto';
import { decorar } from './controllers';

type Cuerpo = Record<string, unknown> | undefined;

/**
 * Sincronización de la app (offline-first): la app guarda local, envía sus cambios
 * con `push` y trae los del resto con `pull` desde su último cursor.
 */
@decorar()
@Controller('cumplimiento')
export class SyncController {
  @Get('sync/modulos')
  modulos(@Contexto() c: Ctx) {
    return misModulos(c.actor);
  }

  @Get('sync/pull')
  pull(@Contexto() c: Ctx, @Query('cursor') cursor?: string, @Query('limite') limite?: string, @Query('modulos') modulos?: string) {
    return pull(c.actor, { cursor, limite: limite ? Number(limite) : undefined, modulos: modulos ? modulos.split(',') : undefined });
  }

  @Post('sync/push')
  @HttpCode(200)
  push(@Body() b: Cuerpo, @Contexto() c: Ctx) {
    const cambios = b?.cambios;
    if (!Array.isArray(cambios) || cambios.length === 0) throw new AppError(400, 'invalido', 'Envía "cambios" como una lista no vacía');
    return push(c.actor, cambios, c.ip);
  }

  /** Escáner de cédula (RR.HH.): confirma lo leído del reverso y avisa si el trabajador ya existe. */
  @Post('rrhh/cedula')
  @HttpCode(200)
  cedula(@Body() b: Cuerpo, @Contexto() c: Ctx) {
    return verificarCedula(c.actor, { texto: b?.texto });
  }

  @Get('registros/:modulo/:entidad')
  listar(@Param('modulo') m: string, @Param('entidad') e: string, @Query('anulados') anulados: string | undefined, @Contexto() c: Ctx) {
    return listar(c.actor, m, e, { incluirAnulados: anulados === '1' || anulados === 'true' });
  }

  @Get('registros/:modulo/:entidad/:id')
  obtener(@Param('modulo') m: string, @Param('entidad') e: string, @Param('id') id: string, @Contexto() c: Ctx) {
    return obtener(c.actor, m, e, id);
  }

  @Get('registros/:modulo/:entidad/:id/historial')
  historial(@Param('modulo') m: string, @Param('entidad') e: string, @Param('id') id: string, @Contexto() c: Ctx) {
    return historial(c.actor, m, e, id);
  }

  /** Atajo REST sobre push para guardar un registro. */
  @Put('registros/:modulo/:entidad/:id')
  async guardar(@Param('modulo') m: string, @Param('entidad') e: string, @Param('id') id: string, @Body() b: Cuerpo, @Contexto() c: Ctx) {
    const r = await push(c.actor, [{ operacion: 'guardar', modulo: m, entidad: e, id, version: Number(b?.version ?? 0), datos: b?.datos }], c.ip);
    return unico(r.resultados[0]);
  }

  /** Los registros no se borran: se anulan con motivo. */
  @Post('registros/:modulo/:entidad/:id/anular')
  @HttpCode(200)
  async anular(@Param('modulo') m: string, @Param('entidad') e: string, @Param('id') id: string, @Body() b: Cuerpo, @Contexto() c: Ctx) {
    const r = await push(c.actor, [{ operacion: 'anular', modulo: m, entidad: e, id, version: Number(b?.version ?? 0), motivo: b?.motivo }], c.ip);
    return unico(r.resultados[0]);
  }

  @Get('accesos')
  accesos(@Contexto() c: Ctx) {
    return listarAccesos(c.actor);
  }

  @Put('accesos/:usuarioId/:modulo')
  asignar(@Param('usuarioId', ParseUUIDPipe) u: string, @Param('modulo') m: string, @Body() b: Cuerpo, @Contexto() c: Ctx) {
    return asignarModulo(c.actor, u, m, { rol: String(b?.rol ?? ''), alcance: Array.isArray(b?.alcance) ? b.alcance.map(String) : [] }, c.ip);
  }

  @Delete('accesos/:usuarioId/:modulo')
  quitar(@Param('usuarioId', ParseUUIDPipe) u: string, @Param('modulo') m: string, @Contexto() c: Ctx) {
    return quitarModulo(c.actor, u, m, c.ip);
  }

  @Post('archivos')
  @UseInterceptors(FileInterceptor('archivo', { limits: { fileSize: 15 * 1024 * 1024 } }))
  subir(@UploadedFile() f: ArchivoSubido | undefined, @Body() b: Cuerpo, @Contexto() c: Ctx) {
    if (!f) throw new AppError(400, 'invalido', 'Falta el archivo "archivo"');
    const nombre = (f as ArchivoSubido & { originalname?: string }).originalname ?? 'archivo';
    return subirArchivo(c.actor, String(b?.modulo ?? ''), nombre, f.buffer, c.ip);
  }

  @Get('archivos/:id')
  async bajar(@Param('id', ParseUUIDPipe) id: string, @Contexto() c: Ctx, @Res() res: RespuestaArchivo) {
    const a = await leerArchivo(c.actor, id);
    res.set({
      'Content-Type': a.tipoMime,
      'Content-Disposition': `inline; filename="${a.nombre.replace(/[^\w.-]/g, '_')}"`,
      'Cache-Control': 'private, no-store',
      'X-Content-Type-Options': 'nosniff',
      'X-Sha256': a.sha256,
    });
    res.send(a.data);
  }
}

function unico(r: Awaited<ReturnType<typeof push>>['resultados'][number]) {
  if (r.estado === 'aceptado') return r;
  if (r.estado === 'conflicto') throw Object.assign(new AppError(409, 'conflicto', 'El registro cambió en el servidor'), { servidor: r.servidor });
  const status = r.error === 'prohibido' ? 403 : r.error === 'no_autenticado' ? 401 : r.error === 'no_encontrado' || r.error === 'entidad_desconocida' ? 404 : r.error === 'asistencia_deshabilitada' ? 503 : r.error === 'solo_agregar' ? 409 : 400;
  throw new AppError(status, r.error, r.mensaje);
}
