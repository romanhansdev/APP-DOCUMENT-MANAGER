import 'package:flutter/material.dart';

import '../models/observacion_model.dart';
import '../../core/remoto/repositorio_sincronizado.dart';
import '../sync/calidad_json.dart';

/// =======================================
/// REPOSITORIO TEMPORAL DE OBSERVACIONES
/// =======================================
///
/// Este repositorio guarda las observaciones en memoria durante la ejecución
/// de la app. Es una solución útil para prototipado inicial.
///
/// Más adelante puede reemplazarse por:
/// - SQLite
/// - Hive
/// - Firebase
/// - Supabase
///
class ObservacionesRepository extends ChangeNotifier with RepositorioSincronizado {
  ObservacionesRepository._internal() {
    sincronizarColeccion(ColeccionSync<ObservacionCalidad>(
      modulo: 'calidad',
      entidad: 'observaciones',
      elementos: () => _observaciones,
      id: (e) => e.id,
      aJson: observacionAJson,
      desdeJson: observacionDesdeJson,
      poner: (id, e) => ponerEnLista(_observaciones, id, e, (e) => e.id),
      quitar: (id) => _observaciones.removeWhere((e) => ((e) => e.id)(e) == id),
      vaciar: _observaciones.clear,
    ));
  }

  /// Instancia única global del repositorio.
  static final ObservacionesRepository instance =
      ObservacionesRepository._internal();

  /// Lista interna de observaciones registradas.
  final List<ObservacionCalidad> _observaciones = [];

  List<ObservacionCalidad> get todas {
    final copia = List<ObservacionCalidad>.from(_observaciones);
    copia.sort((a, b) => b.fechaCreacion.compareTo(a.fechaCreacion));
    return List.unmodifiable(copia);
  }

  void agregarObservacion(ObservacionCalidad observacion) {
    _observaciones.add(observacion);
    notifyListeners();
  }

  List<ObservacionCalidad> obtenerPorCasa(String casaId) {
    final observaciones = _observaciones
        .where((observacion) => observacion.casaId == casaId)
        .toList();
    observaciones.sort((a, b) => b.fechaCreacion.compareTo(a.fechaCreacion));
    return observaciones;
  }

  List<ObservacionCalidad> obtenerPorCasaYPartida({
    required String casaId,
    required String partidaId,
  }) {
    final observaciones = _observaciones
        .where(
          (observacion) =>
              observacion.casaId == casaId &&
              observacion.partidaId == partidaId,
        )
        .toList();
    observaciones.sort((a, b) => b.fechaCreacion.compareTo(a.fechaCreacion));
    return observaciones;
  }

  void actualizarEstado({
    required String observacionId,
    required EstadoObservacion nuevoEstado,
  }) {
    for (var i = 0; i < _observaciones.length; i++) {
      final observacion = _observaciones[i];
      if (observacion.id == observacionId) {
        _observaciones[i] = observacion.copyWith(
          estado: nuevoEstado,
          fechaLevantamiento: nuevoEstado == EstadoObservacion.levantada
              ? DateTime.now()
              : null,
        );
        notifyListeners();
        return;
      }
    }
  }

  void actualizarUbicacion({
    required String observacionId,
    required double senalizacionX,
    required double senalizacionY,
  }) {
    for (var i = 0; i < _observaciones.length; i++) {
      final observacion = _observaciones[i];
      if (observacion.id == observacionId) {
        _observaciones[i] = observacion.copyWith(
          senalizacionX: senalizacionX,
          senalizacionY: senalizacionY,
        );
        notifyListeners();
        return;
      }
    }
  }

  void eliminarObservacion(String observacionId) {
    _observaciones
        .removeWhere((observacion) => observacion.id == observacionId);
    notifyListeners();
  }
}
