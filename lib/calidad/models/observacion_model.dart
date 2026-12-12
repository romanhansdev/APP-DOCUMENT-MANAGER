enum EstadoObservacion {
  pendiente,
  enProceso,
  levantada,
}

const Object _valorNoDefinidoObservacion = Object();

extension EstadoObservacionX on EstadoObservacion {
  String get etiqueta {
    switch (this) {
      case EstadoObservacion.pendiente:
        return 'Pendiente';
      case EstadoObservacion.enProceso:
        return 'En proceso';
      case EstadoObservacion.levantada:
        return 'Levantada';
    }
  }
}

/// Un paso del ciclo de la observación (registro, asignación, levantamiento, aprobación).
class EventoObservacion {
  const EventoObservacion(
      {required this.fecha, required this.texto, this.autor});

  final DateTime fecha;
  final String texto;
  final String? autor;

  Map<String, dynamic> toJson() =>
      {'fecha': fecha.toIso8601String(), 'texto': texto, 'autor': autor};

  static EventoObservacion? desdeJson(Object? j) {
    if (j is! Map) return null;
    final f = DateTime.tryParse((j['fecha'] ?? '').toString());
    if (f == null) return null;
    return EventoObservacion(
        fecha: f,
        texto: (j['texto'] ?? '').toString(),
        autor: j['autor']?.toString());
  }
}

class ObservacionCalidad {
  const ObservacionCalidad({
    required this.id,
    required this.casaId,
    required this.casaNombre,
    required this.partidaId,
    required this.partidaNombre,
    required this.elementoPlanoId,
    required this.elementoCodigo,
    required this.sector,
    required this.cara,
    required this.nivelEtiqueta,
    required this.descripcion,
    required this.fechaCreacion,
    this.espacioId,
    this.espacioNombre,
    this.fotoPath,
    this.fotoBase64,
    this.senalizacionX,
    this.senalizacionY,
    this.creadaPor,
    this.estado = EstadoObservacion.pendiente,
    this.fechaLevantamiento,
    this.evidenciaLevantamientoPath,
    this.evidenciaLevantamientoBase64,
    this.fotoArchivoId,
    this.evidenciaArchivoId,
    this.responsableId,
    this.responsableNombre,
    this.fechaAprobacion,
    this.aprobadaPor,
    this.historial = const [],
  });

  final String id;
  final String casaId;
  final String casaNombre;
  final String partidaId;
  final String partidaNombre;
  final String elementoPlanoId;
  final String elementoCodigo;
  final String sector;
  final String cara;
  final String nivelEtiqueta;
  final String? espacioId;
  final String? espacioNombre;
  final String descripcion;
  final String? fotoPath;
  final String? fotoBase64;
  final double? senalizacionX;
  final double? senalizacionY;
  final String? creadaPor;
  final DateTime fechaCreacion;
  final EstadoObservacion estado;
  final DateTime? fechaLevantamiento;
  final String? evidenciaLevantamientoPath;

  /// Foto del levantamiento en memoria (web, donde no hay archivos locales).
  final String? evidenciaLevantamientoBase64;

  /// Id de la foto original y de la del levantamiento en el servidor (`/cumplimiento/archivos`).
  final String? fotoArchivoId;
  final String? evidenciaArchivoId;

  /// Trabajador de RR.HH. a cargo de corregir.
  final String? responsableId;
  final String? responsableNombre;

  /// Aprobación de calidad, aparte del estado: una observación levantada queda
  /// "por aprobar" hasta que alguien la aprueba o la rechaza.
  final DateTime? fechaAprobacion;
  final String? aprobadaPor;

  final List<EventoObservacion> historial;

  bool get aprobada => fechaAprobacion != null;
  bool get porAprobar => estado == EstadoObservacion.levantada && !aprobada;
  bool get tieneEvidenciaLevantamiento =>
      (evidenciaLevantamientoPath ?? '').trim().isNotEmpty ||
      (evidenciaLevantamientoBase64 ?? '').trim().isNotEmpty ||
      (evidenciaArchivoId ?? '').trim().isNotEmpty;

  ObservacionCalidad copyWith({
    String? id,
    String? casaId,
    String? casaNombre,
    String? partidaId,
    String? partidaNombre,
    String? elementoPlanoId,
    String? elementoCodigo,
    String? sector,
    String? cara,
    String? nivelEtiqueta,
    Object? espacioId = _valorNoDefinidoObservacion,
    Object? espacioNombre = _valorNoDefinidoObservacion,
    String? descripcion,
    Object? fotoPath = _valorNoDefinidoObservacion,
    Object? fotoBase64 = _valorNoDefinidoObservacion,
    Object? senalizacionX = _valorNoDefinidoObservacion,
    Object? senalizacionY = _valorNoDefinidoObservacion,
    Object? creadaPor = _valorNoDefinidoObservacion,
    DateTime? fechaCreacion,
    EstadoObservacion? estado,
    Object? fechaLevantamiento = _valorNoDefinidoObservacion,
    Object? evidenciaLevantamientoPath = _valorNoDefinidoObservacion,
    Object? evidenciaLevantamientoBase64 = _valorNoDefinidoObservacion,
    Object? fotoArchivoId = _valorNoDefinidoObservacion,
    Object? evidenciaArchivoId = _valorNoDefinidoObservacion,
    Object? responsableId = _valorNoDefinidoObservacion,
    Object? responsableNombre = _valorNoDefinidoObservacion,
    Object? fechaAprobacion = _valorNoDefinidoObservacion,
    Object? aprobadaPor = _valorNoDefinidoObservacion,
    List<EventoObservacion>? historial,
  }) {
    T? v<T>(Object? nuevo, T? actual) =>
        nuevo == _valorNoDefinidoObservacion ? actual : nuevo as T?;
    return ObservacionCalidad(
      id: id ?? this.id,
      casaId: casaId ?? this.casaId,
      casaNombre: casaNombre ?? this.casaNombre,
      partidaId: partidaId ?? this.partidaId,
      partidaNombre: partidaNombre ?? this.partidaNombre,
      elementoPlanoId: elementoPlanoId ?? this.elementoPlanoId,
      elementoCodigo: elementoCodigo ?? this.elementoCodigo,
      sector: sector ?? this.sector,
      cara: cara ?? this.cara,
      nivelEtiqueta: nivelEtiqueta ?? this.nivelEtiqueta,
      espacioId: espacioId == _valorNoDefinidoObservacion
          ? this.espacioId
          : espacioId as String?,
      espacioNombre: espacioNombre == _valorNoDefinidoObservacion
          ? this.espacioNombre
          : espacioNombre as String?,
      descripcion: descripcion ?? this.descripcion,
      fotoPath: fotoPath == _valorNoDefinidoObservacion
          ? this.fotoPath
          : fotoPath as String?,
      fotoBase64: fotoBase64 == _valorNoDefinidoObservacion
          ? this.fotoBase64
          : fotoBase64 as String?,
      senalizacionX: senalizacionX == _valorNoDefinidoObservacion
          ? this.senalizacionX
          : senalizacionX as double?,
      senalizacionY: senalizacionY == _valorNoDefinidoObservacion
          ? this.senalizacionY
          : senalizacionY as double?,
      creadaPor: creadaPor == _valorNoDefinidoObservacion
          ? this.creadaPor
          : creadaPor as String?,
      fechaCreacion: fechaCreacion ?? this.fechaCreacion,
      estado: estado ?? this.estado,
      fechaLevantamiento: fechaLevantamiento == _valorNoDefinidoObservacion
          ? this.fechaLevantamiento
          : fechaLevantamiento as DateTime?,
      evidenciaLevantamientoPath:
          evidenciaLevantamientoPath == _valorNoDefinidoObservacion
              ? this.evidenciaLevantamientoPath
              : evidenciaLevantamientoPath as String?,
      evidenciaLevantamientoBase64: v<String>(
          evidenciaLevantamientoBase64, this.evidenciaLevantamientoBase64),
      fotoArchivoId: v<String>(fotoArchivoId, this.fotoArchivoId),
      evidenciaArchivoId:
          v<String>(evidenciaArchivoId, this.evidenciaArchivoId),
      responsableId: v<String>(responsableId, this.responsableId),
      responsableNombre: v<String>(responsableNombre, this.responsableNombre),
      fechaAprobacion: v<DateTime>(fechaAprobacion, this.fechaAprobacion),
      aprobadaPor: v<String>(aprobadaPor, this.aprobadaPor),
      historial: historial ?? this.historial,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'casaId': casaId,
      'casaNombre': casaNombre,
      'partidaId': partidaId,
      'partidaNombre': partidaNombre,
      'elementoPlanoId': elementoPlanoId,
      'elementoCodigo': elementoCodigo,
      'sector': sector,
      'cara': cara,
      'nivelEtiqueta': nivelEtiqueta,
      'espacioId': espacioId,
      'espacioNombre': espacioNombre,
      'descripcion': descripcion,
      'fotoPath': fotoPath,
      'fotoBase64': fotoBase64,
      'senalizacionX': senalizacionX,
      'senalizacionY': senalizacionY,
      'creadaPor': creadaPor,
      'fechaCreacion': fechaCreacion.toIso8601String(),
      'estado': estado.index,
      'fechaLevantamiento': fechaLevantamiento?.toIso8601String(),
      'evidenciaLevantamientoPath': evidenciaLevantamientoPath,
      'evidenciaLevantamientoBase64': evidenciaLevantamientoBase64,
      'fotoArchivoId': fotoArchivoId,
      'evidenciaArchivoId': evidenciaArchivoId,
      'responsableId': responsableId,
      'responsableNombre': responsableNombre,
      'fechaAprobacion': fechaAprobacion?.toIso8601String(),
      'aprobadaPor': aprobadaPor,
      'historial': historial.map((e) => e.toJson()).toList(),
    };
  }

  factory ObservacionCalidad.fromMap(Map map) {
    return ObservacionCalidad(
      id: map['id'],
      casaId: map['casaId'],
      casaNombre: map['casaNombre'],
      partidaId: map['partidaId'],
      partidaNombre: map['partidaNombre'],
      elementoPlanoId: map['elementoPlanoId'],
      elementoCodigo: map['elementoCodigo'],
      sector: map['sector'],
      cara: map['cara'],
      nivelEtiqueta: map['nivelEtiqueta'],
      espacioId: map['espacioId'],
      espacioNombre: map['espacioNombre'],
      descripcion: map['descripcion'],
      fotoPath: map['fotoPath'],
      fotoBase64: map['fotoBase64'],
      senalizacionX: (map['senalizacionX'] as num?)?.toDouble(),
      senalizacionY: (map['senalizacionY'] as num?)?.toDouble(),
      creadaPor: map['creadaPor'],
      fechaCreacion: DateTime.parse(map['fechaCreacion']),
      estado: EstadoObservacion.values[map['estado']],
      fechaLevantamiento: map['fechaLevantamiento'] == null
          ? null
          : DateTime.parse(map['fechaLevantamiento']),
      evidenciaLevantamientoPath: map['evidenciaLevantamientoPath'],
      evidenciaLevantamientoBase64: map['evidenciaLevantamientoBase64'],
      fotoArchivoId: map['fotoArchivoId'],
      evidenciaArchivoId: map['evidenciaArchivoId'],
      responsableId: map['responsableId'],
      responsableNombre: map['responsableNombre'],
      fechaAprobacion:
          DateTime.tryParse((map['fechaAprobacion'] ?? '').toString()),
      aprobadaPor: map['aprobadaPor'],
      historial: ((map['historial'] as List?) ?? const [])
          .map(EventoObservacion.desdeJson)
          .whereType<EventoObservacion>()
          .toList(),
    );
  }
}
