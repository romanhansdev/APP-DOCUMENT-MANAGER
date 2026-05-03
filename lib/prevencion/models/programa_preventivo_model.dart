/// Estado operativo de una actividad del programa preventivo.
enum EstadoActividadPreventiva {
  pendiente,
  enProceso,
  terminada,
}

extension EstadoActividadPreventivaX on EstadoActividadPreventiva {
  String get etiqueta {
    switch (this) {
      case EstadoActividadPreventiva.pendiente:
        return 'Pendiente';
      case EstadoActividadPreventiva.enProceso:
        return 'En proceso';
      case EstadoActividadPreventiva.terminada:
        return 'Realizada';
    }
  }
}

/// Frecuencia con la que se programa una actividad dentro del mes.
enum FrecuenciaActividadPreventiva {
  diaria,
  semanal,
  mensual,
  extraordinaria,
}

extension FrecuenciaActividadPreventivaX on FrecuenciaActividadPreventiva {
  String get etiqueta {
    switch (this) {
      case FrecuenciaActividadPreventiva.diaria:
        return 'Diaria';
      case FrecuenciaActividadPreventiva.semanal:
        return 'Semanal';
      case FrecuenciaActividadPreventiva.mensual:
        return 'Mensual';
      case FrecuenciaActividadPreventiva.extraordinaria:
        return 'Extraordinaria';
    }
  }
}

/// Define si una planificación corresponde a una actividad general o a una
/// charla preventiva que debe quedar cargada para un supervisor.
enum TipoActividadPreventiva {
  actividad,
  charlaPlanificada,
}

extension TipoActividadPreventivaX on TipoActividadPreventiva {
  String get etiqueta {
    switch (this) {
      case TipoActividadPreventiva.actividad:
        return 'Actividad preventiva';
      case TipoActividadPreventiva.charlaPlanificada:
        return 'Charla planificada';
    }
  }
}

/// Plantilla temporal que representa una actividad antes de generar
/// todas sus repeticiones dentro del programa mensual.
class ActividadPreventivaPlan {
  final String nombreActividad;
  final String descripcion;
  final DateTime fechaInicio;
  final DateTime fechaFin;
  final String responsable;
  final EstadoActividadPreventiva estado;
  final FrecuenciaActividadPreventiva frecuencia;
  final TipoActividadPreventiva tipo;
  final String? charlaPlantillaId;
  final String? charlaPlantillaTema;
  final String? charlaSector;
  final List<String> supervisorIds;
  final List<String> supervisorNombres;

  const ActividadPreventivaPlan({
    required this.nombreActividad,
    required this.descripcion,
    required this.fechaInicio,
    required this.fechaFin,
    required this.responsable,
    required this.estado,
    required this.frecuencia,
    this.tipo = TipoActividadPreventiva.actividad,
    this.charlaPlantillaId,
    this.charlaPlantillaTema,
    this.charlaSector,
    this.supervisorIds = const [],
    this.supervisorNombres = const [],
  });
}

/// Actividad programada dentro del plan preventivo de la obra.
class ActividadPreventiva {
  final String id;
  final String obraId;
  final String obraNombre;
  final String nombreActividad;
  final String descripcion;
  final DateTime fechaProgramada;
  final String responsable;
  final EstadoActividadPreventiva estado;
  final String registradoPor;
  final FrecuenciaActividadPreventiva? frecuencia;
  final TipoActividadPreventiva? tipo;
  final DateTime? periodoInicio;
  final DateTime? periodoFin;
  final String? programaMensualId;
  final String? programaMensualNombre;
  final int? programaMensualMes;
  final int? programaMensualAno;
  final String? charlaPlantillaId;
  final String? charlaPlantillaTema;
  final String? charlaSector;
  final List<String> supervisorIds;
  final List<String> supervisorNombres;

  ActividadPreventiva({
    required this.id,
    required this.obraId,
    required this.obraNombre,
    required this.nombreActividad,
    required this.descripcion,
    required this.fechaProgramada,
    required this.responsable,
    required this.estado,
    required this.registradoPor,
    this.frecuencia,
    this.tipo,
    this.periodoInicio,
    this.periodoFin,
    this.programaMensualId,
    this.programaMensualNombre,
    this.programaMensualMes,
    this.programaMensualAno,
    this.charlaPlantillaId,
    this.charlaPlantillaTema,
    this.charlaSector,
    this.supervisorIds = const [],
    this.supervisorNombres = const [],
  });

  /// Entrega un valor seguro para compatibilidad con registros viejos
  /// creados antes de incorporar programa mensual y frecuencia.
  FrecuenciaActividadPreventiva get frecuenciaSegura {
    return frecuencia ?? FrecuenciaActividadPreventiva.mensual;
  }

  TipoActividadPreventiva get tipoSeguro {
    return tipo ?? TipoActividadPreventiva.actividad;
  }

  bool get esCharlaPlanificada {
    return tipoSeguro == TipoActividadPreventiva.charlaPlanificada;
  }

  bool get esExtraordinaria {
    return frecuenciaSegura == FrecuenciaActividadPreventiva.extraordinaria;
  }

  DateTime get periodoInicioSeguro {
    return periodoInicio ?? fechaProgramada;
  }

  DateTime get periodoFinSeguro {
    return periodoFin ?? fechaProgramada;
  }

  ActividadPreventiva copyWith({
    String? id,
    String? obraId,
    String? obraNombre,
    String? nombreActividad,
    String? descripcion,
    DateTime? fechaProgramada,
    String? responsable,
    EstadoActividadPreventiva? estado,
    String? registradoPor,
    FrecuenciaActividadPreventiva? frecuencia,
    TipoActividadPreventiva? tipo,
    DateTime? periodoInicio,
    DateTime? periodoFin,
    String? programaMensualId,
    String? programaMensualNombre,
    int? programaMensualMes,
    int? programaMensualAno,
    String? charlaPlantillaId,
    String? charlaPlantillaTema,
    String? charlaSector,
    List<String>? supervisorIds,
    List<String>? supervisorNombres,
  }) {
    return ActividadPreventiva(
      id: id ?? this.id,
      obraId: obraId ?? this.obraId,
      obraNombre: obraNombre ?? this.obraNombre,
      nombreActividad: nombreActividad ?? this.nombreActividad,
      descripcion: descripcion ?? this.descripcion,
      fechaProgramada: fechaProgramada ?? this.fechaProgramada,
      responsable: responsable ?? this.responsable,
      estado: estado ?? this.estado,
      registradoPor: registradoPor ?? this.registradoPor,
      frecuencia: frecuencia ?? this.frecuencia,
      tipo: tipo ?? this.tipo,
      periodoInicio: periodoInicio ?? this.periodoInicio,
      periodoFin: periodoFin ?? this.periodoFin,
      programaMensualId: programaMensualId ?? this.programaMensualId,
      programaMensualNombre:
          programaMensualNombre ?? this.programaMensualNombre,
      programaMensualMes: programaMensualMes ?? this.programaMensualMes,
      programaMensualAno: programaMensualAno ?? this.programaMensualAno,
      charlaPlantillaId: charlaPlantillaId ?? this.charlaPlantillaId,
      charlaPlantillaTema: charlaPlantillaTema ?? this.charlaPlantillaTema,
      charlaSector: charlaSector ?? this.charlaSector,
      supervisorIds: supervisorIds ?? this.supervisorIds,
      supervisorNombres: supervisorNombres ?? this.supervisorNombres,
    );
  }

  String get programaMensualIdSeguro {
    return programaMensualId?.trim().isNotEmpty == true
        ? programaMensualId!
        : 'PM-${fechaProgramada.year}-${fechaProgramada.month.toString().padLeft(2, '0')}-$obraId-legacy';
  }

  String get programaMensualNombreSeguro {
    return programaMensualNombre?.trim().isNotEmpty == true
        ? programaMensualNombre!
        : 'Programa mensual ${_nombreMes(fechaProgramada.month).toLowerCase()} - $obraNombre';
  }

  int get programaMensualMesSeguro {
    return programaMensualMes ?? fechaProgramada.month;
  }

  int get programaMensualAnoSeguro {
    return programaMensualAno ?? fechaProgramada.year;
  }

  String _nombreMes(int mes) {
    const meses = [
      'Enero',
      'Febrero',
      'Marzo',
      'Abril',
      'Mayo',
      'Junio',
      'Julio',
      'Agosto',
      'Septiembre',
      'Octubre',
      'Noviembre',
      'Diciembre',
    ];
    return meses[mes - 1];
  }
}
