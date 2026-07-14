enum EstadoGeneralCasa {
  pendiente,
  enProceso,
  observada,
  terminada,
}

extension EstadoGeneralCasaX on EstadoGeneralCasa {
  String get etiqueta {
    switch (this) {
      case EstadoGeneralCasa.pendiente:
        return 'Pendiente';
      case EstadoGeneralCasa.enProceso:
        return 'En proceso';
      case EstadoGeneralCasa.observada:
        return 'Observada';
      case EstadoGeneralCasa.terminada:
        return 'Terminada';
    }
  }
}

class CasaModel {
  const CasaModel({
    required this.id,
    required this.numero,
    required this.tipo,
    required this.estadoGeneral,
    required this.planoId,
    required this.partidaIds,
    this.proyectoId = 'proyecto-general',
    this.etapaId,
    this.etiquetaUnidad = 'Casa',
    this.nombrePersonalizado,
    this.fechaInicio,
  });

  final String id;
  final String numero;
  final String tipo;
  final EstadoGeneralCasa estadoGeneral;
  final String planoId;
  final List<String> partidaIds;
  final String proyectoId;
  final String? etapaId;
  final String etiquetaUnidad;
  final String? nombrePersonalizado;
  final DateTime? fechaInicio;

  String get nombre {
    final personalizado = nombrePersonalizado?.trim();
    if (personalizado != null && personalizado.isNotEmpty) {
      return personalizado;
    }
    return '$etiquetaUnidad $numero';
  }

  CasaModel copyWith({
    String? id,
    String? numero,
    String? tipo,
    EstadoGeneralCasa? estadoGeneral,
    String? planoId,
    List<String>? partidaIds,
    String? proyectoId,
    Object? etapaId = _valorNoDefinidoCasa,
    String? etiquetaUnidad,
    Object? nombrePersonalizado = _valorNoDefinidoCasa,
    DateTime? fechaInicio,
  }) {
    return CasaModel(
      id: id ?? this.id,
      numero: numero ?? this.numero,
      tipo: tipo ?? this.tipo,
      estadoGeneral: estadoGeneral ?? this.estadoGeneral,
      planoId: planoId ?? this.planoId,
      partidaIds: partidaIds ?? this.partidaIds,
      proyectoId: proyectoId ?? this.proyectoId,
      etapaId:
          etapaId == _valorNoDefinidoCasa ? this.etapaId : etapaId as String?,
      etiquetaUnidad: etiquetaUnidad ?? this.etiquetaUnidad,
      nombrePersonalizado: nombrePersonalizado == _valorNoDefinidoCasa
          ? this.nombrePersonalizado
          : nombrePersonalizado as String?,
      fechaInicio: fechaInicio ?? this.fechaInicio,
    );
  }
}

const Object _valorNoDefinidoCasa = Object();
