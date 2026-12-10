import 'package:flutter/foundation.dart';

import '../models/proyecto_calidad_model.dart';
import '../../core/remoto/repositorio_sincronizado.dart';
import '../sync/calidad_json.dart';

class ProyectosCalidadRepository extends ChangeNotifier with RepositorioSincronizado {
  ProyectosCalidadRepository._internal() {
    sincronizarColeccion(ColeccionSync<ProyectoCalidadModel>(
      modulo: 'calidad',
      entidad: 'proyectos',
      elementos: () => _proyectos,
      id: (e) => e.id,
      aJson: proyectoAJson,
      desdeJson: proyectoDesdeJson,
      poner: (id, e) => ponerEnLista(_proyectos, id, e, (e) => e.id),
      quitar: (id) => _proyectos.removeWhere((e) => ((e) => e.id)(e) == id),
      vaciar: _proyectos.clear,
    ));
  }

  static final ProyectosCalidadRepository instance =
      ProyectosCalidadRepository._internal();

  final List<ProyectoCalidadModel> _proyectos = [
    ProyectoCalidadModel(
      id: 'proyecto-pullmahue',
      nombre: 'Pullmahue',
      etapas: const [
        EtapaProyectoCalidadModel(
          id: 'etapa-pullmahue-1',
          nombre: 'Etapa 1',
          descripcion: 'Casas base del proyecto Pullmahue.',
        ),
      ],
      descripcion: 'Proyecto base con las casas 71, 73 y 75.',
      fechaInicio: DateTime(2026, 4, 25),
      fechaEntrega: DateTime(2026, 6, 30),
    ),
  ];

  List<ProyectoCalidadModel> get todos => List.unmodifiable(_proyectos);

  ProyectoCalidadModel? obtenerPorId(String proyectoId) {
    for (final proyecto in _proyectos) {
      if (proyecto.id == proyectoId) {
        return proyecto;
      }
    }
    return null;
  }

  ProyectoCalidadModel crearProyecto({
    required String nombre,
    String? descripcion,
    DateTime? fechaInicio,
    DateTime? fechaEntrega,
  }) {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final proyecto = ProyectoCalidadModel(
      id: 'proyecto-$timestamp',
      nombre: nombre.trim(),
      etapas: [
        EtapaProyectoCalidadModel(
          id: 'etapa-$timestamp-1',
          nombre: 'Etapa 1',
        ),
      ],
      descripcion:
          descripcion?.trim().isEmpty ?? true ? null : descripcion?.trim(),
      fechaInicio: fechaInicio,
      fechaEntrega: fechaEntrega,
    );
    _proyectos.add(proyecto);
    notifyListeners();
    return proyecto;
  }

  EtapaProyectoCalidadModel? obtenerEtapaPorId({
    required String proyectoId,
    required String etapaId,
  }) {
    final proyecto = obtenerPorId(proyectoId);
    if (proyecto == null) return null;
    for (final etapa in proyecto.etapas) {
      if (etapa.id == etapaId) {
        return etapa;
      }
    }
    return null;
  }

  EtapaProyectoCalidadModel crearEtapa({
    required String proyectoId,
    required String nombre,
    String? descripcion,
  }) {
    for (var i = 0; i < _proyectos.length; i++) {
      final proyecto = _proyectos[i];
      if (proyecto.id != proyectoId) {
        continue;
      }

      final etapa = EtapaProyectoCalidadModel(
        id: 'etapa-${DateTime.now().millisecondsSinceEpoch}',
        nombre: nombre.trim(),
        descripcion:
            descripcion?.trim().isEmpty ?? true ? null : descripcion?.trim(),
      );
      _proyectos[i] = proyecto.copyWith(
        etapas: [
          ...proyecto.etapas,
          etapa,
        ],
      );
      notifyListeners();
      return etapa;
    }

    throw StateError('No se encontró el proyecto $proyectoId');
  }
}
