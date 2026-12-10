import 'package:flutter/foundation.dart';

import '../models/casa_model.dart';
import '../../core/remoto/repositorio_sincronizado.dart';
import '../sync/calidad_json.dart';

class CasasRepository extends ChangeNotifier with RepositorioSincronizado {
  CasasRepository._internal() {
    sincronizarColeccion(ColeccionSync<CasaModel>(
      modulo: 'calidad',
      entidad: 'casas',
      elementos: () => _casas,
      id: (e) => e.id,
      aJson: casaAJson,
      desdeJson: casaDesdeJson,
      poner: (id, e) => ponerEnLista(_casas, id, e, (e) => e.id),
      quitar: (id) => _casas.removeWhere((e) => ((e) => e.id)(e) == id),
      vaciar: _casas.clear,
    ));
  }

  static final CasasRepository instance = CasasRepository._internal();

  final List<CasaModel> _casas = [
    CasaModel(
      id: 'casa-071',
      numero: '71',
      tipo: 'Tipo A',
      estadoGeneral: EstadoGeneralCasa.enProceso,
      planoId: 'plano-tipo-a',
      proyectoId: 'proyecto-pullmahue',
      etapaId: 'etapa-pullmahue-1',
      fechaInicio: DateTime(2026, 4, 28),
      partidaIds: [
        'yeso',
        'huinchas',
        'pasta',
        'pasta-muro',
        'latex',
        'aparejo-latex-cielo-muro',
        'esmalte',
        'esmalte-cielo-muros',
        'esmalte-maderas',
      ],
    ),
    CasaModel(
      id: 'casa-073',
      numero: '73',
      tipo: 'Tipo A',
      estadoGeneral: EstadoGeneralCasa.observada,
      planoId: 'plano-tipo-a',
      proyectoId: 'proyecto-pullmahue',
      etapaId: 'etapa-pullmahue-1',
      fechaInicio: DateTime(2026, 5, 2),
      partidaIds: [
        'yeso',
        'huinchas',
        'pasta',
        'pasta-muro',
        'latex',
        'aparejo-latex-cielo-muro',
        'esmalte',
        'esmalte-cielo-muros',
        'esmalte-maderas',
      ],
    ),
    CasaModel(
      id: 'casa-075',
      numero: '75',
      tipo: 'Tipo B',
      estadoGeneral: EstadoGeneralCasa.pendiente,
      planoId: 'plano-tipo-a',
      proyectoId: 'proyecto-pullmahue',
      etapaId: 'etapa-pullmahue-1',
      fechaInicio: DateTime(2026, 5, 5),
      partidaIds: [
        'yeso',
        'huinchas',
        'pasta',
        'pasta-muro',
        'latex',
        'aparejo-latex-cielo-muro',
        'esmalte',
        'esmalte-cielo-muros',
        'esmalte-maderas',
      ],
    ),
  ];

  List<CasaModel> get todas => List.unmodifiable(_casas);

  List<CasaModel> obtenerPorProyecto(String proyectoId) {
    return _casas.where((casa) => casa.proyectoId == proyectoId).toList();
  }

  List<CasaModel> obtenerPorProyectoYEtapa({
    required String proyectoId,
    required String etapaId,
  }) {
    return _casas
        .where(
          (casa) => casa.proyectoId == proyectoId && casa.etapaId == etapaId,
        )
        .toList();
  }

  CasaModel? obtenerPorId(String casaId) {
    for (final casa in _casas) {
      if (casa.id == casaId) {
        return casa;
      }
    }
    return null;
  }

  bool renombrarUnidad({
    required String casaId,
    required String nombre,
  }) {
    final nombreLimpio = nombre.trim();
    if (nombreLimpio.isEmpty) {
      return false;
    }

    for (var i = 0; i < _casas.length; i++) {
      final casa = _casas[i];
      if (casa.id != casaId) {
        continue;
      }
      _casas[i] = casa.copyWith(nombrePersonalizado: nombreLimpio);
      notifyListeners();
      return true;
    }
    return false;
  }

  CasaModel agregarUnidad({
    required String proyectoId,
    String? etapaId,
    required String etiquetaUnidad,
    required String numero,
    required String tipo,
    EstadoGeneralCasa estadoGeneral = EstadoGeneralCasa.pendiente,
    String planoId = 'plano-tipo-a',
    List<String>? partidaIds,
    DateTime? fechaInicio,
  }) {
    final unidad = CasaModel(
      id: 'unidad-${DateTime.now().millisecondsSinceEpoch}',
      numero: numero.trim(),
      tipo: tipo.trim(),
      estadoGeneral: estadoGeneral,
      planoId: planoId,
      proyectoId: proyectoId,
      etapaId: etapaId,
      partidaIds: partidaIds ?? const [],
      etiquetaUnidad: etiquetaUnidad.trim(),
      fechaInicio: fechaInicio,
    );
    _casas.add(unidad);
    notifyListeners();
    return unidad;
  }

  bool agregarPartidaACasa({
    required String casaId,
    required String partidaId,
  }) {
    for (var i = 0; i < _casas.length; i++) {
      final casa = _casas[i];
      if (casa.id != casaId) {
        continue;
      }
      if (casa.partidaIds.contains(partidaId)) {
        return false;
      }
      _casas[i] = casa.copyWith(
        partidaIds: [
          ...casa.partidaIds,
          partidaId,
        ],
      );
      notifyListeners();
      return true;
    }
    return false;
  }

  bool quitarPartidaDeCasa({
    required String casaId,
    required String partidaId,
  }) {
    for (var i = 0; i < _casas.length; i++) {
      final casa = _casas[i];
      if (casa.id != casaId || !casa.partidaIds.contains(partidaId)) {
        continue;
      }
      _casas[i] = casa.copyWith(
        partidaIds: casa.partidaIds
            .where((id) => id != partidaId)
            .toList(growable: false),
      );
      notifyListeners();
      return true;
    }
    return false;
  }

  bool partidaEstaAsignada(String partidaId) {
    return _casas.any((casa) => casa.partidaIds.contains(partidaId));
  }

  int totalAsignacionesPartida(String partidaId) {
    return _casas.where((casa) => casa.partidaIds.contains(partidaId)).length;
  }

  bool reemplazarPartidaEnCasa({
    required String casaId,
    required String partidaIdAnterior,
    required String partidaIdNueva,
  }) {
    for (var i = 0; i < _casas.length; i++) {
      final casa = _casas[i];
      final index = casa.partidaIds.indexOf(partidaIdAnterior);
      if (casa.id != casaId || index < 0) {
        continue;
      }

      final nuevasPartidas = List<String>.from(casa.partidaIds);
      nuevasPartidas[index] = partidaIdNueva;
      _casas[i] = casa.copyWith(partidaIds: nuevasPartidas);
      notifyListeners();
      return true;
    }
    return false;
  }
}
