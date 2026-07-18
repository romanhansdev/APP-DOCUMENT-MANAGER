class FuenteReferenciaCharla {
  final String titulo;
  final String entidad;
  final String url;

  const FuenteReferenciaCharla({
    required this.titulo,
    required this.entidad,
    required this.url,
  });
}

class PlantillaCharlaSeguridad {
  final String id;
  final String categoria;
  final String tema;
  final String contexto;
  final String objetivo;
  final String acuerdos;
  final List<String> riesgosClaves;
  final List<String> trabajosOperacion;
  final List<String> recursosUtilizados;
  final List<String> medidasPrevencion;
  final List<String> referenciasNormativas;
  final List<FuenteReferenciaCharla> fuentes;

  const PlantillaCharlaSeguridad({
    required this.id,
    required this.categoria,
    required this.tema,
    required this.contexto,
    required this.objetivo,
    required this.acuerdos,
    this.riesgosClaves = const [],
    this.trabajosOperacion = const [],
    this.recursosUtilizados = const [],
    this.medidasPrevencion = const [],
    this.referenciasNormativas = const [],
    this.fuentes = const [],
  });
}
