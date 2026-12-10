import { Body, Controller, Delete, Get, HttpCode, Param, ParseIntPipe, Post, Put, Query, UploadedFile, UseInterceptors } from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';

import { AppError } from '../errors';
import * as avance from '../registros/avance';
import type { ArchivoSubido } from './archivos';
import { Contexto, Ctx } from './contexto';
import { decorar } from './controllers';

type Cuerpo = Record<string, unknown>;

/** Avance por plano. Mismas rutas que usa la app; ahora con sesión, base de datos y auditoría. */
@decorar()
@Controller()
export class AvanceController {
  @Get('proyectos/:id/planos')
  planos(@Param('id', ParseIntPipe) id: number, @Contexto() c: Ctx) {
    return avance.listarPlanos(c.actor, id);
  }

  @Post('proyectos/:id/planos')
  crearPlano(@Param('id', ParseIntPipe) id: number, @Body() b: Cuerpo, @Contexto() c: Ctx) {
    return avance.crearPlano(c.actor, id, b ?? {});
  }

  @Post('planos/:id/image')
  @HttpCode(200)
  @UseInterceptors(FileInterceptor('archivo', { limits: { fileSize: 15 * 1024 * 1024 } }))
  imagen(@Param('id', ParseIntPipe) id: number, @UploadedFile() f: ArchivoSubido | undefined, @Contexto() c: Ctx) {
    if (!f) throw new AppError(400, 'invalido', 'Falta el archivo "archivo"');
    return avance.subirImagenPlano(c.actor, id, (f as ArchivoSubido & { originalname?: string }).originalname ?? 'plano', f.buffer);
  }

  @Get('planos/:id/departamentos')
  departamentos(@Param('id', ParseIntPipe) id: number, @Contexto() c: Ctx) {
    return avance.listarDepartamentos(c.actor, id);
  }

  @Get('proyectos/:id/partidas')
  partidas(@Param('id', ParseIntPipe) id: number, @Contexto() c: Ctx) {
    return avance.listarPartidas(c.actor, id);
  }

  @Get('departamentos/:id/avance')
  avanceDepartamento(@Param('id', ParseIntPipe) id: number, @Contexto() c: Ctx) {
    return avance.obtenerAvanceDepartamento(c.actor, id);
  }

  @Put('avance/:departamentoId/:partidaId')
  actualizar(
    @Param('departamentoId', ParseIntPipe) d: number,
    @Param('partidaId', ParseIntPipe) p: number,
    @Body() b: Cuerpo,
    @Contexto() c: Ctx,
  ) {
    return avance.actualizarAvance(c.actor, d, p, String(b?.estado ?? ''), b?.observacion == null ? null : String(b.observacion));
  }

  @Post('departamentos')
  guardarDepartamento(@Body() b: Cuerpo, @Contexto() c: Ctx) {
    return avance.guardarDepartamento(c.actor, b ?? {});
  }

  /** No se borra: queda anulado con motivo (opcional `?motivo=`). */
  @Delete('departamentos/:id')
  eliminarDepartamento(@Param('id', ParseIntPipe) id: number, @Query('motivo') motivo: string | undefined, @Contexto() c: Ctx) {
    return avance.eliminarDepartamento(c.actor, id, motivo);
  }

  @Post('partidas')
  guardarPartida(@Body() b: Cuerpo, @Contexto() c: Ctx) {
    return avance.guardarPartida(c.actor, b ?? {});
  }

  @Delete('partidas/:id')
  eliminarPartida(@Param('id', ParseIntPipe) id: number, @Query('motivo') motivo: string | undefined, @Contexto() c: Ctx) {
    return avance.eliminarPartida(c.actor, id, motivo);
  }

  @Get('proyectos/:id/avance/resumen')
  resumen(@Param('id', ParseIntPipe) id: number, @Contexto() c: Ctx) {
    return avance.resumenAvance(c.actor, id);
  }
}
