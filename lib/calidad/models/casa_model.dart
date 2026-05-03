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
  });

  final String id;
  final String numero;
  final String tipo;
  final EstadoGeneralCasa estadoGeneral;
  final String planoId;
  final List<String> partidaIds;

  String get nombre => 'Casa $numero';

  CasaModel copyWith({
    String? id,
    String? numero,
    String? tipo,
    EstadoGeneralCasa? estadoGeneral,
    String? planoId,
    List<String>? partidaIds,
  }) {
    return CasaModel(
      id: id ?? this.id,
      numero: numero ?? this.numero,
      tipo: tipo ?? this.tipo,
      estadoGeneral: estadoGeneral ?? this.estadoGeneral,
      planoId: planoId ?? this.planoId,
      partidaIds: partidaIds ?? this.partidaIds,
    );
  }
}
