import { Body, Controller, Delete, Get, Param, Post, Put } from '@nestjs/common';

import { AvanceService, EstadoAvance } from './avance.service';

@Controller()
export class AvanceController {
  constructor(private readonly avanceService: AvanceService) {}

  @Get('proyectos/:id/planos')
  listarPlanos(@Param('id') id: string) {
    return this.avanceService.listarPlanos(Number(id));
  }

  @Get('planos/:id/departamentos')
  listarDepartamentos(@Param('id') id: string) {
    return this.avanceService.listarDepartamentos(Number(id));
  }

  @Get('proyectos/:id/partidas')
  listarPartidas(@Param('id') id: string) {
    return this.avanceService.listarPartidas(Number(id));
  }

  @Get('departamentos/:id/avance')
  obtenerAvanceDepartamento(@Param('id') id: string) {
    return this.avanceService.obtenerAvanceDepartamento(Number(id));
  }

  @Put('avance/:departamentoId/:partidaId')
  actualizarAvance(
    @Param('departamentoId') departamentoId: string,
    @Param('partidaId') partidaId: string,
    @Body('estado') estado: EstadoAvance,
    @Body('observacion') observacion?: string,
  ) {
    return this.avanceService.actualizarAvance(
      Number(departamentoId),
      Number(partidaId),
      estado,
      observacion,
    );
  }

  @Post('departamentos')
  guardarDepartamento(@Body() body: Record<string, unknown>) {
    return this.avanceService.guardarDepartamento(body);
  }

  @Delete('departamentos/:id')
  eliminarDepartamento(@Param('id') id: string) {
    return this.avanceService.eliminarDepartamento(Number(id));
  }

  @Post('partidas')
  guardarPartida(@Body() body: Record<string, unknown>) {
    return this.avanceService.guardarPartida(body);
  }

  @Delete('partidas/:id')
  eliminarPartida(@Param('id') id: string) {
    return this.avanceService.eliminarPartida(Number(id));
  }

  @Post('planos/:id/image')
  subirImagenPlano(@Param('id') id: string) {
    return this.avanceService.subirImagenPlano(Number(id));
  }

  @Get('proyectos/:id/avance/resumen')
  resumenAvance(@Param('id') id: string) {
    return this.avanceService.resumenAvance(Number(id));
  }
}
