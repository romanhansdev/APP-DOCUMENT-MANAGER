import 'package:flutter/foundation.dart';
import '../models/partida_model.dart';
import '../../core/remoto/repositorio_sincronizado.dart';
import '../sync/calidad_json.dart';

class PartidasRepository extends ChangeNotifier with RepositorioSincronizado {
  PartidasRepository._internal() {
    sincronizarColeccion(ColeccionSync<PartidaCalidadModel>(
      modulo: 'calidad',
      entidad: 'partidas',
      elementos: () => _partidas,
      id: (e) => e.id,
      aJson: partidaAJson,
      desdeJson: partidaDesdeJson,
      poner: (id, e) => ponerEnLista(_partidas, id, e, (e) => e.id),
      quitar: (id) => _partidas.removeWhere((e) => ((e) => e.id)(e) == id),
      vaciar: _partidas.clear,
    ));
  }

  static final PartidasRepository instance = PartidasRepository._internal();

  final List<PartidaCalidadModel> _partidas = [
    const PartidaCalidadModel(
      id: 'yeso',
      codigo: 'YES',
      nombre: 'Yeso',
      descripcion: 'Revisión de yeso base en superficies interiores.',
    ),
    const PartidaCalidadModel(
      id: 'huinchas',
      codigo: 'HUI',
      nombre: 'Huinchas',
      descripcion: 'Control de huinchas, encuentros y uniones.',
    ),
    const PartidaCalidadModel(
      id: 'pasta',
      codigo: 'PAS',
      nombre: 'Pasta',
      descripcion: 'Aplicación y terminación de pasta en muros y cielos.',
    ),
    const PartidaCalidadModel(
      id: 'pasta-muro',
      codigo: 'PMU',
      nombre: 'Pasta muro',
      descripcion: 'Pasta muro con secuencia de trabajo por casa.',
    ),
    const PartidaCalidadModel(
      id: 'latex',
      codigo: 'LTX',
      nombre: 'Latex',
      descripcion: 'Control de cobertura y terminación en látex.',
    ),
    const PartidaCalidadModel(
      id: 'aparejo-latex-cielo-muro',
      codigo: 'ALC',
      nombre: 'Aparejo látex cielo y muro',
      descripcion: 'Primeras manos de aparejo látex en cielo y muros.',
    ),
    const PartidaCalidadModel(
      id: 'esmalte',
      codigo: 'ESM',
      nombre: 'Esmalte',
      descripcion: 'Control de esmalte en superficies interiores.',
    ),
    const PartidaCalidadModel(
      id: 'esmalte-cielo-muros',
      codigo: 'ECM',
      nombre: 'Esmalte cielo y muros',
      descripcion: 'Esmalte interior en cielo y muros por casa.',
    ),
    const PartidaCalidadModel(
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

  PartidaCalidadModel crearPartida({
    required String nombre,
    required String descripcion,
  }) {
    final nombreLimpio = nombre.trim();
    final descripcionLimpia = descripcion.trim();
    final baseId = _slug(nombreLimpio);
    final id = _generarIdUnico(baseId.isEmpty ? 'partida' : baseId);
    final partida = PartidaCalidadModel(
      id: id,
      codigo: _generarCodigo(nombreLimpio),
      nombre: nombreLimpio,
      descripcion: descripcionLimpia,
    );
    _partidas.add(partida);
    notifyListeners();
    return partida;
  }

  bool actualizarPartida({
    required String partidaId,
    required String nombre,
    required String descripcion,
  }) {
    final index = _partidas.indexWhere((partida) => partida.id == partidaId);
    if (index < 0) {
      return false;
    }

    final actual = _partidas[index];
    _partidas[index] = actual.copyWith(
      codigo: _generarCodigo(nombre.trim()),
      nombre: nombre.trim(),
      descripcion: descripcion.trim(),
    );
    notifyListeners();
    return true;
  }

  bool eliminarPorId(String partidaId) {
    final index = _partidas.indexWhere((partida) => partida.id == partidaId);
    if (index < 0) {
      return false;
    }
    _partidas.removeAt(index);
    notifyListeners();
    return true;
  }

  String _generarIdUnico(String baseId) {
    var candidato = baseId;
    var sufijo = 2;
    while (_partidas.any((partida) => partida.id == candidato)) {
      candidato = '$baseId-$sufijo';
      sufijo++;
    }
    return candidato;
  }

  String _generarCodigo(String nombre) {
    final letras = nombre
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9 ]'), '')
        .split(' ')
        .where((segmento) => segmento.isNotEmpty)
        .toList();

    if (letras.isEmpty) {
      return 'PAR';
    }

    if (letras.length == 1) {
      final palabra = letras.first;
      final limite = palabra.length < 3 ? palabra.length : 3;
      return palabra.substring(0, limite);
    }

    final iniciales = letras.map((palabra) => palabra[0]).join();
    final limite = iniciales.length < 3 ? iniciales.length : 3;
    return iniciales.substring(0, limite);
  }

  String _slug(String valor) {
    final slug = valor
        .toLowerCase()
        .trim()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return slug;
  }
}
