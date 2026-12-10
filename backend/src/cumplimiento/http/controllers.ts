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
  UseFilters,
  UseInterceptors,
} from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';

import {
  cerrarSesion,
  enrolarTrabajador,
  loginFiscalizador,
  loginTrabajador,
  loginUsuario,
} from '../auth';
import { config } from '../config';
import { withActor } from '../db';
import { AppError, invalido, noAutorizado } from '../errors';
import { exigirTrabajador } from '../permisos';
import {
  aceptarCorreccion,
  asistenciaDisponible,
  corregirMarca,
  marcar,
  reporteMarcas,
} from '../services/asistencia';
import {
  anularCharla,
  crearCharla,
  exportarListaCharla,
  listarCharlas,
  registrarPapelCharla,
  responderCharla,
} from '../services/charlas';
import {
  aceptarConsentimiento,
  CONSENTIMIENTO_VERSION,
  registrarModalidadPapel,
  revocarConsentimiento,
  textoConsentimiento,
} from '../services/consentimiento';
import {
  certificadoDocumento,
  descargarDocumento,
  listarDocumentos,
  ratificarDocumento,
} from '../services/documentos';
import { crearUsuario, obtenerEmpresa } from '../services/empresas';
import {
  anularEntrega,
  crearEntrega,
  crearItemCatalogo,
  fichaEpp,
  fichaEppPdf,
  listarCatalogo,
  registrarDevolucion,
  listarEntregas,
  registrarPapelEntrega,
  responderEntrega,
} from '../services/epp';
import {
  estadoPortalFiscalizador,
  listarAuditoria,
  rotarCredencialFiscalizador,
} from '../services/fiscalizador';
import {
  actualizarCorreo,
  crearTrabajador,
  listarTrabajadores,
  miPerfil,
  reenviarEnrolamiento,
} from '../services/trabajadores';
import { verificarCadena } from '../services/fiscalizador';
import { PORTAL_HTML, PORTAL_JS } from '../portal/portal.html';
import { ACTIVAR_HTML, ACTIVAR_JS } from '../portal/activar.html';
import { ArchivoSubido, enviarPdf, exigirPdf, LIMITE_PDF, RespuestaArchivo } from './archivos';
import { Contexto, ContextoInterceptor, Ctx, limitarIntentos } from './contexto';
import { CumplimientoErrorFilter } from './filtro';

type Cuerpo = Record<string, unknown> | undefined;
interface RespuestaTexto {
  set(cabeceras: Record<string, string>): void;
  send(cuerpo: string): void;
}
const texto = (b: Cuerpo, k: string) => String(b?.[k] ?? '');
const opcional = (b: Cuerpo, k: string) => (b?.[k] ? String(b[k]) : undefined);
const decision = (b: Cuerpo) => (b?.decision === 'rechazo' ? 'rechazo' : 'firma') as 'firma' | 'rechazo';
const red = (c: Ctx) => ({ ip: c.ip, userAgent: c.userAgent });
const ip = (c: Ctx) => c.ip ?? undefined;
const subirPdf = FileInterceptor('archivo', { limits: { fileSize: LIMITE_PDF } });

export function decorar() {
  return (target: object) => {
    UseFilters(CumplimientoErrorFilter)(target as never);
    UseInterceptors(ContextoInterceptor)(target as never);
  };
}

/** Sesiones. La app móvil guarda el token y lo envía como `Authorization: Bearer <token>`. */
@decorar()
@Controller('cumplimiento')
export class SesionesController {
  /** Portal web de fiscalización: no tiene interruptor; la empresa solo puede rotar la credencial. */
  @Get('portal')
  portal(@Res() res: RespuestaTexto) {
    res.set({
      'Content-Type': 'text/html; charset=utf-8',
      'Content-Security-Policy': "default-src 'self'; script-src 'self'; style-src 'unsafe-inline'; img-src 'self' blob: data:; frame-ancestors 'none'",
      'X-Content-Type-Options': 'nosniff',
      'Referrer-Policy': 'no-referrer',
    });
    res.send(PORTAL_HTML);
  }

  @Get('portal.js')
  portalJs(@Res() res: RespuestaTexto) {
    res.set({ 'Content-Type': 'application/javascript; charset=utf-8', 'X-Content-Type-Options': 'nosniff' });
    res.send(PORTAL_JS);
  }

  /** Página del enlace de enrolamiento: el trabajador crea su clave. */
  @Get('activar')
  activarPagina(@Res() res: RespuestaTexto) {
    res.set({
      'Content-Type': 'text/html; charset=utf-8',
      'Content-Security-Policy': "default-src 'self'; script-src 'self'; style-src 'unsafe-inline'; frame-ancestors 'none'",
      'X-Content-Type-Options': 'nosniff',
      'Referrer-Policy': 'no-referrer',
      'Cache-Control': 'no-store',
    });
    res.send(ACTIVAR_HTML);
  }

  @Get('activar.js')
  activarJs(@Res() res: RespuestaTexto) {
    res.set({ 'Content-Type': 'application/javascript; charset=utf-8', 'X-Content-Type-Options': 'nosniff' });
    res.send(ACTIVAR_JS);
  }

  @Get('salud')
  salud() {
    return { ok: true, asistencia: asistenciaDisponible() ? 'habilitada' : 'deshabilitada' };
  }

  @Post('auth/login')
  @HttpCode(200)
  async login(@Body() b: Cuerpo, @Contexto() c: Ctx) {
    limitarIntentos(`login:${c.ip}`);
    const s = await loginUsuario(texto(b, 'email'), texto(b, 'password'), c.ip);
    return { actor: { ...s.actor, ...s.perfil }, token: s.token, expiraEnHoras: config.sessionTtlHours.usuario };
  }

  @Post('auth/logout')
  @HttpCode(200)
  async logout(@Contexto() c: Ctx) {
    if (c.token) await cerrarSesion(c.token);
    return { ok: true };
  }

  @Get('auth/me')
  me(@Contexto() c: Ctx) {
    if (c.actor.tipo === 'anonimo') throw noAutorizado();
    return { actor: c.actor };
  }

  @Post('trabajador/login')
  @HttpCode(200)
  async loginTrabajador(@Body() b: Cuerpo, @Contexto() c: Ctx) {
    limitarIntentos(`trabajador:${c.ip}`);
    const s = await loginTrabajador(texto(b, 'rutEmpresa'), texto(b, 'rut'), texto(b, 'clave'), c.ip);
    return { actor: s.actor, token: s.token, expiraEnHoras: config.sessionTtlHours.trabajador };
  }

  /** El trabajador define su clave con el enlace que llegó a su correo personal. */
  @Post('trabajador/activar')
  @HttpCode(200)
  async activar(@Body() b: Cuerpo, @Contexto() c: Ctx) {
    limitarIntentos(`activar:${c.ip}`);
    await enrolarTrabajador(texto(b, 'token'), texto(b, 'clave'), c.ip);
    return { ok: true };
  }

  @Get('trabajador/perfil')
  perfil(@Contexto() c: Ctx) {
    return miPerfil(c.actor);
  }

  /** Portal fiscalizador: RUT del empleador + credencial. Solo lectura y cada acceso queda auditado. */
  @Post('fiscalizador/login')
  @HttpCode(200)
  async loginFiscalizador(@Body() b: Cuerpo, @Contexto() c: Ctx) {
    limitarIntentos(`fiscalizador:${c.ip}`);
    const s = await loginFiscalizador(texto(b, 'rutEmpresa'), texto(b, 'credencial'), c.ip);
    return { actor: s.actor, token: s.token, expiraEnHoras: config.sessionTtlHours.fiscalizador };
  }
}

@decorar()
@Controller('cumplimiento')
export class EmpresaController {
  @Post('usuarios')
  usuarios(@Body() b: Cuerpo, @Contexto() c: Ctx) {
    return crearUsuario(
      c.actor,
      { email: texto(b, 'email'), nombre: texto(b, 'nombre'), rol: texto(b, 'rol'), password: texto(b, 'password') },
      ip(c),
    );
  }

  @Get('trabajadores')
  trabajadores(@Query('q') q: string | undefined, @Contexto() c: Ctx) {
    return listarTrabajadores(c.actor, q);
  }

  @Post('trabajadores')
  crearTrabajador(@Body() b: Cuerpo, @Contexto() c: Ctx) {
    return crearTrabajador(c.actor, b, ip(c));
  }

  @Put('trabajadores/:id/correo')
  async correo(@Param('id', ParseUUIDPipe) id: string, @Body() b: Cuerpo, @Contexto() c: Ctx) {
    await actualizarCorreo(c.actor, id, texto(b, 'correoPersonal'), ip(c));
    return { ok: true };
  }

  @Post('trabajadores/:id/reenviar')
  reenviar(@Param('id', ParseUUIDPipe) id: string, @Contexto() c: Ctx) {
    return reenviarEnrolamiento(c.actor, id, ip(c));
  }

  /** Alternativa en papel para quien no consiente la firma electrónica. */
  @Post('trabajadores/:id/papel')
  papel(@Param('id', ParseUUIDPipe) id: string, @Contexto() c: Ctx) {
    return registrarModalidadPapel(c.actor, id, ip(c));
  }

  @Get('consentimiento')
  async consentimiento(@Contexto() c: Ctx) {
    const a = exigirTrabajador(c.actor);
    const empresa = await withActor(a, obtenerEmpresa);
    return { version: CONSENTIMIENTO_VERSION, texto: textoConsentimiento(empresa.razon_social) };
  }

  @Post('consentimiento')
  @HttpCode(200)
  aceptar(@Body() b: Cuerpo, @Contexto() c: Ctx) {
    return aceptarConsentimiento(c.actor, texto(b, 'clave'), red(c));
  }

  @Delete('consentimiento')
  async revocar(@Body() b: Cuerpo, @Contexto() c: Ctx) {
    await revocarConsentimiento(c.actor, texto(b, 'clave'), red(c));
    return { ok: true };
  }

  @Get('fiscalizador/credencial')
  portal(@Contexto() c: Ctx) {
    return estadoPortalFiscalizador(c.actor);
  }

  /** Solo se puede rotar la credencial; el portal no se puede desactivar ni borrar. */
  @Post('fiscalizador/credencial')
  @HttpCode(200)
  rotar(@Contexto() c: Ctx) {
    return rotarCredencialFiscalizador(c.actor, ip(c));
  }

  @Get('auditoria')
  auditoria(@Query('desdeId') desdeId: string | undefined, @Query('limite') limite: string | undefined, @Contexto() c: Ctx) {
    return listarAuditoria(c.actor, {
      desdeId: desdeId ? Number(desdeId) : undefined,
      limite: limite ? Number(limite) : undefined,
    });
  }

  @Get('auditoria/verificar')
  verificar(@Contexto() c: Ctx) {
    return verificarCadena(c.actor);
  }
}

@decorar()
@Controller('cumplimiento/epp')
export class EppController {
  @Get('catalogo')
  catalogo(@Contexto() c: Ctx) {
    return listarCatalogo(c.actor);
  }

  @Post('catalogo')
  nuevoItem(@Body() b: Cuerpo, @Contexto() c: Ctx) {
    return crearItemCatalogo(c.actor, { nombre: texto(b, 'nombre'), categoria: opcional(b, 'categoria') }, ip(c));
  }

  @Get('entregas')
  entregas(@Query('estado') estado: string | undefined, @Query('trabajadorId') trabajadorId: string | undefined, @Contexto() c: Ctx) {
    return listarEntregas(c.actor, { estado, trabajadorId });
  }

  @Post('entregas')
  crear(@Body() b: Cuerpo, @Contexto() c: Ctx) {
    return crearEntrega(c.actor, b, ip(c));
  }

  /** El propio trabajador firma o rechaza con su clave personal. */
  @Post('entregas/:id/responder')
  @HttpCode(200)
  responder(@Param('id', ParseUUIDPipe) id: string, @Body() b: Cuerpo, @Contexto() c: Ctx) {
    return responderEntrega(c.actor, id, { clave: texto(b, 'clave'), decision: decision(b), motivo: opcional(b, 'motivo') }, red(c));
  }

  @Post('entregas/:id/papel')
  @UseInterceptors(subirPdf)
  papel(@Param('id', ParseUUIDPipe) id: string, @UploadedFile() f: ArchivoSubido | undefined, @Contexto() c: Ctx) {
    return registrarPapelEntrega(c.actor, id, exigirPdf(f), ip(c));
  }

  /** Columna "Fecha devolución / Firma de bodega" de la hoja Control de EPP. */
  @Post('items/:id/devolucion')
  devolucion(@Param('id', ParseUUIDPipe) id: string, @Body() b: Cuerpo, @Contexto() c: Ctx) {
    return registrarDevolucion(c.actor, id, { fecha: texto(b, 'fecha'), observacion: opcional(b, 'observacion') }, ip(c));
  }

  /** Ficha Control de EPP del trabajador (JSON para la app). */
  @Get('ficha/:trabajadorId')
  ficha(@Param('trabajadorId', ParseUUIDPipe) trabajadorId: string, @Contexto() c: Ctx) {
    return fichaEpp(c.actor, trabajadorId);
  }

  @Get('ficha/:trabajadorId/pdf')
  async fichaPdf(@Param('trabajadorId', ParseUUIDPipe) trabajadorId: string, @Contexto() c: Ctx, @Res() res: RespuestaArchivo) {
    const r = await fichaEppPdf(c.actor, trabajadorId);
    enviarPdf(res, r.pdf, r.nombre);
  }

  /** No existe borrado: se anula con motivo y lo firmado se conserva. */
  @Post('entregas/:id/anular')
  @HttpCode(200)
  anular(@Param('id', ParseUUIDPipe) id: string, @Body() b: Cuerpo, @Contexto() c: Ctx) {
    return anularEntrega(c.actor, id, texto(b, 'motivo'), ip(c));
  }
}

@decorar()
@Controller('cumplimiento/charlas')
export class CharlasController {
  @Get()
  listar(@Contexto() c: Ctx) {
    return listarCharlas(c.actor);
  }

  @Post()
  crear(@Body() b: Cuerpo, @Contexto() c: Ctx) {
    return crearCharla(c.actor, b, ip(c));
  }

  @Post(':id/responder')
  @HttpCode(200)
  responder(@Param('id', ParseUUIDPipe) id: string, @Body() b: Cuerpo, @Contexto() c: Ctx) {
    return responderCharla(c.actor, id, { clave: texto(b, 'clave'), decision: decision(b), motivo: opcional(b, 'motivo') }, red(c));
  }

  @Post(':id/papel')
  @UseInterceptors(subirPdf)
  papel(
    @Param('id', ParseUUIDPipe) id: string,
    @Query('trabajadorId') trabajadorId: string | undefined,
    @UploadedFile() f: ArchivoSubido | undefined,
    @Contexto() c: Ctx,
  ) {
    if (!trabajadorId) throw invalido('Falta trabajadorId');
    return registrarPapelCharla(c.actor, id, trabajadorId, exigirPdf(f), ip(c));
  }

  @Get(':id/lista')
  async lista(@Param('id', ParseUUIDPipe) id: string, @Contexto() c: Ctx, @Res() res: RespuestaArchivo) {
    const r = await exportarListaCharla(c.actor, id);
    enviarPdf(res, r.pdf, r.nombre);
  }

  /** No existe borrado: se anula con motivo y lo firmado se conserva. */
  @Post(':id/anular')
  @HttpCode(200)
  anular(@Param('id', ParseUUIDPipe) id: string, @Body() b: Cuerpo, @Contexto() c: Ctx) {
    return anularCharla(c.actor, id, texto(b, 'motivo'), ip(c));
  }
}

@decorar()
@Controller('cumplimiento/documentos')
export class DocumentosController {
  @Get()
  listar(@Query() q: Record<string, string>, @Contexto() c: Ctx) {
    return listarDocumentos(c.actor, q);
  }

  /** Entrega el PDF solo si su SHA-256 coincide con el registrado al firmar. */
  @Get(':id')
  async descargar(@Param('id', ParseUUIDPipe) id: string, @Contexto() c: Ctx, @Res() res: RespuestaArchivo) {
    const r = await descargarDocumento(c.actor, id, ip(c));
    enviarPdf(res, r.pdf, r.nombre, { 'X-Documento-SHA256': r.sha256 });
  }

  @Get(':id/certificado')
  async certificado(@Param('id', ParseUUIDPipe) id: string, @Contexto() c: Ctx, @Res() res: RespuestaArchivo) {
    const r = await certificadoDocumento(c.actor, id, ip(c));
    enviarPdf(res, r.pdf, r.nombre, { 'X-Documento-Integro': String(r.integro) });
  }

  @Post(':id/ratificar')
  @HttpCode(200)
  ratificar(@Param('id', ParseUUIDPipe) id: string, @Body() b: Cuerpo, @Contexto() c: Ctx) {
    return ratificarDocumento(c.actor, id, texto(b, 'clave'), red(c));
  }
}

/**
 * Asistencia (Res. Exenta 38): APAGADA en el servidor mientras no haya certificación externa
 * y autorización de la DT. Con ASISTENCIA_MODO=apagado la API responde 503 antes de tocar datos,
 * y además la base de datos rechaza marcaciones por trigger.
 */
@decorar()
@Controller('cumplimiento/asistencia')
export class AsistenciaController {
  private exigirHabilitada() {
    if (config.asistenciaModo === 'apagado') {
      throw new AppError(503, 'asistencia_deshabilitada', 'La asistencia está deshabilitada hasta contar con certificación y autorización de la DT');
    }
  }

  @Post('marcas')
  marcar(@Body() b: Cuerpo, @Contexto() c: Ctx) {
    this.exigirHabilitada();
    return marcar(c.actor, b, ip(c));
  }

  @Post('marcas/:id/correccion')
  corregir(@Param('id', ParseUUIDPipe) id: string, @Body() b: Cuerpo, @Contexto() c: Ctx) {
    this.exigirHabilitada();
    return corregirMarca(c.actor, id, { marcadoEn: texto(b, 'marcadoEn'), motivo: texto(b, 'motivo') }, ip(c));
  }

  @Post('correcciones/:id/aceptar')
  @HttpCode(200)
  async aceptar(@Param('id', ParseUUIDPipe) id: string, @Contexto() c: Ctx) {
    this.exigirHabilitada();
    await aceptarCorreccion(c.actor, id, ip(c));
    return { ok: true };
  }

  @Get('reporte')
  reporte(@Query('desde') desde: string, @Query('hasta') hasta: string, @Query('trabajadorId') trabajadorId: string | undefined, @Contexto() c: Ctx) {
    this.exigirHabilitada();
    if (!desde || !hasta) throw invalido('Indica desde y hasta (AAAA-MM-DD)');
    return reporteMarcas(c.actor, { desde, hasta, trabajadorId });
  }
}
