enum TipoElementoPlano {
  muro,
  cielo,
  vano,
}

class PuntoPlanoNormalizado {
  const PuntoPlanoNormalizado(this.x, this.y);

  final double x;
  final double y;
}

enum PlanoNivel {
  primerNivel,
  segundoNivel,
}

extension PlanoNivelX on PlanoNivel {
  String get etiqueta {
    switch (this) {
      case PlanoNivel.primerNivel:
        return 'Primer nivel';
      case PlanoNivel.segundoNivel:
        return 'Segundo nivel';
    }
  }
}

class ElementoPlanoModel {
  const ElementoPlanoModel({
    required this.id,
    required this.planoId,
    required this.codigo,
    required this.nombre,
    required this.tipo,
    required this.sector,
    required this.cara,
    required this.nivel,
    required this.left,
    required this.top,
    required this.width,
    required this.height,
    this.partidaIds = const [],
    this.vertices,
    this.etiqueta,
    this.permiteAvance = true,
    this.vertical = false,
  });

  final String id;
  final String planoId;
  final String codigo;
  final String nombre;
  final TipoElementoPlano tipo;
  final String sector;
  final String cara;
  final PlanoNivel nivel;
  final double left;
  final double top;
  final double width;
  final double height;
  final List<String> partidaIds;
  final List<PuntoPlanoNormalizado>? vertices;
  final PuntoPlanoNormalizado? etiqueta;
  final bool permiteAvance;
  final bool vertical;

  bool aplicaAPartida(String partidaId) {
    return partidaIds.isEmpty || partidaIds.contains(partidaId);
  }
}
