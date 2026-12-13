import 'package:flutter/foundation.dart';

import '../../core/remoto/id_unico.dart';
import '../../core/remoto/repositorio_sincronizado.dart';
import '../models/cuadrilla_model.dart';
import '../sync/calidad_json.dart';
import 'produccion_repository.dart' show ReglaProduccion;

/// Cuadrillas de trabajadores por obra. Se sincroniza como `calidad/cuadrillas`.
class CuadrillasRepository extends ChangeNotifier with RepositorioSincronizado {
  CuadrillasRepository._() {
    _cuadrillas.addAll(_ejemplos());
    sincronizarColeccion(ColeccionSync<Cuadrilla>(
      modulo: 'calidad',
      entidad: 'cuadrillas',
      elementos: () => _cuadrillas,
      id: (e) => e.id,
      aJson: cuadrillaAJson,
      desdeJson: cuadrillaDesdeJson,
      poner: (id, e) => ponerEnLista(_cuadrillas, id, e, (e) => e.id),
      quitar: (id) => _cuadrillas.removeWhere((e) => e.id == id),
      vaciar: _cuadrillas.clear,
    ));
  }

  static final CuadrillasRepository instance = CuadrillasRepository._();

  final List<Cuadrilla> _cuadrillas = [];

  @override
  String get motivoQuitar => 'Cuadrilla eliminada desde la app';

  List<Cuadrilla> get todas {
    final l = _cuadrillas.where((c) => c.activa).toList()
      ..sort((a, b) => a.nombre.compareTo(b.nombre));
    return List.unmodifiable(l);
  }

  Cuadrilla? porId(String? id) {
    if (id == null) return null;
    for (final c in _cuadrillas) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// Primera cuadrilla activa a la que pertenece el trabajador.
  Cuadrilla? deTrabajador(String trabajadorId) {
    for (final c in todas) {
      if (c.incluye(trabajadorId)) return c;
    }
    return null;
  }

  String nuevoId() => 'CU-${sufijoUnico()}';

  Cuadrilla crear(
      {required String proyectoId,
      required String nombre,
      required List<MiembroCuadrilla> miembros}) {
    if (nombre.trim().isEmpty) {
      throw ReglaProduccion('Escribe el nombre de la cuadrilla.');
    }
    if (miembros.isEmpty) {
      throw ReglaProduccion('Agrega al menos un trabajador.');
    }
    if (_cuadrillas.any((c) =>
        c.activa &&
        c.nombre.trim().toLowerCase() == nombre.trim().toLowerCase())) {
      throw ReglaProduccion('Ya existe una cuadrilla con ese nombre.');
    }
    final c = Cuadrilla(
        id: nuevoId(),
        proyectoId: proyectoId,
        nombre: nombre.trim(),
        miembros: miembros,
        fechaCreacion: DateTime.now());
    _cuadrillas.add(c);
    notifyListeners();
    return c;
  }

  void actualizar(String id,
      {String? nombre, List<MiembroCuadrilla>? miembros}) {
    final i = _cuadrillas.indexWhere((c) => c.id == id);
    if (i == -1) return;
    if (miembros != null && miembros.isEmpty) {
      throw ReglaProduccion('La cuadrilla debe tener al menos un trabajador.');
    }
    _cuadrillas[i] =
        _cuadrillas[i].copyWith(nombre: nombre?.trim(), miembros: miembros);
    notifyListeners();
  }

  /// Se desactiva (queda en el historial); no se borra.
  void desactivar(String id) {
    final i = _cuadrillas.indexWhere((c) => c.id == id);
    if (i == -1) return;
    _cuadrillas[i] = _cuadrillas[i].copyWith(activa: false);
    notifyListeners();
  }

  @visibleForTesting
  void reiniciarConEjemplos() {
    _cuadrillas
      ..clear()
      ..addAll(_ejemplos());
    notifyListeners();
  }

  static List<Cuadrilla> _ejemplos() => [
        Cuadrilla(
          id: 'CU-norte-ejem',
          proyectoId: 'proyecto-general',
          nombre: 'Equipo Norte',
          fechaCreacion: DateTime(2026, 12, 1),
          miembros: const [
            MiembroCuadrilla(trabajadorId: 'ejemplo-1', nombre: 'Juan Pérez'),
            MiembroCuadrilla(trabajadorId: 'ejemplo-2', nombre: 'Pedro Soto'),
          ],
        ),
        Cuadrilla(
          id: 'CU-sur-ejem',
          proyectoId: 'proyecto-general',
          nombre: 'Equipo Sur',
          fechaCreacion: DateTime(2026, 12, 1),
          miembros: const [
            MiembroCuadrilla(trabajadorId: 'ejemplo-3', nombre: 'Luis Díaz')
          ],
        ),
      ];
}
