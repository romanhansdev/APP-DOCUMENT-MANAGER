import 'package:flutter/foundation.dart';

import '../../core/remoto/id_unico.dart';
import '../../core/remoto/repositorio_sincronizado.dart';
import '../models/equipo_produccion_model.dart';

class EquiposProduccionRepository extends ChangeNotifier
    with RepositorioSincronizado {
  EquiposProduccionRepository._() {
    sincronizarColeccion(
      ColeccionSync<EquipoProduccion>(
        modulo: 'calidad',
        entidad: 'equipos_produccion',
        elementos: () => _equipos,
        id: (equipo) => equipo.id,
        aJson: (equipo) => equipo.toJson(),
        desdeJson: EquipoProduccion.fromJson,
        poner: (id, equipo) =>
            ponerEnLista(_equipos, id, equipo, (equipo) => equipo.id),
        quitar: (id) => _equipos.removeWhere((equipo) => equipo.id == id),
        vaciar: _equipos.clear,
      ),
    );
  }

  static final EquiposProduccionRepository instance =
      EquiposProduccionRepository._();

  final List<EquipoProduccion> _equipos = [];

  List<EquipoProduccion> get todos {
    final equipos = List<EquipoProduccion>.from(_equipos)
      ..sort((a, b) => a.nombre.compareTo(b.nombre));
    return List.unmodifiable(equipos);
  }

  EquipoProduccion? porId(String id) {
    for (final equipo in _equipos) {
      if (equipo.id == id) return equipo;
    }
    return null;
  }

  EquipoProduccion crear({
    required String nombre,
    required Iterable<String> trabajadorIds,
    String? obra,
  }) {
    final nombreLimpio = nombre.trim();
    final integrantes = trabajadorIds.toSet().toList();
    if (nombreLimpio.isEmpty) {
      throw ArgumentError('El equipo necesita un nombre.');
    }
    if (integrantes.isEmpty) {
      throw ArgumentError('Selecciona al menos un trabajador.');
    }
    final equipo = EquipoProduccion(
      id: 'EQ-${sufijoUnico()}',
      nombre: nombreLimpio,
      trabajadorIds: List.unmodifiable(integrantes),
      obra: obra?.trim().isEmpty ?? true ? null : obra?.trim(),
    );
    _equipos.add(equipo);
    notifyListeners();
    return equipo;
  }

  @visibleForTesting
  void reiniciar() {
    _equipos.clear();
    notifyListeners();
  }
}
