import 'package:flutter/foundation.dart';

import '../models/proyecto_calidad_model.dart';

class ProyectosCalidadRepository extends ChangeNotifier {
  ProyectosCalidadRepository._internal();

  static final ProyectosCalidadRepository instance =
      ProyectosCalidadRepository._internal();

  final List<ProyectoCalidadModel> _proyectos = [
    ProyectoCalidadModel(
      id: 'proyecto-pullmahue',
      nombre: 'Pullmahue',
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
    final proyecto = ProyectoCalidadModel(
      id: 'proyecto-${DateTime.now().millisecondsSinceEpoch}',
      nombre: nombre.trim(),
      descripcion:
          descripcion?.trim().isEmpty ?? true ? null : descripcion?.trim(),
      fechaInicio: fechaInicio,
      fechaEntrega: fechaEntrega,
    );
    _proyectos.add(proyecto);
    notifyListeners();
    return proyecto;
  }
}
