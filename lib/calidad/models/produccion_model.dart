import 'observacion_model.dart' show EventoObservacion;

/// Estado de la entrega de una partida ejecutada.
enum EstadoEntregaProduccion { pendiente, enProceso, entregado }

/// Aprobación de calidad. Es un paso aparte de la entrega: se entrega con foto y
/// manifiesto, y después calidad aprueba o rechaza.
enum AprobacionProduccion { sinRevisar, aprobado, rechazado }

extension EstadoEntregaProduccionX on EstadoEntregaProduccion {
  String get etiqueta => switch (this) {
        EstadoEntregaProduccion.pendiente => 'Pendiente',
        EstadoEntregaProduccion.enProceso => 'En proceso',
        EstadoEntregaProduccion.entregado => 'Entregado',
      };
}

extension AprobacionProduccionX on AprobacionProduccion {
  String get etiqueta => switch (this) {
        AprobacionProduccion.sinRevisar => 'Por aprobar',
        AprobacionProduccion.aprobado => 'Aprobado',
        AprobacionProduccion.rechazado => 'Rechazado',
      };
}

/// Foto o documento adjunto (copia en el teléfono, en memoria en web, id en el servidor).
class AdjuntoProduccion {
  const AdjuntoProduccion({this.path, this.base64, this.archivoId, this.fecha});

  final String? path;
  final String? base64;
  final String? archivoId;
  final DateTime? fecha;

  bool get vacio =>
      (path ?? '').isEmpty &&
      (base64 ?? '').isEmpty &&
      (archivoId ?? '').isEmpty;

  /// En el servidor viaja solo la referencia (la foto va como archivo aparte).
  Map<String, dynamic> aJson() =>
      {'path': path, 'archivoId': archivoId, 'fecha': fecha?.toIso8601String()};

  static AdjuntoProduccion? desdeJson(Object? j) {
    if (j is! Map) return null;
    final a = AdjuntoProduccion(
      path: j['path']?.toString(),
      archivoId: j['archivoId']?.toString(),
      fecha: DateTime.tryParse((j['fecha'] ?? '').toString())?.toLocal(),
    );
    return a.vacio ? null : a;
  }
}

/// Parte del monto de una partida que corresponde a un trabajador (en %).
class RepartoMonto {
  const RepartoMonto(
      {required this.trabajadorId,
      required this.trabajadorNombre,
      required this.porcentaje});
  final String trabajadorId;
  final String trabajadorNombre;
  final int porcentaje;

  Map<String, dynamic> aJson() => {
        'trabajadorId': trabajadorId,
        'trabajadorNombre': trabajadorNombre,
        'porcentaje': porcentaje
      };

  static RepartoMonto? desdeJson(Object? j) {
    if (j is! Map) return null;
    final id = (j['trabajadorId'] ?? '').toString();
    if (id.isEmpty) return null;
    return RepartoMonto(
      trabajadorId: id,
      trabajadorNombre: (j['trabajadorNombre'] ?? '').toString(),
      porcentaje: (j['porcentaje'] as num?)?.round() ?? 0,
    );
  }
}

/// 02 · Registro de avance y producción: una partida ejecutada por un trabajador en una
/// unidad (departamento o casa) o en un recinto común, con su monto en CLP.
class RegistroProduccion {
  const RegistroProduccion({
    required this.id,
    required this.proyectoId,
    required this.proyectoNombre,
    required this.unidad,
    required this.partida,
    required this.trabajadorId,
    required this.trabajadorNombre,
    required this.montoClp,
    required this.fechaRegistro,
    this.torre = '',
    this.piso = '',
    this.casaId,
    this.esRecintoComun = false,
    this.partidaId,
    this.esExtra = false,
    this.descripcion,
    this.estadoEntrega = EstadoEntregaProduccion.pendiente,
    this.aprobacion = AprobacionProduccion.sinRevisar,
    this.evidenciaExtra,
    this.fotoEntrega,
    this.manifiesto,
    this.fechaEntrega,
    this.fechaAprobacion,
    this.aprobadoPor,
    this.motivoRechazo,
    this.registradoPor,
    this.historial = const [],
    this.cuadrillaId,
    this.reparto = const [],
  });

  final String id;
  final String proyectoId;
  final String proyectoNombre;
  final String torre;
  final String piso;

  /// Casa o departamento (por ejemplo "C-201") o nombre del recinto común ("Hall P3").
  final String unidad;
  final String? casaId;
  final bool esRecintoComun;
  final String partida;
  final String? partidaId;
  final String trabajadorId;
  final String trabajadorNombre;
  final int montoClp;

  /// false = contractual (viene del PACK o del contrato); true = trabajo extra.
  final bool esExtra;
  final String? descripcion;
  final DateTime fechaRegistro;
  final EstadoEntregaProduccion estadoEntrega;
  final AprobacionProduccion aprobacion;
  final AdjuntoProduccion? evidenciaExtra;
  final AdjuntoProduccion? fotoEntrega;
  final AdjuntoProduccion? manifiesto;
  final DateTime? fechaEntrega;
  final DateTime? fechaAprobacion;
  final String? aprobadoPor;
  final String? motivoRechazo;
  final String? registradoPor;
  final List<EventoObservacion> historial;

  /// Cuadrilla que ejecutó la partida (opcional).
  final String? cuadrillaId;

  /// Reparto del monto entre trabajadores. Vacío = 100% para [trabajadorId].
  final List<RepartoMonto> reparto;

  /// Monto que corresponde a cada trabajador. El último absorbe el redondeo,
  /// así la suma siempre es [montoClp].
  List<({String trabajadorId, String nombre, int porcentaje, int monto})>
      get montosPorTrabajador {
    if (reparto.isEmpty) {
      return [
        (
          trabajadorId: trabajadorId,
          nombre: trabajadorNombre,
          porcentaje: 100,
          monto: montoClp
        )
      ];
    }
    final out =
        <({String trabajadorId, String nombre, int porcentaje, int monto})>[];
    var asignado = 0;
    for (var i = 0; i < reparto.length; i++) {
      final r = reparto[i];
      final m = i == reparto.length - 1
          ? montoClp - asignado
          : (montoClp * r.porcentaje / 100).round();
      asignado += m;
      out.add((
        trabajadorId: r.trabajadorId,
        nombre: r.trabajadorNombre,
        porcentaje: r.porcentaje,
        monto: m
      ));
    }
    return out;
  }

  int get porcentajeRepartido =>
      reparto.isEmpty ? 100 : reparto.fold(0, (s, r) => s + r.porcentaje);

  /// 0 pendiente, 1 en proceso, 2 entregado.
  int get pasoEntrega => estadoEntrega.index;

  bool get entregado => estadoEntrega == EstadoEntregaProduccion.entregado;
  bool get porAprobar =>
      entregado && aprobacion == AprobacionProduccion.sinRevisar;

  static const Object _nd = Object();

  RegistroProduccion copyWith({
    String? proyectoId,
    String? proyectoNombre,
    String? torre,
    String? piso,
    String? unidad,
    Object? casaId = _nd,
    bool? esRecintoComun,
    String? partida,
    Object? partidaId = _nd,
    String? trabajadorId,
    String? trabajadorNombre,
    int? montoClp,
    bool? esExtra,
    Object? descripcion = _nd,
    EstadoEntregaProduccion? estadoEntrega,
    AprobacionProduccion? aprobacion,
    Object? evidenciaExtra = _nd,
    Object? fotoEntrega = _nd,
    Object? manifiesto = _nd,
    Object? fechaEntrega = _nd,
    Object? fechaAprobacion = _nd,
    Object? aprobadoPor = _nd,
    Object? motivoRechazo = _nd,
    List<EventoObservacion>? historial,
    Object? cuadrillaId = _nd,
    List<RepartoMonto>? reparto,
  }) {
    T? v<T>(Object? n, T? a) => identical(n, _nd) ? a : n as T?;
    return RegistroProduccion(
      id: id,
      proyectoId: proyectoId ?? this.proyectoId,
      proyectoNombre: proyectoNombre ?? this.proyectoNombre,
      torre: torre ?? this.torre,
      piso: piso ?? this.piso,
      unidad: unidad ?? this.unidad,
      casaId: v<String>(casaId, this.casaId),
      esRecintoComun: esRecintoComun ?? this.esRecintoComun,
      partida: partida ?? this.partida,
      partidaId: v<String>(partidaId, this.partidaId),
      trabajadorId: trabajadorId ?? this.trabajadorId,
      trabajadorNombre: trabajadorNombre ?? this.trabajadorNombre,
      montoClp: montoClp ?? this.montoClp,
      esExtra: esExtra ?? this.esExtra,
      descripcion: v<String>(descripcion, this.descripcion),
      fechaRegistro: fechaRegistro,
      estadoEntrega: estadoEntrega ?? this.estadoEntrega,
      aprobacion: aprobacion ?? this.aprobacion,
      evidenciaExtra: v<AdjuntoProduccion>(evidenciaExtra, this.evidenciaExtra),
      fotoEntrega: v<AdjuntoProduccion>(fotoEntrega, this.fotoEntrega),
      manifiesto: v<AdjuntoProduccion>(manifiesto, this.manifiesto),
      fechaEntrega: v<DateTime>(fechaEntrega, this.fechaEntrega),
      fechaAprobacion: v<DateTime>(fechaAprobacion, this.fechaAprobacion),
      aprobadoPor: v<String>(aprobadoPor, this.aprobadoPor),
      motivoRechazo: v<String>(motivoRechazo, this.motivoRechazo),
      registradoPor: registradoPor,
      historial: historial ?? this.historial,
      cuadrillaId: v<String>(cuadrillaId, this.cuadrillaId),
      reparto: reparto ?? this.reparto,
    );
  }
}
