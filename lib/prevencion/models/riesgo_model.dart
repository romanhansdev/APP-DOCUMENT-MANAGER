enum NivelRiesgo {
  bajo,
  medio,
  alto,
  critico,
}

extension NivelRiesgoX on NivelRiesgo {
  String get etiqueta {
    switch (this) {
      case NivelRiesgo.bajo:
        return 'Bajo';
      case NivelRiesgo.medio:
        return 'Medio';
      case NivelRiesgo.alto:
        return 'Alto';
      case NivelRiesgo.critico:
        return 'Crítico';
    }
  }
}

enum EstadoRiesgo {
  pendiente,
  enRevision,
  controlado,
}

extension EstadoRiesgoX on EstadoRiesgo {
  String get etiqueta {
    switch (this) {
      case EstadoRiesgo.pendiente:
        return 'Pendiente';
      case EstadoRiesgo.enRevision:
        return 'No levantado';
      case EstadoRiesgo.controlado:
        return 'Levantado';
    }
  }
}

class Riesgo {
  final String id;
  final String obraId;
  final String obraNombre;
  final String registradoPor;
  final String area;
  final String ubicacion;
  final String descripcion;
  final String comentario;
  final NivelRiesgo nivel;
  final String responsable;
  final String accionInmediata;
  final DateTime fecha;
  final List<String> fotoPaths;
  String planAccion;
  String comentarioAccion;
  String accionDefinidaPor;
  String? usuarioComunicadoId;
  String usuarioComunicadoNombre;
  String usuarioComunicadoRol;
  DateTime? fechaAccionTomada;
  String? responsableLevantamientoId;
  String responsableLevantamientoNombre;
  String responsableLevantamientoRol;
  DateTime? fechaAsignacionLevantamiento;
  String comentarioLevantamiento;
  DateTime? fechaLevantamiento;
  List<String> evidenciaLevantamientoPaths;
  EstadoRiesgo estado;

  /// Un registro no se borra: se anula con motivo y queda en el historial.
  DateTime? anuladoEn;
  String? motivoAnulacion;
  String? anuladoPor;

  bool get anulado => anuladoEn != null;

  Riesgo({
    required this.id,
    required this.obraId,
    required this.obraNombre,
    required this.registradoPor,
    required this.area,
    required this.ubicacion,
    required this.descripcion,
    this.comentario = '',
    required this.nivel,
    required this.responsable,
    required this.accionInmediata,
    required this.fecha,
    this.fotoPaths = const [],
    this.planAccion = '',
    this.comentarioAccion = '',
    this.accionDefinidaPor = '',
    this.usuarioComunicadoId,
    this.usuarioComunicadoNombre = '',
    this.usuarioComunicadoRol = '',
    this.fechaAccionTomada,
    this.responsableLevantamientoId,
    this.responsableLevantamientoNombre = '',
    this.responsableLevantamientoRol = '',
    this.fechaAsignacionLevantamiento,
    this.comentarioLevantamiento = '',
    this.fechaLevantamiento,
    this.evidenciaLevantamientoPaths = const [],
    this.estado = EstadoRiesgo.pendiente,
    this.anuladoEn,
    this.motivoAnulacion,
    this.anuladoPor,
  });

  bool get tienePlanAccion =>
      planAccion.trim().isNotEmpty ||
      comentarioAccion.trim().isNotEmpty ||
      usuarioComunicadoNombre.trim().isNotEmpty ||
      responsableLevantamientoNombre.trim().isNotEmpty ||
      fechaAccionTomada != null ||
      fechaAsignacionLevantamiento != null;
}
