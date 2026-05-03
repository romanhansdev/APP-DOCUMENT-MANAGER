enum EstadoAvanceElemento {
  pendiente,
  enProceso,
  completo,
}

extension EstadoAvanceElementoX on EstadoAvanceElemento {
  String get etiqueta {
    switch (this) {
      case EstadoAvanceElemento.pendiente:
        return 'Pendiente';
      case EstadoAvanceElemento.enProceso:
        return 'En proceso';
      case EstadoAvanceElemento.completo:
        return 'Completo';
    }
  }
}

class AvanceElementoCalidad {
  const AvanceElementoCalidad({
    required this.casaId,
    required this.partidaId,
    required this.elementoPlanoId,
    required this.porcentaje,
    required this.estado,
    required this.fechaActualizacion,
    this.actualizadoPor,
  });

  final String casaId;
  final String partidaId;
  final String elementoPlanoId;
  final int porcentaje;
  final EstadoAvanceElemento estado;
  final DateTime fechaActualizacion;
  final String? actualizadoPor;

  AvanceElementoCalidad copyWith({
    String? casaId,
    String? partidaId,
    String? elementoPlanoId,
    int? porcentaje,
    EstadoAvanceElemento? estado,
    DateTime? fechaActualizacion,
    String? actualizadoPor,
  }) {
    return AvanceElementoCalidad(
      casaId: casaId ?? this.casaId,
      partidaId: partidaId ?? this.partidaId,
      elementoPlanoId: elementoPlanoId ?? this.elementoPlanoId,
      porcentaje: porcentaje ?? this.porcentaje,
      estado: estado ?? this.estado,
      fechaActualizacion: fechaActualizacion ?? this.fechaActualizacion,
      actualizadoPor: actualizadoPor ?? this.actualizadoPor,
    );
  }
}
