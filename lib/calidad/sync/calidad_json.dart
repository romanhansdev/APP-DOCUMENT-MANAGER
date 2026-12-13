import '../../core/remoto/id_unico.dart';
import '../models/avance_model.dart';
import '../models/casa_model.dart';
import '../models/cuadrilla_model.dart';
import '../models/espacios_calidad_model.dart';
import '../models/observacion_model.dart';
import '../models/partida_model.dart';
import '../models/plan_partida_casa_model.dart';
import '../models/planilla_programacion_model.dart';
import '../models/produccion_model.dart';
import '../models/proyecto_calidad_model.dart';

// Conversión de los modelos de Calidad al formato del servidor (dm.registros).

String? _iso(DateTime? f) => f?.toIso8601String();
String _txt(Object? v) => (v ?? '').toString();
String? _opt(Object? v) => v?.toString();
double? _num(Object? v) => (v as num?)?.toDouble();

Map<String, dynamic> proyectoAJson(ProyectoCalidadModel p) => {
      'id': p.id,
      'nombre': p.nombre,
      'descripcion': p.descripcion,
      'fechaInicio': _iso(p.fechaInicio),
      'fechaEntrega': _iso(p.fechaEntrega),
      'etapas': p.etapas
          .map((e) =>
              {'id': e.id, 'nombre': e.nombre, 'descripcion': e.descripcion})
          .toList(),
    };

ProyectoCalidadModel proyectoDesdeJson(Map<String, dynamic> j) =>
    ProyectoCalidadModel(
      id: _txt(j['id']),
      nombre: _txt(j['nombre']),
      descripcion: _opt(j['descripcion']),
      fechaInicio: fechaDe(j['fechaInicio']),
      fechaEntrega: fechaDe(j['fechaEntrega']),
      etapas: ((j['etapas'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => EtapaProyectoCalidadModel(
              id: _txt(e['id']),
              nombre: _txt(e['nombre']),
              descripcion: _opt(e['descripcion'])))
          .toList(),
    );

Map<String, dynamic> partidaAJson(PartidaCalidadModel p) => {
      'id': p.id,
      'codigo': p.codigo,
      'nombre': p.nombre,
      'descripcion': p.descripcion,
      'activa': p.activa,
    };

PartidaCalidadModel partidaDesdeJson(Map<String, dynamic> j) =>
    PartidaCalidadModel(
      id: _txt(j['id']),
      codigo: _txt(j['codigo']),
      nombre: _txt(j['nombre']),
      descripcion: _txt(j['descripcion']),
      activa: j['activa'] != false,
    );

Map<String, dynamic> casaAJson(CasaModel c) => {
      'id': c.id,
      'numero': c.numero,
      'tipo': c.tipo,
      'estadoGeneral': c.estadoGeneral.name,
      'planoId': c.planoId,
      'partidaIds': c.partidaIds,
      'proyectoId': c.proyectoId,
      'etapaId': c.etapaId,
      'etiquetaUnidad': c.etiquetaUnidad,
      'nombrePersonalizado': c.nombrePersonalizado,
      'fechaInicio': _iso(c.fechaInicio),
    };

CasaModel casaDesdeJson(Map<String, dynamic> j) => CasaModel(
      id: _txt(j['id']),
      numero: _txt(j['numero']),
      tipo: _txt(j['tipo']),
      estadoGeneral: enumPorNombre(EstadoGeneralCasa.values, j['estadoGeneral'],
          EstadoGeneralCasa.values.first),
      planoId: _txt(j['planoId']),
      partidaIds: textos(j['partidaIds']),
      proyectoId: _txt(j['proyectoId'] ?? 'proyecto-general'),
      etapaId: _opt(j['etapaId']),
      etiquetaUnidad: _txt(j['etiquetaUnidad'] ?? 'Casa'),
      nombrePersonalizado: _opt(j['nombrePersonalizado']),
      fechaInicio: fechaDe(j['fechaInicio']),
    );

Map<String, dynamic> espacioAJson(EspacioCalidadModel e) => {
      'id': e.id,
      'casaId': e.casaId,
      'nombre': e.nombre,
      'nivel': e.nivel.name,
      'fechaCreacion': e.fechaCreacion.toIso8601String(),
    };

EspacioCalidadModel espacioDesdeJson(Map<String, dynamic> j) =>
    EspacioCalidadModel(
      id: _txt(j['id']),
      casaId: _txt(j['casaId']),
      nombre: _txt(j['nombre']),
      nivel: enumPorNombre(NivelCalidadEspacio.values, j['nivel'],
          NivelCalidadEspacio.values.first),
      fechaCreacion: fechaDe(j['fechaCreacion']) ?? DateTime.now(),
    );

String idRevision(String casaId, String espacioId, String partidaId) =>
    '$casaId|$espacioId|$partidaId';

Map<String, dynamic> revisionAJson(RevisionPartidaEspacioCalidad r) => {
      'id': idRevision(r.casaId, r.espacioId, r.partidaId),
      'casaId': r.casaId,
      'espacioId': r.espacioId,
      'partidaId': r.partidaId,
      'estado': r.estado.name,
      'fechaActualizacion': r.fechaActualizacion.toIso8601String(),
      'actualizadoPor': r.actualizadoPor,
      'frecuencia': r.frecuencia.name,
      'fechaInicio': _iso(r.fechaInicio),
      'fechaTermino': _iso(r.fechaTermino),
    };

RevisionPartidaEspacioCalidad revisionDesdeJson(Map<String, dynamic> j) =>
    RevisionPartidaEspacioCalidad(
      casaId: _txt(j['casaId']),
      espacioId: _txt(j['espacioId']),
      partidaId: _txt(j['partidaId']),
      estado: enumPorNombre(EstadoRevisionPartidaEspacio.values, j['estado'],
          EstadoRevisionPartidaEspacio.values.first),
      fechaActualizacion: fechaDe(j['fechaActualizacion']) ?? DateTime.now(),
      actualizadoPor: _opt(j['actualizadoPor']),
      frecuencia: enumPorNombre(FrecuenciaPlanificacionCalidad.values,
          j['frecuencia'], FrecuenciaPlanificacionCalidad.semanal),
      fechaInicio: fechaDe(j['fechaInicio']),
      fechaTermino: fechaDe(j['fechaTermino']),
    );

/// La foto viaja como archivo aparte, nunca incrustada en el registro.
Map<String, dynamic> observacionAJson(ObservacionCalidad o) => {
      'id': o.id,
      'casaId': o.casaId,
      'casaNombre': o.casaNombre,
      'partidaId': o.partidaId,
      'partidaNombre': o.partidaNombre,
      'elementoPlanoId': o.elementoPlanoId,
      'elementoCodigo': o.elementoCodigo,
      'sector': o.sector,
      'cara': o.cara,
      'nivelEtiqueta': o.nivelEtiqueta,
      'espacioId': o.espacioId,
      'espacioNombre': o.espacioNombre,
      'descripcion': o.descripcion,
      'fotoPath': o.fotoPath,
      'senalizacionX': o.senalizacionX,
      'senalizacionY': o.senalizacionY,
      'creadaPor': o.creadaPor,
      'fechaCreacion': o.fechaCreacion.toIso8601String(),
      'estado': o.estado.name,
      'fechaLevantamiento': _iso(o.fechaLevantamiento),
      'evidenciaLevantamientoPath': o.evidenciaLevantamientoPath,
      'fotoArchivoId': o.fotoArchivoId,
      'evidenciaArchivoId': o.evidenciaArchivoId,
      'responsableId': o.responsableId,
      'responsableNombre': o.responsableNombre,
      'fechaAprobacion': _iso(o.fechaAprobacion),
      'aprobadaPor': o.aprobadaPor,
      'historial': o.historial.map((e) => e.toJson()).toList(),
    };

ObservacionCalidad observacionDesdeJson(Map<String, dynamic> j) =>
    ObservacionCalidad(
      id: _txt(j['id']),
      casaId: _txt(j['casaId']),
      casaNombre: _txt(j['casaNombre']),
      partidaId: _txt(j['partidaId']),
      partidaNombre: _txt(j['partidaNombre']),
      elementoPlanoId: _txt(j['elementoPlanoId']),
      elementoCodigo: _txt(j['elementoCodigo']),
      sector: _txt(j['sector']),
      cara: _txt(j['cara']),
      nivelEtiqueta: _txt(j['nivelEtiqueta']),
      espacioId: _opt(j['espacioId']),
      espacioNombre: _opt(j['espacioNombre']),
      descripcion: _txt(j['descripcion']),
      fotoPath: _opt(j['fotoPath']),
      senalizacionX: _num(j['senalizacionX']),
      senalizacionY: _num(j['senalizacionY']),
      creadaPor: _opt(j['creadaPor']),
      fechaCreacion: fechaDe(j['fechaCreacion']) ?? DateTime.now(),
      estado: enumPorNombre(
          EstadoObservacion.values, j['estado'], EstadoObservacion.pendiente),
      fechaLevantamiento: fechaDe(j['fechaLevantamiento']),
      evidenciaLevantamientoPath: _opt(j['evidenciaLevantamientoPath']),
      fotoArchivoId: _opt(j['fotoArchivoId']),
      evidenciaArchivoId: _opt(j['evidenciaArchivoId']),
      responsableId: _opt(j['responsableId']),
      responsableNombre: _opt(j['responsableNombre']),
      fechaAprobacion: fechaDe(j['fechaAprobacion']),
      aprobadaPor: _opt(j['aprobadaPor']),
      historial: ((j['historial'] as List?) ?? const [])
          .map(EventoObservacion.desdeJson)
          .whereType<EventoObservacion>()
          .toList(),
    );

Map<String, dynamic> cuadrillaAJson(Cuadrilla c) => {
      'id': c.id,
      'proyectoId': c.proyectoId,
      'nombre': c.nombre,
      'miembros': c.miembros.map((m) => m.aJson()).toList(),
      'activa': c.activa,
      'fechaCreacion': c.fechaCreacion.toIso8601String(),
    };

Cuadrilla cuadrillaDesdeJson(Map<String, dynamic> j) => Cuadrilla(
      id: _txt(j['id']),
      proyectoId: _txt(j['proyectoId']),
      nombre: _txt(j['nombre']),
      miembros: ((j['miembros'] as List?) ?? const [])
          .map(MiembroCuadrilla.desdeJson)
          .whereType<MiembroCuadrilla>()
          .toList(),
      activa: j['activa'] != false,
      fechaCreacion: fechaDe(j['fechaCreacion']) ?? DateTime.now(),
    );

String idAvance(String casaId, String partidaId, String elementoPlanoId) =>
    '$casaId|$partidaId|$elementoPlanoId';

Map<String, dynamic> avanceAJson(AvanceElementoCalidad a) => {
      'id': idAvance(a.casaId, a.partidaId, a.elementoPlanoId),
      'casaId': a.casaId,
      'partidaId': a.partidaId,
      'elementoPlanoId': a.elementoPlanoId,
      'porcentaje': a.porcentaje,
      'estado': a.estado.name,
      'fechaActualizacion': a.fechaActualizacion.toIso8601String(),
      'actualizadoPor': a.actualizadoPor,
    };

AvanceElementoCalidad avanceDesdeJson(Map<String, dynamic> j) =>
    AvanceElementoCalidad(
      casaId: _txt(j['casaId']),
      partidaId: _txt(j['partidaId']),
      elementoPlanoId: _txt(j['elementoPlanoId']),
      porcentaje: (j['porcentaje'] as num?)?.toInt() ?? 0,
      estado: enumPorNombre(EstadoAvanceElemento.values, j['estado'],
          EstadoAvanceElemento.values.first),
      fechaActualizacion: fechaDe(j['fechaActualizacion']) ?? DateTime.now(),
      actualizadoPor: _opt(j['actualizadoPor']),
    );

String idPlan(String casaId, String partidaId) => '$casaId|$partidaId';

Map<String, dynamic> planAJson(PlanPartidaCasaModel p) => {
      'id': idPlan(p.casaId, p.partidaId),
      'casaId': p.casaId,
      'partidaId': p.partidaId,
      'orden': p.orden,
      'fechaInicio': _iso(p.fechaInicio),
      'fechaTermino': _iso(p.fechaTermino),
      'responsable': p.responsable,
      'responsableUsuarioId': p.responsableUsuarioId,
      'estado': p.estado.name,
      'tareasDiarias': p.tareasDiarias
          .map((t) => {
                'id': t.id,
                'descripcion': t.descripcion,
                'fecha': t.fecha.toIso8601String(),
                'fechaTermino': _iso(t.fechaTermino),
                'completada': t.completada,
              })
          .toList(),
    };

PlanPartidaCasaModel planDesdeJson(Map<String, dynamic> j) =>
    PlanPartidaCasaModel(
      casaId: _txt(j['casaId']),
      partidaId: _txt(j['partidaId']),
      orden: (j['orden'] as num?)?.toInt() ?? 0,
      fechaInicio: fechaDe(j['fechaInicio']),
      fechaTermino: fechaDe(j['fechaTermino']),
      responsable: _opt(j['responsable']),
      responsableUsuarioId: _opt(j['responsableUsuarioId']),
      estado: enumPorNombre(EstadoPlanPartidaCasa.values, j['estado'],
          EstadoPlanPartidaCasa.pendiente),
      tareasDiarias: ((j['tareasDiarias'] as List?) ?? const [])
          .whereType<Map>()
          .map((t) => TareaDiariaPartidaModel(
                id: _txt(t['id']),
                descripcion: _txt(t['descripcion']),
                fecha: fechaDe(t['fecha']) ?? DateTime.now(),
                fechaTermino: fechaDe(t['fechaTermino']),
                completada: t['completada'] == true,
              ))
          .toList(),
    );

Map<String, dynamic> filaAJson(FilaPlanillaProgramacionModel f) => {
      'id': f.id,
      'proyectoId': f.proyectoId,
      'casaId': f.casaId,
      'partidaId': f.partidaId,
      'etapaId': f.etapaId,
      'responsable': f.responsable,
      'responsableUsuarioId': f.responsableUsuarioId,
      'fechaInicio': f.fechaInicio.toIso8601String(),
      'fechaTermino': f.fechaTermino.toIso8601String(),
      'campoExtraNombre': f.campoExtraNombre,
      'campoExtraValor': f.campoExtraValor,
      'meta': f.meta,
      'estado': f.estado.name,
      'celdas': f.celdas
          .map((c) => {
                'fecha': c.fecha.toIso8601String(),
                'valor': c.valor,
                'estado': c.estado.name
              })
          .toList(),
    };

FilaPlanillaProgramacionModel filaDesdeJson(Map<String, dynamic> j) =>
    FilaPlanillaProgramacionModel(
      id: _txt(j['id']),
      proyectoId: _txt(j['proyectoId']),
      casaId: _txt(j['casaId']),
      partidaId: _txt(j['partidaId']),
      etapaId: _opt(j['etapaId']),
      responsable: _opt(j['responsable']),
      responsableUsuarioId: _opt(j['responsableUsuarioId']),
      fechaInicio: fechaDe(j['fechaInicio']) ?? DateTime.now(),
      fechaTermino: fechaDe(j['fechaTermino']) ?? DateTime.now(),
      campoExtraNombre: _opt(j['campoExtraNombre']),
      campoExtraValor: _opt(j['campoExtraValor']),
      meta: _txt(j['meta']),
      estado: enumPorNombre(EstadoFilaProgramacion.values, j['estado'],
          EstadoFilaProgramacion.pendiente),
      celdas: ((j['celdas'] as List?) ?? const [])
          .whereType<Map>()
          .map((c) => CeldaPlanillaProgramacionModel(
                fecha: fechaDe(c['fecha']) ?? DateTime.now(),
                valor: _txt(c['valor']),
                estado: enumPorNombre(EstadoCeldaProgramacion.values,
                    c['estado'], EstadoCeldaProgramacion.programada),
              ))
          .toList(),
    );

Map<String, dynamic> produccionAJson(RegistroProduccion r) => {
      'id': r.id,
      'proyectoId': r.proyectoId,
      'proyectoNombre': r.proyectoNombre,
      'torre': r.torre,
      'piso': r.piso,
      'unidad': r.unidad,
      'casaId': r.casaId,
      'esRecintoComun': r.esRecintoComun,
      'partida': r.partida,
      'partidaId': r.partidaId,
      'trabajadorId': r.trabajadorId,
      'trabajadorNombre': r.trabajadorNombre,
      'montoClp': r.montoClp,
      'esExtra': r.esExtra,
      'descripcion': r.descripcion,
      'fechaRegistro': r.fechaRegistro.toIso8601String(),
      'estadoEntrega': r.estadoEntrega.name,
      'aprobacion': r.aprobacion.name,
      'evidenciaExtra': r.evidenciaExtra?.aJson(),
      'fotoEntrega': r.fotoEntrega?.aJson(),
      'manifiesto': r.manifiesto?.aJson(),
      'fechaEntrega': _iso(r.fechaEntrega),
      'fechaAprobacion': _iso(r.fechaAprobacion),
      'aprobadoPor': r.aprobadoPor,
      'motivoRechazo': r.motivoRechazo,
      'registradoPor': r.registradoPor,
      'historial': r.historial.map((e) => e.toJson()).toList(),
      'cuadrillaId': r.cuadrillaId,
      'reparto': r.reparto.map((e) => e.aJson()).toList(),
    };

RegistroProduccion produccionDesdeJson(Map<String, dynamic> j) =>
    RegistroProduccion(
      id: _txt(j['id']),
      proyectoId: _txt(j['proyectoId']),
      proyectoNombre: _txt(j['proyectoNombre']),
      torre: _txt(j['torre']),
      piso: _txt(j['piso']),
      unidad: _txt(j['unidad']),
      casaId: _opt(j['casaId']),
      esRecintoComun: j['esRecintoComun'] == true,
      partida: _txt(j['partida']),
      partidaId: _opt(j['partidaId']),
      trabajadorId: _txt(j['trabajadorId']),
      trabajadorNombre: _txt(j['trabajadorNombre']),
      montoClp: (j['montoClp'] as num?)?.round() ?? 0,
      esExtra: j['esExtra'] == true,
      descripcion: _opt(j['descripcion']),
      fechaRegistro: fechaDe(j['fechaRegistro']) ?? DateTime.now(),
      estadoEntrega: enumPorNombre(EstadoEntregaProduccion.values,
          j['estadoEntrega'], EstadoEntregaProduccion.pendiente),
      aprobacion: enumPorNombre(AprobacionProduccion.values, j['aprobacion'],
          AprobacionProduccion.sinRevisar),
      evidenciaExtra: AdjuntoProduccion.desdeJson(j['evidenciaExtra']),
      fotoEntrega: AdjuntoProduccion.desdeJson(j['fotoEntrega']),
      manifiesto: AdjuntoProduccion.desdeJson(j['manifiesto']),
      fechaEntrega: fechaDe(j['fechaEntrega']),
      fechaAprobacion: fechaDe(j['fechaAprobacion']),
      aprobadoPor: _opt(j['aprobadoPor']),
      motivoRechazo: _opt(j['motivoRechazo']),
      registradoPor: _opt(j['registradoPor']),
      historial: ((j['historial'] as List?) ?? const [])
          .map(EventoObservacion.desdeJson)
          .whereType<EventoObservacion>()
          .toList(),
      cuadrillaId: _opt(j['cuadrillaId']),
      reparto: ((j['reparto'] as List?) ?? const [])
          .map(RepartoMonto.desdeJson)
          .whereType<RepartoMonto>()
          .toList(),
    );
