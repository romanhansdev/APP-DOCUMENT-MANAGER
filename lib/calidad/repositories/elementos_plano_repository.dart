import '../models/elemento_plano_model.dart';

class ElementosPlanoRepository {
  ElementosPlanoRepository._internal();

  static final ElementosPlanoRepository instance =
      ElementosPlanoRepository._internal();

  static const List<String> _partidasMurosBase = [
    'yeso',
    'huinchas',
    'pasta',
    'latex',
    'esmalte',
  ];

  final List<ElementoPlanoModel> _elementos = [
    // Primer nivel - Cocina
    _poligono(
      id: 'co-m1',
      codigo: 'CO-M1',
      nombre: 'Muro norte cocina',
      tipo: TipoElementoPlano.muro,
      sector: 'Cocina',
      cara: 'Norte',
      nivel: PlanoNivel.primerNivel,
      vertices: const [
        PuntoPlanoNormalizado(0.094, 0.188),
        PuntoPlanoNormalizado(0.306, 0.188),
        PuntoPlanoNormalizado(0.306, 0.200),
        PuntoPlanoNormalizado(0.094, 0.200),
      ],
      etiqueta: const PuntoPlanoNormalizado(0.200, 0.194),
    ),
    _poligono(
      id: 'co-m2',
      codigo: 'CO-M2',
      nombre: 'Muro poniente cocina',
      tipo: TipoElementoPlano.muro,
      sector: 'Cocina',
      cara: 'Poniente',
      nivel: PlanoNivel.primerNivel,
      vertices: const [
        PuntoPlanoNormalizado(0.094, 0.188),
        PuntoPlanoNormalizado(0.108, 0.188),
        PuntoPlanoNormalizado(0.108, 0.440),
        PuntoPlanoNormalizado(0.094, 0.440),
      ],
      etiqueta: const PuntoPlanoNormalizado(0.101, 0.314),
      vertical: true,
    ),
    _poligono(
      id: 'co-m3',
      codigo: 'CO-M3',
      nombre: 'Muro sur cocina',
      tipo: TipoElementoPlano.muro,
      sector: 'Cocina',
      cara: 'Sur',
      nivel: PlanoNivel.primerNivel,
      vertices: const [
        PuntoPlanoNormalizado(0.094, 0.427),
        PuntoPlanoNormalizado(0.258, 0.427),
        PuntoPlanoNormalizado(0.258, 0.439),
        PuntoPlanoNormalizado(0.094, 0.439),
      ],
      etiqueta: const PuntoPlanoNormalizado(0.176, 0.433),
    ),
    _poligono(
      id: 'co-m4',
      codigo: 'CO-M4',
      nombre: 'Muro oriente cocina',
      tipo: TipoElementoPlano.muro,
      sector: 'Cocina',
      cara: 'Oriente',
      nivel: PlanoNivel.primerNivel,
      vertices: const [
        PuntoPlanoNormalizado(0.292, 0.248),
        PuntoPlanoNormalizado(0.306, 0.248),
        PuntoPlanoNormalizado(0.306, 0.439),
        PuntoPlanoNormalizado(0.292, 0.439),
      ],
      etiqueta: const PuntoPlanoNormalizado(0.299, 0.343),
      vertical: true,
    ),

    // Primer nivel - Living comedor
    _poligono(
      id: 'li-m1',
      codigo: 'LI-M1',
      nombre: 'Muro norte living comedor',
      tipo: TipoElementoPlano.muro,
      sector: 'Living comedor',
      cara: 'Norte',
      nivel: PlanoNivel.primerNivel,
      vertices: const [
        PuntoPlanoNormalizado(0.436, 0.188),
        PuntoPlanoNormalizado(0.760, 0.188),
        PuntoPlanoNormalizado(0.760, 0.200),
        PuntoPlanoNormalizado(0.436, 0.200),
      ],
      etiqueta: const PuntoPlanoNormalizado(0.598, 0.194),
    ),
    _poligono(
      id: 'li-m2',
      codigo: 'LI-M2',
      nombre: 'Muro oriente living comedor',
      tipo: TipoElementoPlano.muro,
      sector: 'Living comedor',
      cara: 'Oriente',
      nivel: PlanoNivel.primerNivel,
      vertices: const [
        PuntoPlanoNormalizado(0.748, 0.188),
        PuntoPlanoNormalizado(0.761, 0.188),
        PuntoPlanoNormalizado(0.761, 0.661),
        PuntoPlanoNormalizado(0.748, 0.661),
      ],
      etiqueta: const PuntoPlanoNormalizado(0.755, 0.424),
      vertical: true,
    ),
    _poligono(
      id: 'li-m3',
      codigo: 'LI-M3',
      nombre: 'Muro sur living comedor',
      tipo: TipoElementoPlano.muro,
      sector: 'Living comedor',
      cara: 'Sur',
      nivel: PlanoNivel.primerNivel,
      vertices: const [
        PuntoPlanoNormalizado(0.600, 0.649),
        PuntoPlanoNormalizado(0.760, 0.649),
        PuntoPlanoNormalizado(0.760, 0.661),
        PuntoPlanoNormalizado(0.600, 0.661),
      ],
      etiqueta: const PuntoPlanoNormalizado(0.680, 0.655),
    ),
    _poligono(
      id: 'li-m4',
      codigo: 'LI-M4',
      nombre: 'Muro poniente living comedor',
      tipo: TipoElementoPlano.muro,
      sector: 'Living comedor',
      cara: 'Poniente',
      nivel: PlanoNivel.primerNivel,
      vertices: const [
        PuntoPlanoNormalizado(0.436, 0.518),
        PuntoPlanoNormalizado(0.449, 0.518),
        PuntoPlanoNormalizado(0.449, 0.661),
        PuntoPlanoNormalizado(0.436, 0.661),
      ],
      etiqueta: const PuntoPlanoNormalizado(0.443, 0.589),
      vertical: true,
    ),

    // Primer nivel - Acceso y escalera
    _poligono(
      id: 'ac-m1',
      codigo: 'AC-M1',
      nombre: 'Muro poniente acceso',
      tipo: TipoElementoPlano.muro,
      sector: 'Acceso',
      cara: 'Poniente',
      nivel: PlanoNivel.primerNivel,
      vertices: const [
        PuntoPlanoNormalizado(0.306, 0.521),
        PuntoPlanoNormalizado(0.319, 0.521),
        PuntoPlanoNormalizado(0.319, 0.764),
        PuntoPlanoNormalizado(0.306, 0.764),
      ],
      etiqueta: const PuntoPlanoNormalizado(0.313, 0.642),
      vertical: true,
    ),
    _poligono(
      id: 'ac-m2',
      codigo: 'AC-M2',
      nombre: 'Muro sur acceso',
      tipo: TipoElementoPlano.muro,
      sector: 'Acceso',
      cara: 'Sur',
      nivel: PlanoNivel.primerNivel,
      vertices: const [
        PuntoPlanoNormalizado(0.306, 0.752),
        PuntoPlanoNormalizado(0.476, 0.752),
        PuntoPlanoNormalizado(0.476, 0.764),
        PuntoPlanoNormalizado(0.306, 0.764),
      ],
      etiqueta: const PuntoPlanoNormalizado(0.391, 0.758),
    ),
    _poligono(
      id: 'ac-m3',
      codigo: 'AC-M3',
      nombre: 'Muro norte acceso',
      tipo: TipoElementoPlano.muro,
      sector: 'Acceso',
      cara: 'Norte',
      nivel: PlanoNivel.primerNivel,
      vertices: const [
        PuntoPlanoNormalizado(0.456, 0.516),
        PuntoPlanoNormalizado(0.604, 0.516),
        PuntoPlanoNormalizado(0.604, 0.528),
        PuntoPlanoNormalizado(0.456, 0.528),
      ],
      etiqueta: const PuntoPlanoNormalizado(0.530, 0.522),
    ),
    _poligono(
      id: 'ac-m4',
      codigo: 'AC-M4',
      nombre: 'Muro oriente acceso',
      tipo: TipoElementoPlano.muro,
      sector: 'Acceso',
      cara: 'Oriente',
      nivel: PlanoNivel.primerNivel,
      vertices: const [
        PuntoPlanoNormalizado(0.591, 0.516),
        PuntoPlanoNormalizado(0.604, 0.516),
        PuntoPlanoNormalizado(0.604, 0.683),
        PuntoPlanoNormalizado(0.591, 0.683),
      ],
      etiqueta: const PuntoPlanoNormalizado(0.598, 0.600),
      vertical: true,
    ),

    // Primer nivel - Bano visitas
    _poligono(
      id: 'bv-m1',
      codigo: 'BV-M1',
      nombre: 'Muro norte bano visitas',
      tipo: TipoElementoPlano.muro,
      sector: 'Bano visitas',
      cara: 'Norte',
      nivel: PlanoNivel.primerNivel,
      vertices: const [
        PuntoPlanoNormalizado(0.458, 0.576),
        PuntoPlanoNormalizado(0.552, 0.576),
        PuntoPlanoNormalizado(0.552, 0.588),
        PuntoPlanoNormalizado(0.458, 0.588),
      ],
      etiqueta: const PuntoPlanoNormalizado(0.505, 0.582),
    ),
    _poligono(
      id: 'bv-m2',
      codigo: 'BV-M2',
      nombre: 'Muro poniente bano visitas',
      tipo: TipoElementoPlano.muro,
      sector: 'Bano visitas',
      cara: 'Poniente',
      nivel: PlanoNivel.primerNivel,
      vertices: const [
        PuntoPlanoNormalizado(0.458, 0.576),
        PuntoPlanoNormalizado(0.471, 0.576),
        PuntoPlanoNormalizado(0.471, 0.701),
        PuntoPlanoNormalizado(0.458, 0.701),
      ],
      etiqueta: const PuntoPlanoNormalizado(0.465, 0.638),
      vertical: true,
    ),

    // Primer nivel - Dormitorio principal
    _poligono(
      id: 'dp-m1',
      codigo: 'DP-M1',
      nombre: 'Muro norte dormitorio principal',
      tipo: TipoElementoPlano.muro,
      sector: 'Dormitorio principal',
      cara: 'Norte',
      nivel: PlanoNivel.primerNivel,
      vertices: const [
        PuntoPlanoNormalizado(0.582, 0.188),
        PuntoPlanoNormalizado(0.759, 0.188),
        PuntoPlanoNormalizado(0.759, 0.200),
        PuntoPlanoNormalizado(0.582, 0.200),
      ],
      etiqueta: const PuntoPlanoNormalizado(0.671, 0.194),
    ),
    _poligono(
      id: 'dp-m2',
      codigo: 'DP-M2',
      nombre: 'Muro poniente dormitorio principal superior',
      tipo: TipoElementoPlano.muro,
      sector: 'Dormitorio principal',
      cara: 'Poniente',
      nivel: PlanoNivel.primerNivel,
      vertices: const [
        PuntoPlanoNormalizado(0.582, 0.188),
        PuntoPlanoNormalizado(0.595, 0.188),
        PuntoPlanoNormalizado(0.595, 0.448),
        PuntoPlanoNormalizado(0.582, 0.448),
      ],
      etiqueta: const PuntoPlanoNormalizado(0.588, 0.318),
      vertical: true,
    ),
    _poligono(
      id: 'dp-m3',
      codigo: 'DP-M3',
      nombre: 'Muro poniente dormitorio principal inferior',
      tipo: TipoElementoPlano.muro,
      sector: 'Dormitorio principal',
      cara: 'Poniente interior',
      nivel: PlanoNivel.primerNivel,
      vertices: const [
        PuntoPlanoNormalizado(0.582, 0.520),
        PuntoPlanoNormalizado(0.595, 0.520),
        PuntoPlanoNormalizado(0.595, 0.650),
        PuntoPlanoNormalizado(0.582, 0.650),
      ],
      etiqueta: const PuntoPlanoNormalizado(0.588, 0.585),
      vertical: true,
    ),
    _poligono(
      id: 'dp-m4',
      codigo: 'DP-M4',
      nombre: 'Muro oriente dormitorio principal',
      tipo: TipoElementoPlano.muro,
      sector: 'Dormitorio principal',
      cara: 'Oriente',
      nivel: PlanoNivel.primerNivel,
      vertices: const [
        PuntoPlanoNormalizado(0.748, 0.188),
        PuntoPlanoNormalizado(0.761, 0.188),
        PuntoPlanoNormalizado(0.761, 0.649),
        PuntoPlanoNormalizado(0.748, 0.649),
      ],
      etiqueta: const PuntoPlanoNormalizado(0.755, 0.418),
      vertical: true,
    ),
    _poligono(
      id: 'dp-m5',
      codigo: 'DP-M5',
      nombre: 'Muro sur dormitorio principal',
      tipo: TipoElementoPlano.muro,
      sector: 'Dormitorio principal',
      cara: 'Sur',
      nivel: PlanoNivel.primerNivel,
      vertices: const [
        PuntoPlanoNormalizado(0.582, 0.638),
        PuntoPlanoNormalizado(0.748, 0.638),
        PuntoPlanoNormalizado(0.748, 0.650),
        PuntoPlanoNormalizado(0.582, 0.650),
      ],
      etiqueta: const PuntoPlanoNormalizado(0.665, 0.644),
    ),

    // Primer nivel - Bano principal
    _poligono(
      id: 'bp-m1',
      codigo: 'BP-M1',
      nombre: 'Muro sur bano principal',
      tipo: TipoElementoPlano.muro,
      sector: 'Bano principal',
      cara: 'Sur',
      nivel: PlanoNivel.primerNivel,
      vertices: const [
        PuntoPlanoNormalizado(0.660, 0.752),
        PuntoPlanoNormalizado(0.864, 0.752),
        PuntoPlanoNormalizado(0.864, 0.764),
        PuntoPlanoNormalizado(0.660, 0.764),
      ],
      etiqueta: const PuntoPlanoNormalizado(0.762, 0.758),
    ),
    _poligono(
      id: 'bp-m2',
      codigo: 'BP-M2',
      nombre: 'Muro oriente bano principal',
      tipo: TipoElementoPlano.muro,
      sector: 'Bano principal',
      cara: 'Oriente',
      nivel: PlanoNivel.primerNivel,
      vertices: const [
        PuntoPlanoNormalizado(0.851, 0.608),
        PuntoPlanoNormalizado(0.864, 0.608),
        PuntoPlanoNormalizado(0.864, 0.764),
        PuntoPlanoNormalizado(0.851, 0.764),
      ],
      etiqueta: const PuntoPlanoNormalizado(0.858, 0.686),
      vertical: true,
    ),

    // Segundo nivel - Terraza y sala estar
    _poligono(
      id: 'te-m1',
      codigo: 'TE-M1',
      nombre: 'Muro norte terraza',
      tipo: TipoElementoPlano.muro,
      sector: 'Terraza',
      cara: 'Norte',
      nivel: PlanoNivel.segundoNivel,
      vertices: const [
        PuntoPlanoNormalizado(0.146, 0.113),
        PuntoPlanoNormalizado(0.463, 0.113),
        PuntoPlanoNormalizado(0.463, 0.125),
        PuntoPlanoNormalizado(0.146, 0.125),
      ],
      etiqueta: const PuntoPlanoNormalizado(0.304, 0.119),
    ),
    _poligono(
      id: 'se-m1',
      codigo: 'SE-M1',
      nombre: 'Muro poniente sala estar',
      tipo: TipoElementoPlano.muro,
      sector: 'Sala estar',
      cara: 'Poniente',
      nivel: PlanoNivel.segundoNivel,
      vertices: const [
        PuntoPlanoNormalizado(0.146, 0.112),
        PuntoPlanoNormalizado(0.159, 0.112),
        PuntoPlanoNormalizado(0.159, 0.888),
        PuntoPlanoNormalizado(0.146, 0.888),
      ],
      etiqueta: const PuntoPlanoNormalizado(0.152, 0.500),
      vertical: true,
    ),
    _poligono(
      id: 'se-m2',
      codigo: 'SE-M2',
      nombre: 'Muro sur sala estar',
      tipo: TipoElementoPlano.muro,
      sector: 'Sala estar',
      cara: 'Sur',
      nivel: PlanoNivel.segundoNivel,
      vertices: const [
        PuntoPlanoNormalizado(0.146, 0.520),
        PuntoPlanoNormalizado(0.340, 0.520),
        PuntoPlanoNormalizado(0.340, 0.532),
        PuntoPlanoNormalizado(0.146, 0.532),
      ],
      etiqueta: const PuntoPlanoNormalizado(0.243, 0.526),
    ),
    _poligono(
      id: 'se-m3',
      codigo: 'SE-M3',
      nombre: 'Muro oriente sala estar',
      tipo: TipoElementoPlano.muro,
      sector: 'Sala estar',
      cara: 'Oriente',
      nivel: PlanoNivel.segundoNivel,
      vertices: const [
        PuntoPlanoNormalizado(0.386, 0.248),
        PuntoPlanoNormalizado(0.399, 0.248),
        PuntoPlanoNormalizado(0.399, 0.533),
        PuntoPlanoNormalizado(0.386, 0.533),
      ],
      etiqueta: const PuntoPlanoNormalizado(0.392, 0.390),
      vertical: true,
    ),

    // Segundo nivel - Bano
    _poligono(
      id: 'b1-m1',
      codigo: 'B1-M1',
      nombre: 'Muro poniente bano',
      tipo: TipoElementoPlano.muro,
      sector: 'Bano 1',
      cara: 'Poniente',
      nivel: PlanoNivel.segundoNivel,
      vertices: const [
        PuntoPlanoNormalizado(0.146, 0.356),
        PuntoPlanoNormalizado(0.159, 0.356),
        PuntoPlanoNormalizado(0.159, 0.533),
        PuntoPlanoNormalizado(0.146, 0.533),
      ],
      etiqueta: const PuntoPlanoNormalizado(0.152, 0.444),
      vertical: true,
    ),
    _poligono(
      id: 'b1-m2',
      codigo: 'B1-M2',
      nombre: 'Muro sur bano',
      tipo: TipoElementoPlano.muro,
      sector: 'Bano 1',
      cara: 'Sur',
      nivel: PlanoNivel.segundoNivel,
      vertices: const [
        PuntoPlanoNormalizado(0.146, 0.520),
        PuntoPlanoNormalizado(0.270, 0.520),
        PuntoPlanoNormalizado(0.270, 0.532),
        PuntoPlanoNormalizado(0.146, 0.532),
      ],
      etiqueta: const PuntoPlanoNormalizado(0.208, 0.526),
    ),
    _poligono(
      id: 'b1-m3',
      codigo: 'B1-M3',
      nombre: 'Muro oriente bano',
      tipo: TipoElementoPlano.muro,
      sector: 'Bano 1',
      cara: 'Oriente',
      nivel: PlanoNivel.segundoNivel,
      vertices: const [
        PuntoPlanoNormalizado(0.258, 0.356),
        PuntoPlanoNormalizado(0.271, 0.356),
        PuntoPlanoNormalizado(0.271, 0.533),
        PuntoPlanoNormalizado(0.258, 0.533),
      ],
      etiqueta: const PuntoPlanoNormalizado(0.264, 0.444),
      vertical: true,
    ),

    // Segundo nivel - Distribucion y escalera
    _poligono(
      id: 'di-m1',
      codigo: 'DI-M1',
      nombre: 'Muro norte distribucion',
      tipo: TipoElementoPlano.muro,
      sector: 'Distribucion',
      cara: 'Norte',
      nivel: PlanoNivel.segundoNivel,
      vertices: const [
        PuntoPlanoNormalizado(0.271, 0.216),
        PuntoPlanoNormalizado(0.531, 0.216),
        PuntoPlanoNormalizado(0.531, 0.228),
        PuntoPlanoNormalizado(0.271, 0.228),
      ],
      etiqueta: const PuntoPlanoNormalizado(0.401, 0.222),
    ),
    _poligono(
      id: 'es-m1',
      codigo: 'ES-M1',
      nombre: 'Muro poniente escalera',
      tipo: TipoElementoPlano.muro,
      sector: 'Escalera',
      cara: 'Poniente',
      nivel: PlanoNivel.segundoNivel,
      vertices: const [
        PuntoPlanoNormalizado(0.520, 0.219),
        PuntoPlanoNormalizado(0.533, 0.219),
        PuntoPlanoNormalizado(0.533, 0.889),
        PuntoPlanoNormalizado(0.520, 0.889),
      ],
      etiqueta: const PuntoPlanoNormalizado(0.526, 0.554),
      vertical: true,
    ),

    // Segundo nivel - Dormitorio 1
    _poligono(
      id: 'd1-m1',
      codigo: 'D1-M1',
      nombre: 'Muro sur dormitorio 1',
      tipo: TipoElementoPlano.muro,
      sector: 'Dormitorio 1',
      cara: 'Sur',
      nivel: PlanoNivel.segundoNivel,
      vertices: const [
        PuntoPlanoNormalizado(0.146, 0.888),
        PuntoPlanoNormalizado(0.386, 0.888),
        PuntoPlanoNormalizado(0.386, 0.900),
        PuntoPlanoNormalizado(0.146, 0.900),
      ],
      etiqueta: const PuntoPlanoNormalizado(0.266, 0.894),
    ),
    _poligono(
      id: 'd1-m2',
      codigo: 'D1-M2',
      nombre: 'Muro oriente dormitorio 1',
      tipo: TipoElementoPlano.muro,
      sector: 'Dormitorio 1',
      cara: 'Oriente',
      nivel: PlanoNivel.segundoNivel,
      vertices: const [
        PuntoPlanoNormalizado(0.386, 0.603),
        PuntoPlanoNormalizado(0.399, 0.603),
        PuntoPlanoNormalizado(0.399, 0.900),
        PuntoPlanoNormalizado(0.386, 0.900),
      ],
      etiqueta: const PuntoPlanoNormalizado(0.392, 0.752),
      vertical: true,
    ),

    // Segundo nivel - Dormitorio 2
    _poligono(
      id: 'd2-m1',
      codigo: 'D2-M1',
      nombre: 'Muro poniente dormitorio 2',
      tipo: TipoElementoPlano.muro,
      sector: 'Dormitorio 2',
      cara: 'Poniente',
      nivel: PlanoNivel.segundoNivel,
      vertices: const [
        PuntoPlanoNormalizado(0.386, 0.603),
        PuntoPlanoNormalizado(0.399, 0.603),
        PuntoPlanoNormalizado(0.399, 0.900),
        PuntoPlanoNormalizado(0.386, 0.900),
      ],
      etiqueta: const PuntoPlanoNormalizado(0.392, 0.752),
      vertical: true,
    ),
    _poligono(
      id: 'd2-m2',
      codigo: 'D2-M2',
      nombre: 'Muro sur dormitorio 2',
      tipo: TipoElementoPlano.muro,
      sector: 'Dormitorio 2',
      cara: 'Sur',
      nivel: PlanoNivel.segundoNivel,
      vertices: const [
        PuntoPlanoNormalizado(0.399, 0.888),
        PuntoPlanoNormalizado(0.595, 0.888),
        PuntoPlanoNormalizado(0.595, 0.900),
        PuntoPlanoNormalizado(0.399, 0.900),
      ],
      etiqueta: const PuntoPlanoNormalizado(0.497, 0.894),
    ),
    _poligono(
      id: 'd2-m3',
      codigo: 'D2-M3',
      nombre: 'Muro oriente dormitorio 2',
      tipo: TipoElementoPlano.muro,
      sector: 'Dormitorio 2',
      cara: 'Oriente',
      nivel: PlanoNivel.segundoNivel,
      vertices: const [
        PuntoPlanoNormalizado(0.582, 0.603),
        PuntoPlanoNormalizado(0.595, 0.603),
        PuntoPlanoNormalizado(0.595, 0.900),
        PuntoPlanoNormalizado(0.582, 0.900),
      ],
      etiqueta: const PuntoPlanoNormalizado(0.588, 0.752),
      vertical: true,
    ),
  ];

  List<ElementoPlanoModel> obtenerPorPlano(String planoId) {
    return _elementos.where((elemento) => elemento.planoId == planoId).toList();
  }

  List<ElementoPlanoModel> obtenerPorPlanoYNivel(
    String planoId,
    PlanoNivel nivel,
  ) {
    return _elementos
        .where(
          (elemento) => elemento.planoId == planoId && elemento.nivel == nivel,
        )
        .toList();
  }

  ElementoPlanoModel? obtenerPorId(String elementoId) {
    for (final elemento in _elementos) {
      if (elemento.id == elementoId) {
        return elemento;
      }
    }
    return null;
  }

  static ElementoPlanoModel _poligono({
    required String id,
    required String codigo,
    required String nombre,
    required TipoElementoPlano tipo,
    required String sector,
    required String cara,
    required PlanoNivel nivel,
    required List<PuntoPlanoNormalizado> vertices,
    List<String> partidaIds = _partidasMurosBase,
    PuntoPlanoNormalizado? etiqueta,
    bool vertical = false,
  }) {
    var minX = vertices.first.x;
    var minY = vertices.first.y;
    var maxX = vertices.first.x;
    var maxY = vertices.first.y;

    for (final punto in vertices.skip(1)) {
      if (punto.x < minX) minX = punto.x;
      if (punto.y < minY) minY = punto.y;
      if (punto.x > maxX) maxX = punto.x;
      if (punto.y > maxY) maxY = punto.y;
    }

    return ElementoPlanoModel(
      id: id,
      planoId: 'plano-tipo-a',
      codigo: codigo,
      nombre: nombre,
      tipo: tipo,
      sector: sector,
      cara: cara,
      nivel: nivel,
      left: minX,
      top: minY,
      width: maxX - minX,
      height: maxY - minY,
      partidaIds: partidaIds,
      vertices: vertices,
      etiqueta: etiqueta,
      vertical: vertical,
    );
  }
}
