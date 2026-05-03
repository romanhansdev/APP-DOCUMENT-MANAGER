/// Estados simples para seguir el avance del AST dentro de la obra.
enum EstadoAst {
  pendiente,
  enProceso,
  cerrado,
}

extension EstadoAstX on EstadoAst {
  String get etiqueta {
    switch (this) {
      case EstadoAst.pendiente:
        return 'Pendiente';
      case EstadoAst.enProceso:
        return 'En proceso';
      case EstadoAst.cerrado:
        return 'Cerrado';
    }
  }
}

/// Modelo base del Análisis Seguro de Trabajo.
class AstRegistro {
  final String id;
  final String obraId;
  final String obraNombre;
  final String nombreTarea;
  final String descripcion;
  final String riesgosIdentificados;
  final String medidasControl;
  final String responsable;
  final DateTime fecha;
  final EstadoAst estado;
  final String registradoPor;
  final String? responsableMedidasSeguridad;
  final DateTime? fechaCierre;
  final String? observacionCierre;
  final String? cerradoPor;

  AstRegistro({
    required this.id,
    required this.obraId,
    required this.obraNombre,
    required this.nombreTarea,
    required this.descripcion,
    required this.riesgosIdentificados,
    required this.medidasControl,
    required this.responsable,
    required this.fecha,
    required this.estado,
    required this.registradoPor,
    this.responsableMedidasSeguridad,
    this.fechaCierre,
    this.observacionCierre,
    this.cerradoPor,
  });

  AstRegistro copyWith({
    String? id,
    String? obraId,
    String? obraNombre,
    String? nombreTarea,
    String? descripcion,
    String? riesgosIdentificados,
    String? medidasControl,
    String? responsable,
    DateTime? fecha,
    EstadoAst? estado,
    String? registradoPor,
    String? responsableMedidasSeguridad,
    DateTime? fechaCierre,
    String? observacionCierre,
    String? cerradoPor,
  }) {
    return AstRegistro(
      id: id ?? this.id,
      obraId: obraId ?? this.obraId,
      obraNombre: obraNombre ?? this.obraNombre,
      nombreTarea: nombreTarea ?? this.nombreTarea,
      descripcion: descripcion ?? this.descripcion,
      riesgosIdentificados: riesgosIdentificados ?? this.riesgosIdentificados,
      medidasControl: medidasControl ?? this.medidasControl,
      responsable: responsable ?? this.responsable,
      fecha: fecha ?? this.fecha,
      estado: estado ?? this.estado,
      registradoPor: registradoPor ?? this.registradoPor,
      responsableMedidasSeguridad:
          responsableMedidasSeguridad ?? this.responsableMedidasSeguridad,
      fechaCierre: fechaCierre ?? this.fechaCierre,
      observacionCierre: observacionCierre ?? this.observacionCierre,
      cerradoPor: cerradoPor ?? this.cerradoPor,
    );
  }

  String get responsableMedidasSeguridadSeguro {
    return responsableMedidasSeguridad?.trim().isNotEmpty == true
        ? responsableMedidasSeguridad!
        : responsable;
  }

  bool get tieneCierreFormal {
    return fechaCierre != null || observacionCierre?.trim().isNotEmpty == true;
  }
}
