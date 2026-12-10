import 'package:flutter/foundation.dart';

import '../models/avance_model.dart';
import '../models/elemento_plano_model.dart';
import '../../core/remoto/repositorio_sincronizado.dart';
import '../sync/calidad_json.dart';

class AvancesRepository extends ChangeNotifier with RepositorioSincronizado {
  AvancesRepository._internal() {
    sincronizarColeccion(ColeccionSync<AvanceElementoCalidad>(
      modulo: 'calidad',
      entidad: 'avances_elemento',
      elementos: () => _avances.values,
      id: (a) => idAvance(a.casaId, a.partidaId, a.elementoPlanoId),
      aJson: avanceAJson,
      desdeJson: avanceDesdeJson,
      poner: (id, e) => _avances[_key(casaId: e.casaId, partidaId: e.partidaId, elementoPlanoId: e.elementoPlanoId)] = e,
      quitar: (id) => _avances.removeWhere((_, e) => ((a) => idAvance(a.casaId, a.partidaId, a.elementoPlanoId))(e) == id),
      vaciar: _avances.clear,
    ));
  }

  static final AvancesRepository instance = AvancesRepository._internal();

  final Map<String, AvanceElementoCalidad> _avances = {};

  String _key({
    required String casaId,
    required String partidaId,
    required String elementoPlanoId,
  }) {
    return '$casaId|$partidaId|$elementoPlanoId';
  }

  AvanceElementoCalidad obtenerAvance({
    required String casaId,
    required String partidaId,
    required ElementoPlanoModel elemento,
  }) {
    final key = _key(
      casaId: casaId,
      partidaId: partidaId,
      elementoPlanoId: elemento.id,
    );

    final existente = _avances[key];
    if (existente != null) {
      return existente;
    }

    return AvanceElementoCalidad(
      casaId: casaId,
      partidaId: partidaId,
      elementoPlanoId: elemento.id,
      porcentaje: 0,
      estado: EstadoAvanceElemento.pendiente,
      fechaActualizacion: DateTime.now(),
    );
  }

  List<AvanceElementoCalidad> obtenerPorCasaYPartida({
    required String casaId,
    required String partidaId,
  }) {
    return _avances.values
        .where(
          (avance) => avance.casaId == casaId && avance.partidaId == partidaId,
        )
        .toList();
  }

  void guardarAvance({
    required String casaId,
    required String partidaId,
    required ElementoPlanoModel elemento,
    required int porcentaje,
    required EstadoAvanceElemento estado,
    String? actualizadoPor,
  }) {
    final key = _key(
      casaId: casaId,
      partidaId: partidaId,
      elementoPlanoId: elemento.id,
    );

    _avances[key] = AvanceElementoCalidad(
      casaId: casaId,
      partidaId: partidaId,
      elementoPlanoId: elemento.id,
      porcentaje: porcentaje,
      estado: estado,
      fechaActualizacion: DateTime.now(),
      actualizadoPor: actualizadoPor,
    );
    notifyListeners();
  }
}
