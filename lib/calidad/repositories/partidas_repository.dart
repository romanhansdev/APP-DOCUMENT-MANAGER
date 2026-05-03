import '../models/partida_model.dart';

class PartidasRepository {
  PartidasRepository._internal();

  static final PartidasRepository instance = PartidasRepository._internal();

  final List<PartidaCalidadModel> _partidas = const [
    PartidaCalidadModel(
      id: 'yeso',
      codigo: 'YES',
      nombre: 'Yeso',
      descripcion: 'Revisión de yeso base en superficies interiores.',
    ),
    PartidaCalidadModel(
      id: 'huinchas',
      codigo: 'HUI',
      nombre: 'Huinchas',
      descripcion: 'Control de huinchas, encuentros y uniones.',
    ),
    PartidaCalidadModel(
      id: 'pasta',
      codigo: 'PAS',
      nombre: 'Pasta',
      descripcion: 'Aplicación y terminación de pasta en muros y cielos.',
    ),
    PartidaCalidadModel(
      id: 'latex',
      codigo: 'LTX',
      nombre: 'Latex',
      descripcion: 'Control de cobertura y terminación en látex.',
    ),
    PartidaCalidadModel(
      id: 'esmalte',
      codigo: 'ESM',
      nombre: 'Esmalte',
      descripcion: 'Control de esmalte en superficies interiores.',
    ),
    PartidaCalidadModel(
      id: 'esmalte-maderas',
      codigo: 'EMD',
      nombre: 'Esmalte Maderas',
      descripcion:
          'Control de esmalte sobre maderas y terminaciones asociadas.',
    ),
  ];

  List<PartidaCalidadModel> get todas => List.unmodifiable(_partidas);

  PartidaCalidadModel get partidaPorDefecto => _partidas.first;

  PartidaCalidadModel? obtenerPorId(String partidaId) {
    for (final partida in _partidas) {
      if (partida.id == partidaId) {
        return partida;
      }
    }
    return null;
  }
}
