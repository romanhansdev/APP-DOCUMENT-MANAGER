import 'package:flutter/foundation.dart';

import '../models/plan_partida_casa_model.dart';
import '../../core/remoto/repositorio_sincronizado.dart';
import '../sync/calidad_json.dart';

class PlanPartidasCasaRepository extends ChangeNotifier with RepositorioSincronizado {
  PlanPartidasCasaRepository._internal() {
    sincronizarColeccion(ColeccionSync<PlanPartidaCasaModel>(
      modulo: 'calidad',
      entidad: 'planes_partida',
      elementos: () => _planes.values,
      id: (p) => idPlan(p.casaId, p.partidaId),
      aJson: planAJson,
      desdeJson: planDesdeJson,
      poner: (id, e) => _planes[_key(e.casaId, e.partidaId)] = e,
      quitar: (id) => _planes.removeWhere((_, e) => ((p) => idPlan(p.casaId, p.partidaId))(e) == id),
      vaciar: _planes.clear,
    ));
  }

  static final PlanPartidasCasaRepository instance =
      PlanPartidasCasaRepository._internal();

  final Map<String, PlanPartidaCasaModel> _planes = {
    'casa-071|yeso': PlanPartidaCasaModel(
      casaId: 'casa-071',
      partidaId: 'yeso',
      orden: 1,
      fechaInicio: DateTime(2026, 5, 1),
      fechaTermino: DateTime(2026, 5, 4),
      responsable: 'Mauricio Díaz',
      responsableUsuarioId: 'cal-sup-001',
      estado: EstadoPlanPartidaCasa.terminada,
      tareasDiarias: [
        TareaDiariaPartidaModel(
          id: 'tarea-yeso-1',
          descripcion: 'Revisar yeso de muros del primer nivel',
          fecha: DateTime(2026, 5, 1),
          completada: true,
        ),
        TareaDiariaPartidaModel(
          id: 'tarea-yeso-2',
          descripcion: 'Cerrar observaciones de encuentro en cielo',
          fecha: DateTime(2026, 5, 2),
          completada: true,
        ),
      ],
    ),
    'casa-071|pasta': PlanPartidaCasaModel(
      casaId: 'casa-071',
      partidaId: 'pasta',
      orden: 2,
      fechaInicio: DateTime(2026, 5, 5),
      fechaTermino: DateTime(2026, 5, 8),
      responsable: 'Mauricio Díaz',
      responsableUsuarioId: 'cal-sup-001',
      estado: EstadoPlanPartidaCasa.enProceso,
      tareasDiarias: [
        TareaDiariaPartidaModel(
          id: 'tarea-pasta-1',
          descripcion: 'Aplicar primera mano en dormitorio 1',
          fecha: DateTime(2026, 5, 5),
          completada: true,
        ),
        TareaDiariaPartidaModel(
          id: 'tarea-pasta-2',
          descripcion: 'Pulido final de living comedor',
          fecha: DateTime(2026, 5, 6),
        ),
      ],
    ),
    'casa-071|latex': PlanPartidaCasaModel(
      casaId: 'casa-071',
      partidaId: 'latex',
      orden: 3,
      fechaInicio: DateTime(2026, 5, 9),
      fechaTermino: DateTime(2026, 5, 13),
      responsable: 'Camila Torres',
      estado: EstadoPlanPartidaCasa.pendiente,
      tareasDiarias: [
        TareaDiariaPartidaModel(
          id: 'tarea-latex-1',
          descripcion: 'Preparar cuadrilla y materiales',
          fecha: DateTime(2026, 5, 9),
        ),
      ],
    ),
  };

  String _key(String casaId, String partidaId) => '$casaId|$partidaId';

  PlanPartidaCasaModel obtenerOcrearPlan({
    required String casaId,
    required String partidaId,
    required int ordenPorDefecto,
  }) {
    final key = _key(casaId, partidaId);
    final plan = _planes[key];
    if (plan != null) {
      return plan;
    }

    final nuevo = PlanPartidaCasaModel(
      casaId: casaId,
      partidaId: partidaId,
      orden: ordenPorDefecto,
    );
    _planes[key] = nuevo;
    return nuevo;
  }

  List<PlanPartidaCasaModel> obtenerPlanesPorCasa({
    required String casaId,
    required List<String> partidaIds,
  }) {
    final planes = <PlanPartidaCasaModel>[];
    for (var i = 0; i < partidaIds.length; i++) {
      final partidaId = partidaIds[i];
      planes.add(
        obtenerOcrearPlan(
          casaId: casaId,
          partidaId: partidaId,
          ordenPorDefecto: i + 1,
        ),
      );
    }
    planes.sort((a, b) => a.orden.compareTo(b.orden));
    return planes;
  }

  PlanPartidaCasaModel? obtenerPlan({
    required String casaId,
    required String partidaId,
  }) {
    return _planes[_key(casaId, partidaId)];
  }

  void guardarPlan({
    required String casaId,
    required String partidaId,
    required int orden,
    required EstadoPlanPartidaCasa estado,
    DateTime? fechaInicio,
    DateTime? fechaTermino,
    String? responsable,
    String? responsableUsuarioId,
  }) {
    final anterior = _planes[_key(casaId, partidaId)];
    _planes[_key(casaId, partidaId)] = (anterior ??
            PlanPartidaCasaModel(
              casaId: casaId,
              partidaId: partidaId,
              orden: orden,
            ))
        .copyWith(
      orden: orden,
      estado: estado,
      fechaInicio: fechaInicio,
      fechaTermino: fechaTermino,
      responsable: responsable,
      responsableUsuarioId: responsableUsuarioId,
    );
    notifyListeners();
  }

  void sincronizarPartidasCasa({
    required String casaId,
    required List<String> partidaIds,
  }) {
    final keysCasa = _planes.keys
        .where((key) => key.startsWith('$casaId|'))
        .toList(growable: false);
    for (final key in keysCasa) {
      final partidaId = key.split('|').last;
      if (!partidaIds.contains(partidaId)) {
        _planes.remove(key);
      }
    }

    for (var i = 0; i < partidaIds.length; i++) {
      final partidaId = partidaIds[i];
      final existente = obtenerOcrearPlan(
        casaId: casaId,
        partidaId: partidaId,
        ordenPorDefecto: i + 1,
      );
      _planes[_key(casaId, partidaId)] = existente.copyWith(orden: i + 1);
    }
    notifyListeners();
  }

  void duplicarPlanParaPartida({
    required String casaId,
    required String partidaIdOrigen,
    required String partidaIdNuevo,
  }) {
    final planOrigen = obtenerPlan(casaId: casaId, partidaId: partidaIdOrigen);
    if (planOrigen == null) {
      _planes[_key(casaId, partidaIdNuevo)] = PlanPartidaCasaModel(
        casaId: casaId,
        partidaId: partidaIdNuevo,
        orden: 1,
      );
      notifyListeners();
      return;
    }

    _planes[_key(casaId, partidaIdNuevo)] = planOrigen.copyWith(
      partidaId: partidaIdNuevo,
      tareasDiarias: planOrigen.tareasDiarias
          .map(
            (tarea) => tarea.copyWith(
              id: 'tarea-${DateTime.now().microsecondsSinceEpoch}-${tarea.id}',
            ),
          )
          .toList(),
    );
    notifyListeners();
  }

  void agregarTarea({
    required String casaId,
    required String partidaId,
    required String descripcion,
    required DateTime fecha,
    DateTime? fechaTermino,
  }) {
    final plan = obtenerOcrearPlan(
      casaId: casaId,
      partidaId: partidaId,
      ordenPorDefecto: 1,
    );
    _planes[_key(casaId, partidaId)] = plan.copyWith(
      tareasDiarias: [
        ...plan.tareasDiarias,
        TareaDiariaPartidaModel(
          id: 'tarea-${DateTime.now().microsecondsSinceEpoch}',
          descripcion: descripcion.trim(),
          fecha: fecha,
          fechaTermino: fechaTermino,
        ),
      ],
    );
    notifyListeners();
  }

  void editarTarea({
    required String casaId,
    required String partidaId,
    required String tareaId,
    required String descripcion,
    required DateTime fecha,
    DateTime? fechaTermino,
  }) {
    final plan = obtenerPlan(casaId: casaId, partidaId: partidaId);
    if (plan == null) return;
    _planes[_key(casaId, partidaId)] = plan.copyWith(
      tareasDiarias: plan.tareasDiarias
          .map(
            (tarea) => tarea.id == tareaId
                ? tarea.copyWith(
                    descripcion: descripcion.trim(),
                    fecha: fecha,
                    fechaTermino: fechaTermino,
                  )
                : tarea,
          )
          .toList(),
    );
    notifyListeners();
  }

  void cambiarEstadoTarea({
    required String casaId,
    required String partidaId,
    required String tareaId,
    required bool completada,
  }) {
    final plan = obtenerPlan(casaId: casaId, partidaId: partidaId);
    if (plan == null) return;
    _planes[_key(casaId, partidaId)] = plan.copyWith(
      tareasDiarias: plan.tareasDiarias
          .map(
            (tarea) => tarea.id == tareaId
                ? tarea.copyWith(completada: completada)
                : tarea,
          )
          .toList(),
    );
    notifyListeners();
  }

  void eliminarTarea({
    required String casaId,
    required String partidaId,
    required String tareaId,
  }) {
    final plan = obtenerPlan(casaId: casaId, partidaId: partidaId);
    if (plan == null) return;
    _planes[_key(casaId, partidaId)] = plan.copyWith(
      tareasDiarias:
          plan.tareasDiarias.where((tarea) => tarea.id != tareaId).toList(),
    );
    notifyListeners();
  }

  List<({String casaId, String partidaId, TareaDiariaPartidaModel tarea})>
      obtenerTareasPorFecha(DateTime fecha) {
    final inicio = DateTime(fecha.year, fecha.month, fecha.day);
    final fin = inicio.add(const Duration(days: 1));
    final items =
        <({String casaId, String partidaId, TareaDiariaPartidaModel tarea})>[];

    for (final plan in _planes.values) {
      for (final tarea in plan.tareasDiarias) {
        final inicioTarea = DateTime(
          tarea.fecha.year,
          tarea.fecha.month,
          tarea.fecha.day,
        );
        final terminoBase = tarea.fechaTermino ?? tarea.fecha;
        final terminoTarea = DateTime(
          terminoBase.year,
          terminoBase.month,
          terminoBase.day,
        ).add(const Duration(days: 1));
        final cruzaDia =
            inicioTarea.isBefore(fin) && terminoTarea.isAfter(inicio);
        if (cruzaDia) {
          items.add((
            casaId: plan.casaId,
            partidaId: plan.partidaId,
            tarea: tarea,
          ));
        }
      }
    }

    items.sort((a, b) => a.tarea.fecha.compareTo(b.tarea.fecha));
    return items;
  }
}
