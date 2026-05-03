/// Estado de cumplimiento para el checklist de protocolos MINSAL.
enum EstadoProtocoloMinsal {
  pendiente,
  enProceso,
  cumplido,
}

extension EstadoProtocoloMinsalX on EstadoProtocoloMinsal {
  String get etiqueta {
    switch (this) {
      case EstadoProtocoloMinsal.pendiente:
        return 'Pendiente';
      case EstadoProtocoloMinsal.enProceso:
        return 'En proceso';
      case EstadoProtocoloMinsal.cumplido:
        return 'Cumplido';
    }
  }
}

/// Permite distinguir revisiones operativas del día frente a cierres mensuales.
enum PeriodicidadProtocoloMinsal {
  diaria,
  mensual,
}

extension PeriodicidadProtocoloMinsalX on PeriodicidadProtocoloMinsal {
  String get etiqueta {
    switch (this) {
      case PeriodicidadProtocoloMinsal.diaria:
        return 'Diaria';
      case PeriodicidadProtocoloMinsal.mensual:
        return 'Mensual';
    }
  }
}

/// Registro por obra para el seguimiento de protocolos obligatorios.
class ProtocoloMinsalRegistro {
  final String id;
  final String obraId;
  final String obraNombre;
  final String nombre;
  final EstadoProtocoloMinsal estado;
  final String observacion;
  final DateTime fechaRevision;
  final String responsable;
  final String registradoPor;
  final PeriodicidadProtocoloMinsal? periodicidadActual;

  ProtocoloMinsalRegistro({
    required this.id,
    required this.obraId,
    required this.obraNombre,
    required this.nombre,
    required this.estado,
    required this.observacion,
    required this.fechaRevision,
    required this.responsable,
    required this.registradoPor,
    this.periodicidadActual,
  });

  ProtocoloMinsalRegistro copyWith({
    String? id,
    String? obraId,
    String? obraNombre,
    String? nombre,
    EstadoProtocoloMinsal? estado,
    String? observacion,
    DateTime? fechaRevision,
    String? responsable,
    String? registradoPor,
    PeriodicidadProtocoloMinsal? periodicidadActual,
  }) {
    return ProtocoloMinsalRegistro(
      id: id ?? this.id,
      obraId: obraId ?? this.obraId,
      obraNombre: obraNombre ?? this.obraNombre,
      nombre: nombre ?? this.nombre,
      estado: estado ?? this.estado,
      observacion: observacion ?? this.observacion,
      fechaRevision: fechaRevision ?? this.fechaRevision,
      responsable: responsable ?? this.responsable,
      registradoPor: registradoPor ?? this.registradoPor,
      periodicidadActual: periodicidadActual ?? this.periodicidadActual,
    );
  }

  PeriodicidadProtocoloMinsal get periodicidadSegura {
    return periodicidadActual ?? PeriodicidadProtocoloMinsal.mensual;
  }
}

/// Historial en memoria para dejar trazabilidad diaria y mensual.
class HistorialProtocoloMinsalRegistro {
  final String id;
  final String protocoloId;
  final String obraId;
  final String obraNombre;
  final String nombre;
  final EstadoProtocoloMinsal estado;
  final String observacion;
  final DateTime fechaRevision;
  final String responsable;
  final String registradoPor;
  final PeriodicidadProtocoloMinsal periodicidad;

  HistorialProtocoloMinsalRegistro({
    required this.id,
    required this.protocoloId,
    required this.obraId,
    required this.obraNombre,
    required this.nombre,
    required this.estado,
    required this.observacion,
    required this.fechaRevision,
    required this.responsable,
    required this.registradoPor,
    required this.periodicidad,
  });
}
