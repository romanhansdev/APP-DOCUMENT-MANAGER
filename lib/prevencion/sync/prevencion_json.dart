import '../../core/remoto/id_unico.dart';
import '../models/asistente_charla_model.dart';
import '../models/charla_seguridad_model.dart';
import '../models/metricas_seguridad_model.dart';
import '../models/obra_prevencion_model.dart';
import '../models/riesgo_model.dart';

// Conversión de los modelos de Prevención al formato del servidor (dm.registros).

Map<String, dynamic> obraAJson(ObraPrevencion o) => {
      'id': o.id,
      'nombre': o.nombre,
      'ubicacion': o.ubicacion,
      'mandante': o.mandante,
      'prevencionistaId': o.prevencionistaId,
      'supervisorIds': o.supervisorIds,
      'rrhhObraNombre': o.rrhhObraNombre,
    };

ObraPrevencion obraDesdeJson(Map<String, dynamic> j) => ObraPrevencion(
      id: j['id'].toString(),
      nombre: (j['nombre'] ?? '').toString(),
      ubicacion: (j['ubicacion'] ?? '').toString(),
      mandante: (j['mandante'] ?? '').toString(),
      prevencionistaId: (j['prevencionistaId'] ?? '').toString(),
      supervisorIds: textos(j['supervisorIds']),
      rrhhObraNombre: j['rrhhObraNombre']?.toString(),
    );

Map<String, dynamic> riesgoAJson(Riesgo r) => {
      'id': r.id,
      'obraId': r.obraId,
      'obraNombre': r.obraNombre,
      'registradoPor': r.registradoPor,
      'area': r.area,
      'ubicacion': r.ubicacion,
      'descripcion': r.descripcion,
      'comentario': r.comentario,
      'nivel': r.nivel.name,
      'responsable': r.responsable,
      'accionInmediata': r.accionInmediata,
      'fecha': r.fecha.toIso8601String(),
      'fotoPaths': r.fotoPaths,
      'planAccion': r.planAccion,
      'comentarioAccion': r.comentarioAccion,
      'accionDefinidaPor': r.accionDefinidaPor,
      'usuarioComunicadoId': r.usuarioComunicadoId,
      'usuarioComunicadoNombre': r.usuarioComunicadoNombre,
      'usuarioComunicadoRol': r.usuarioComunicadoRol,
      'fechaAccionTomada': r.fechaAccionTomada?.toIso8601String(),
      'responsableLevantamientoId': r.responsableLevantamientoId,
      'responsableLevantamientoNombre': r.responsableLevantamientoNombre,
      'responsableLevantamientoRol': r.responsableLevantamientoRol,
      'fechaAsignacionLevantamiento': r.fechaAsignacionLevantamiento?.toIso8601String(),
      'comentarioLevantamiento': r.comentarioLevantamiento,
      'fechaLevantamiento': r.fechaLevantamiento?.toIso8601String(),
      'evidenciaLevantamientoPaths': r.evidenciaLevantamientoPaths,
      'estado': r.estado.name,
    };

Riesgo riesgoDesdeJson(Map<String, dynamic> j) => Riesgo(
      id: j['id'].toString(),
      obraId: j['obraId'].toString(),
      obraNombre: (j['obraNombre'] ?? '').toString(),
      registradoPor: (j['registradoPor'] ?? '').toString(),
      area: (j['area'] ?? '').toString(),
      ubicacion: (j['ubicacion'] ?? '').toString(),
      descripcion: (j['descripcion'] ?? '').toString(),
      comentario: (j['comentario'] ?? '').toString(),
      nivel: enumPorNombre(NivelRiesgo.values, j['nivel'], NivelRiesgo.medio),
      responsable: (j['responsable'] ?? '').toString(),
      accionInmediata: (j['accionInmediata'] ?? '').toString(),
      fecha: fechaDe(j['fecha']) ?? DateTime.now(),
      fotoPaths: textos(j['fotoPaths']),
      planAccion: (j['planAccion'] ?? '').toString(),
      comentarioAccion: (j['comentarioAccion'] ?? '').toString(),
      accionDefinidaPor: (j['accionDefinidaPor'] ?? '').toString(),
      usuarioComunicadoId: j['usuarioComunicadoId']?.toString(),
      usuarioComunicadoNombre: (j['usuarioComunicadoNombre'] ?? '').toString(),
      usuarioComunicadoRol: (j['usuarioComunicadoRol'] ?? '').toString(),
      fechaAccionTomada: fechaDe(j['fechaAccionTomada']),
      responsableLevantamientoId: j['responsableLevantamientoId']?.toString(),
      responsableLevantamientoNombre: (j['responsableLevantamientoNombre'] ?? '').toString(),
      responsableLevantamientoRol: (j['responsableLevantamientoRol'] ?? '').toString(),
      fechaAsignacionLevantamiento: fechaDe(j['fechaAsignacionLevantamiento']),
      comentarioLevantamiento: (j['comentarioLevantamiento'] ?? '').toString(),
      fechaLevantamiento: fechaDe(j['fechaLevantamiento']),
      evidenciaLevantamientoPaths: textos(j['evidenciaLevantamientoPaths']),
      estado: enumPorNombre(EstadoRiesgo.values, j['estado'], EstadoRiesgo.pendiente),
    );

Map<String, dynamic> asistenteAJson(AsistenteCharla a) => {
      'nombre': a.nombre,
      'rut': a.rut,
      'cargo': a.cargo,
      'empresa': a.empresa,
      'obraOrigen': a.obraOrigen,
      'tipo': a.tipo.name,
      'firmaPath': a.firmaPath,
      'observacion': a.observacion,
    };

AsistenteCharla asistenteDesdeJson(Map<String, dynamic> j) => AsistenteCharla(
      nombre: (j['nombre'] ?? '').toString(),
      rut: j['rut']?.toString(),
      cargo: j['cargo']?.toString(),
      empresa: j['empresa']?.toString(),
      obraOrigen: j['obraOrigen']?.toString(),
      tipo: enumPorNombre(TipoAsistenteCharla.values, j['tipo'], TipoAsistenteCharla.trabajadorObra),
      firmaPath: j['firmaPath']?.toString(),
      observacion: j['observacion']?.toString(),
    );

Map<String, dynamic> charlaAJson(CharlaSeguridad c) => {
      'id': c.id,
      'obraId': c.obraId,
      'obraNombre': c.obraNombre,
      'registradoPor': c.registradoPor,
      'supervisorId': c.supervisorId,
      'plantillaId': c.plantillaId,
      'categoria': c.categoria,
      'supervisor': c.supervisor,
      'sector': c.sector,
      'tema': c.tema,
      'objetivo': c.objetivo,
      'acuerdos': c.acuerdos,
      'asistentes': c.asistentes,
      'asistentesDetalle': c.asistentesDetalle.map(asistenteAJson).toList(),
      'trabajosOperacion': c.trabajosOperacion,
      'recursosUtilizados': c.recursosUtilizados,
      'riesgosClaves': c.riesgosClaves,
      'medidasPrevencion': c.medidasPrevencion,
      'referenciasNormativas': c.referenciasNormativas,
      'fuentesApoyo': c.fuentesApoyo,
      'observaciones': c.observaciones,
      'evidenciaPath': c.evidenciaPath,
      'fotoPersonalPath': c.fotoPersonalPath,
      'fotoRegistroFirmadoPath': c.fotoRegistroFirmadoPath,
      'fecha': c.fecha.toIso8601String(),
      'generadaDesdePrograma': c.generadaDesdePrograma,
      'programaMensualId': c.programaMensualId,
      'programaMensualNombre': c.programaMensualNombre,
      'estado': c.estado.name,
      'servidorId': c.servidorId,
    };

CharlaSeguridad charlaDesdeJson(Map<String, dynamic> j) => CharlaSeguridad(
      id: j['id'].toString(),
      obraId: j['obraId'].toString(),
      obraNombre: (j['obraNombre'] ?? '').toString(),
      registradoPor: (j['registradoPor'] ?? '').toString(),
      supervisorId: j['supervisorId']?.toString(),
      plantillaId: j['plantillaId']?.toString(),
      categoria: j['categoria']?.toString(),
      supervisor: (j['supervisor'] ?? '').toString(),
      sector: (j['sector'] ?? '').toString(),
      tema: (j['tema'] ?? '').toString(),
      objetivo: (j['objetivo'] ?? '').toString(),
      acuerdos: (j['acuerdos'] ?? '').toString(),
      asistentes: textos(j['asistentes']),
      asistentesDetalle: ((j['asistentesDetalle'] as List?) ?? const [])
          .whereType<Map>()
          .map((m) => asistenteDesdeJson(Map<String, dynamic>.from(m)))
          .toList(),
      trabajosOperacion: textos(j['trabajosOperacion']),
      recursosUtilizados: textos(j['recursosUtilizados']),
      riesgosClaves: textos(j['riesgosClaves']),
      medidasPrevencion: textos(j['medidasPrevencion']),
      referenciasNormativas: textos(j['referenciasNormativas']),
      fuentesApoyo: textos(j['fuentesApoyo']),
      observaciones: (j['observaciones'] ?? '').toString(),
      evidenciaPath: j['evidenciaPath']?.toString(),
      fotoPersonalPath: j['fotoPersonalPath']?.toString(),
      fotoRegistroFirmadoPath: j['fotoRegistroFirmadoPath']?.toString(),
      fecha: fechaDe(j['fecha']) ?? DateTime.now(),
      generadaDesdePrograma: j['generadaDesdePrograma'] as bool?,
      programaMensualId: j['programaMensualId']?.toString(),
      programaMensualNombre: j['programaMensualNombre']?.toString(),
      estado: enumPorNombre(EstadoCharla.values, j['estado'], EstadoCharla.pendiente),
      servidorId: j['servidorId']?.toString(),
    );

EventoSeguridad eventoDesdeJson(Map<String, dynamic> j) => EventoSeguridad(
      id: j['id'].toString(),
      obraId: j['obraId'].toString(),
      fecha: fechaDe(j['fecha']) ?? DateTime.now(),
      categoria: (j['categoria'] ?? '').toString(),
      sector: (j['sector'] ?? '').toString(),
      descripcion: (j['descripcion'] ?? '').toString(),
      severidad: enumPorNombre(SeveridadEventoSeguridad.values, j['severidad'], SeveridadEventoSeguridad.leve),
      diasPerdidos: (j['diasPerdidos'] as num?)?.toInt() ?? 0,
    );
