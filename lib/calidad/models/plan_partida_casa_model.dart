enum EstadoPlanPartidaCasa {
  pendiente,
  enProceso,
  observada,
  terminada,
}

extension EstadoPlanPartidaCasaX on EstadoPlanPartidaCasa {
  String get etiqueta {
    switch (this) {
      case EstadoPlanPartidaCasa.pendiente:
        return 'Pendiente';
      case EstadoPlanPartidaCasa.enProceso:
        return 'En proceso';
      case EstadoPlanPartidaCasa.observada:
        return 'Observada';
      case EstadoPlanPartidaCasa.terminada:
        return 'Terminada';
    }
  }
}

class TareaDiariaPartidaModel {
  const TareaDiariaPartidaModel({
    required this.id,
    required this.descripcion,
    required this.fecha,
    this.fechaTermino,
    this.completada = false,
  });

  final String id;
  final String descripcion;
  final DateTime fecha;
  final DateTime? fechaTermino;
  final bool completada;

  TareaDiariaPartidaModel copyWith({
    String? id,
    String? descripcion,
    DateTime? fecha,
    DateTime? fechaTermino,
    bool? completada,
  }) {
    return TareaDiariaPartidaModel(
      id: id ?? this.id,
      descripcion: descripcion ?? this.descripcion,
      fecha: fecha ?? this.fecha,
      fechaTermino: fechaTermino ?? this.fechaTermino,
      completada: completada ?? this.completada,
    );
  }
}

class PlanPartidaCasaModel {
  const PlanPartidaCasaModel({
    required this.casaId,
    required this.partidaId,
    required this.orden,
    this.fechaInicio,
    this.fechaTermino,
    this.responsable,
    this.responsableUsuarioId,
    this.estado = EstadoPlanPartidaCasa.pendiente,
    this.tareasDiarias = const [],
  });

  final String casaId;
  final String partidaId;
  final int orden;
  final DateTime? fechaInicio;
  final DateTime? fechaTermino;
  final String? responsable;
  final String? responsableUsuarioId;
  final EstadoPlanPartidaCasa estado;
  final List<TareaDiariaPartidaModel> tareasDiarias;

  double get porcentajeTareas {
    if (estado == EstadoPlanPartidaCasa.terminada) {
      return 100;
    }
    if (tareasDiarias.isEmpty) {
      return 0;
    }
    final completadas = tareasDiarias.where((tarea) => tarea.completada).length;
    return (completadas / tareasDiarias.length) * 100;
  }

  PlanPartidaCasaModel copyWith({
    String? casaId,
    String? partidaId,
    int? orden,
    DateTime? fechaInicio,
    DateTime? fechaTermino,
    String? responsable,
    String? responsableUsuarioId,
    EstadoPlanPartidaCasa? estado,
    List<TareaDiariaPartidaModel>? tareasDiarias,
  }) {
    return PlanPartidaCasaModel(
      casaId: casaId ?? this.casaId,
      partidaId: partidaId ?? this.partidaId,
      orden: orden ?? this.orden,
      fechaInicio: fechaInicio ?? this.fechaInicio,
      fechaTermino: fechaTermino ?? this.fechaTermino,
      responsable: responsable ?? this.responsable,
      responsableUsuarioId: responsableUsuarioId ?? this.responsableUsuarioId,
      estado: estado ?? this.estado,
      tareasDiarias: tareasDiarias ?? this.tareasDiarias,
    );
  }
}
