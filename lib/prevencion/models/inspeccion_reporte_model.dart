enum TipoInspeccion {
  rutina,
  cierreDiario,
  extraordinaria,
  incidente,
}

extension TipoInspeccionX on TipoInspeccion {
  String get etiqueta {
    switch (this) {
      case TipoInspeccion.rutina:
        return 'Rutina';
      case TipoInspeccion.cierreDiario:
        return 'Cierre diario';
      case TipoInspeccion.extraordinaria:
        return 'Extraordinaria';
      case TipoInspeccion.incidente:
        return 'Incidente';
    }
  }
}

enum ResultadoInspeccion {
  conforme,
  conObservaciones,
  critica,
}

extension ResultadoInspeccionX on ResultadoInspeccion {
  String get etiqueta {
    switch (this) {
      case ResultadoInspeccion.conforme:
        return 'Conforme';
      case ResultadoInspeccion.conObservaciones:
        return 'Con observaciones';
      case ResultadoInspeccion.critica:
        return 'Crítica';
    }
  }
}

enum EstadoInspeccion {
  abierta,
  enSeguimiento,
  cerrada,
}

extension EstadoInspeccionX on EstadoInspeccion {
  String get etiqueta {
    switch (this) {
      case EstadoInspeccion.abierta:
        return 'Abierta';
      case EstadoInspeccion.enSeguimiento:
        return 'En seguimiento';
      case EstadoInspeccion.cerrada:
        return 'Cerrada';
    }
  }
}

class ItemChecklistInspeccion {
  final String titulo;
  final bool cumplido;

  ItemChecklistInspeccion({
    required this.titulo,
    required this.cumplido,
  });
}

class InspeccionReporte {
  final String id;
  final String obraId;
  final String obraNombre;
  final String registradoPor;
  final String inspector;
  final String sector;
  final TipoInspeccion tipo;
  final ResultadoInspeccion resultado;
  final String descripcionGeneral;
  final String accionesInmediatas;
  final String comentario;
  final List<ItemChecklistInspeccion> checklist;
  final List<String> fotoPaths;
  final DateTime fecha;
  String comentarioCierre;
  List<String> evidenciaCierrePaths;
  String? cerradoPor;
  DateTime? fechaCierre;
  EstadoInspeccion estado;

  InspeccionReporte({
    required this.id,
    required this.obraId,
    required this.obraNombre,
    required this.registradoPor,
    required this.inspector,
    required this.sector,
    required this.tipo,
    required this.resultado,
    required this.descripcionGeneral,
    required this.accionesInmediatas,
    this.comentario = '',
    required this.checklist,
    this.fotoPaths = const [],
    required this.fecha,
    this.comentarioCierre = '',
    this.evidenciaCierrePaths = const [],
    this.cerradoPor,
    this.fechaCierre,
    this.estado = EstadoInspeccion.abierta,
  });
}
