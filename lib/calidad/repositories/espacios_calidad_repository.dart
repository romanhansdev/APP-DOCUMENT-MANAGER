import 'package:flutter/foundation.dart';

import '../models/espacios_calidad_model.dart';
import '../../core/remoto/repositorio_sincronizado.dart';
import '../sync/calidad_json.dart';

class EspaciosCalidadRepository extends ChangeNotifier with RepositorioSincronizado {
  EspaciosCalidadRepository._internal() {
    sincronizarColeccion(ColeccionSync<EspacioCalidadModel>(
      modulo: 'calidad',
      entidad: 'espacios',
      elementos: () => _espacios,
      id: (e) => e.id,
      aJson: espacioAJson,
      desdeJson: espacioDesdeJson,
      poner: (id, e) => ponerEnLista(_espacios, id, e, (e) => e.id),
      quitar: (id) => _espacios.removeWhere((e) => ((e) => e.id)(e) == id),
      vaciar: _espacios.clear,
    ));
    sincronizarColeccion(ColeccionSync<RevisionPartidaEspacioCalidad>(
      modulo: 'calidad',
      entidad: 'revisiones_espacio',
      elementos: () => _revisiones.values,
      id: (r) => idRevision(r.casaId, r.espacioId, r.partidaId),
      aJson: revisionAJson,
      desdeJson: revisionDesdeJson,
      poner: (id, e) => _revisiones[_key(casaId: e.casaId, espacioId: e.espacioId, partidaId: e.partidaId)] = e,
      quitar: (id) => _revisiones.removeWhere((_, e) => ((r) => idRevision(r.casaId, r.espacioId, r.partidaId))(e) == id),
      vaciar: _revisiones.clear,
    ));
    sincronizarColeccion(ColeccionSync<MapEntry<String, List<NivelCalidadEspacio>>>(
      modulo: 'calidad',
      entidad: 'niveles_casa',
      elementos: () => _nivelesPorCasa.entries,
      id: (e) => e.key,
      aJson: (e) => {'id': e.key, 'casaId': e.key, 'niveles': e.value.map((n) => n.name).toList()},
      desdeJson: (j) => MapEntry(
        j['casaId'].toString(),
        [
          for (final n in (j['niveles'] as List? ?? const []))
            ...NivelCalidadEspacio.values.where((v) => v.name == n),
        ],
      ),
      poner: (id, e) => _nivelesPorCasa[id] = e.value,
      quitar: (id) => _nivelesPorCasa.remove(id),
      vaciar: _nivelesPorCasa.clear,
    ));
  }

  static final EspaciosCalidadRepository instance =
      EspaciosCalidadRepository._internal();

  final List<EspacioCalidadModel> _espacios = [
    EspacioCalidadModel(
      id: 'esp-casa-071-l1-estar',
      casaId: 'casa-071',
      nombre: 'Living comedor',
      nivel: NivelCalidadEspacio.primerNivel,
      fechaCreacion: DateTime(2026, 4, 28, 9, 30),
    ),
    EspacioCalidadModel(
      id: 'esp-casa-071-l2-dorm1',
      casaId: 'casa-071',
      nombre: 'Dormitorio 1',
      nivel: NivelCalidadEspacio.segundoNivel,
      fechaCreacion: DateTime(2026, 4, 28, 10, 5),
    ),
  ];

  final Map<String, RevisionPartidaEspacioCalidad> _revisiones = {
    'casa-071|esp-casa-071-l1-estar|esmalte': RevisionPartidaEspacioCalidad(
      casaId: 'casa-071',
      espacioId: 'esp-casa-071-l1-estar',
      partidaId: 'esmalte',
      estado: EstadoRevisionPartidaEspacio.enProceso,
      fechaActualizacion: DateTime(2026, 5, 1, 11, 40),
      actualizadoPor: 'Mauricio Díaz',
      frecuencia: FrecuenciaPlanificacionCalidad.diaria,
      fechaInicio: DateTime(2026, 5, 1),
      fechaTermino: DateTime(2026, 5, 6),
    ),
    'casa-071|esp-casa-071-l2-dorm1|latex': RevisionPartidaEspacioCalidad(
      casaId: 'casa-071',
      espacioId: 'esp-casa-071-l2-dorm1',
      partidaId: 'latex',
      estado: EstadoRevisionPartidaEspacio.observada,
      fechaActualizacion: DateTime(2026, 5, 2, 15, 20),
      actualizadoPor: 'Mauricio Díaz',
      frecuencia: FrecuenciaPlanificacionCalidad.semanal,
      fechaInicio: DateTime(2026, 5, 2),
      fechaTermino: DateTime(2026, 5, 20),
    ),
  };

  final Map<String, List<NivelCalidadEspacio>> _nivelesPorCasa = {
    'casa-071': [
      NivelCalidadEspacio.primerNivel,
      NivelCalidadEspacio.segundoNivel,
    ],
    'casa-073': [
      NivelCalidadEspacio.primerNivel,
      NivelCalidadEspacio.segundoNivel,
    ],
    'casa-075': [
      NivelCalidadEspacio.primerNivel,
      NivelCalidadEspacio.segundoNivel,
    ],
  };

  String _key({
    required String casaId,
    required String espacioId,
    required String partidaId,
  }) {
    return '$casaId|$espacioId|$partidaId';
  }

  RevisionPartidaEspacioCalidad _normalizarRevision(
    RevisionPartidaEspacioCalidad revision,
  ) {
    final dynamicRevision = revision as dynamic;
    final frecuencia =
        dynamicRevision.frecuencia as FrecuenciaPlanificacionCalidad? ??
            FrecuenciaPlanificacionCalidad.semanal;
    final fechaInicio = dynamicRevision.fechaInicio as DateTime?;
    final fechaTermino = dynamicRevision.fechaTermino as DateTime?;

    return RevisionPartidaEspacioCalidad(
      casaId: revision.casaId,
      espacioId: revision.espacioId,
      partidaId: revision.partidaId,
      estado: revision.estado,
      fechaActualizacion: revision.fechaActualizacion,
      actualizadoPor: revision.actualizadoPor,
      frecuencia: frecuencia,
      fechaInicio: fechaInicio,
      fechaTermino: fechaTermino,
    );
  }

  List<EspacioCalidadModel> obtenerEspaciosPorCasa(String casaId) {
    final espacios =
        _espacios.where((espacio) => espacio.casaId == casaId).toList();
    espacios.sort((a, b) {
      final nivel = a.nivel.index.compareTo(b.nivel.index);
      if (nivel != 0) return nivel;
      return a.nombre.compareTo(b.nombre);
    });
    return espacios;
  }

  List<NivelCalidadEspacio> obtenerNivelesPorCasa(String casaId) {
    if (_nivelesPorCasa.containsKey(casaId)) {
      final niveles = <NivelCalidadEspacio>{
        ...?_nivelesPorCasa[casaId],
        ..._espacios
            .where((espacio) => espacio.casaId == casaId)
            .map((espacio) => espacio.nivel),
      }.toList()
        ..sort((a, b) => a.index.compareTo(b.index));
      return niveles;
    }

    final niveles = <NivelCalidadEspacio>{
      ..._espacios
          .where((espacio) => espacio.casaId == casaId)
          .map((espacio) => espacio.nivel),
    }.toList()
      ..sort((a, b) => a.index.compareTo(b.index));

    if (niveles.isEmpty) {
      return const [
        NivelCalidadEspacio.primerNivel,
        NivelCalidadEspacio.segundoNivel,
      ];
    }

    return niveles;
  }

  List<NivelCalidadEspacio> obtenerNivelesDisponiblesParaAgregar(
    String casaId,
  ) {
    final actuales = obtenerNivelesPorCasa(casaId).toSet();
    return NivelCalidadEspacio.values
        .where((nivel) => !actuales.contains(nivel))
        .toList();
  }

  bool agregarNivel({
    required String casaId,
    required NivelCalidadEspacio nivel,
  }) {
    final actuales = obtenerNivelesPorCasa(casaId);
    if (actuales.contains(nivel)) {
      return false;
    }

    final actualizados = [...actuales, nivel]
      ..sort((a, b) => a.index.compareTo(b.index));
    _nivelesPorCasa[casaId] = actualizados;
    notifyListeners();
    return true;
  }

  bool eliminarNivel({
    required String casaId,
    required NivelCalidadEspacio nivel,
  }) {
    final actuales = obtenerNivelesPorCasa(casaId);
    if (!actuales.contains(nivel)) {
      return false;
    }

    final espaciosEliminados = _espacios
        .where((espacio) => espacio.casaId == casaId && espacio.nivel == nivel)
        .map((espacio) => espacio.id)
        .toSet();

    _espacios.removeWhere(
      (espacio) => espacio.casaId == casaId && espacio.nivel == nivel,
    );
    _revisiones.removeWhere(
      (_, revision) =>
          revision.casaId == casaId &&
          espaciosEliminados.contains(revision.espacioId),
    );

    final actualizados = actuales.where((item) => item != nivel).toList()
      ..sort((a, b) => a.index.compareTo(b.index));
    _nivelesPorCasa[casaId] = actualizados;
    notifyListeners();
    return true;
  }

  List<EspacioCalidadModel> obtenerEspaciosPorCasaYNivel({
    required String casaId,
    required NivelCalidadEspacio nivel,
  }) {
    return obtenerEspaciosPorCasa(casaId)
        .where((espacio) => espacio.nivel == nivel)
        .toList();
  }

  EspacioCalidadModel? obtenerEspacioPorId(String espacioId) {
    for (final espacio in _espacios) {
      if (espacio.id == espacioId) {
        return espacio;
      }
    }
    return null;
  }

  EspacioCalidadModel crearEspacio({
    required String casaId,
    required String nombre,
    required NivelCalidadEspacio nivel,
  }) {
    final nombreNormalizado = nombre.trim().toLowerCase();
    for (final espacio in _espacios) {
      if (espacio.casaId == casaId &&
          espacio.nivel == nivel &&
          espacio.nombre.trim().toLowerCase() == nombreNormalizado) {
        return espacio;
      }
    }

    final espacio = EspacioCalidadModel(
      id: 'esp-${DateTime.now().millisecondsSinceEpoch}',
      casaId: casaId,
      nombre: nombre.trim(),
      nivel: nivel,
      fechaCreacion: DateTime.now(),
    );
    _espacios.add(espacio);
    notifyListeners();
    return espacio;
  }

  bool renombrarEspacio({
    required String espacioId,
    required String nuevoNombre,
  }) {
    final nombreNormalizado = nuevoNombre.trim().toLowerCase();

    for (var i = 0; i < _espacios.length; i++) {
      final espacio = _espacios[i];
      if (espacio.id != espacioId) {
        continue;
      }

      final duplicado = _espacios.any(
        (item) =>
            item.id != espacioId &&
            item.casaId == espacio.casaId &&
            item.nivel == espacio.nivel &&
            item.nombre.trim().toLowerCase() == nombreNormalizado,
      );
      if (duplicado) {
        return false;
      }

      _espacios[i] = EspacioCalidadModel(
        id: espacio.id,
        casaId: espacio.casaId,
        nombre: nuevoNombre.trim(),
        nivel: espacio.nivel,
        fechaCreacion: espacio.fechaCreacion,
      );
      notifyListeners();
      return true;
    }

    return false;
  }

  bool existeEspacio({
    required String casaId,
    required NivelCalidadEspacio nivel,
    required String nombre,
  }) {
    final nombreNormalizado = nombre.trim().toLowerCase();
    return _espacios.any(
      (espacio) =>
          espacio.casaId == casaId &&
          espacio.nivel == nivel &&
          espacio.nombre.trim().toLowerCase() == nombreNormalizado,
    );
  }

  List<String> obtenerSugerenciasDisponibles({
    required String casaId,
    required NivelCalidadEspacio nivel,
  }) {
    return nivel.sugerenciasBase
        .where(
          (nombre) => !existeEspacio(
            casaId: casaId,
            nivel: nivel,
            nombre: nombre,
          ),
        )
        .toList();
  }

  RevisionPartidaEspacioCalidad obtenerRevision({
    required String casaId,
    required String espacioId,
    required String partidaId,
  }) {
    final key = _key(
      casaId: casaId,
      espacioId: espacioId,
      partidaId: partidaId,
    );
    final existente = _revisiones[key];

    if (existente == null) {
      return RevisionPartidaEspacioCalidad(
        casaId: casaId,
        espacioId: espacioId,
        partidaId: partidaId,
        estado: EstadoRevisionPartidaEspacio.pendiente,
        fechaActualizacion: DateTime.now(),
        frecuencia: FrecuenciaPlanificacionCalidad.semanal,
      );
    }

    final normalizada = _normalizarRevision(existente);
    _revisiones[key] = normalizada;
    return normalizada;
  }

  void guardarRevision({
    required String casaId,
    required String espacioId,
    required String partidaId,
    required EstadoRevisionPartidaEspacio estado,
    String? actualizadoPor,
    FrecuenciaPlanificacionCalidad? frecuencia,
    DateTime? fechaInicio,
    DateTime? fechaTermino,
  }) {
    final anterior = _revisiones[_key(
      casaId: casaId,
      espacioId: espacioId,
      partidaId: partidaId,
    )];

    _revisiones[_key(
      casaId: casaId,
      espacioId: espacioId,
      partidaId: partidaId,
    )] = RevisionPartidaEspacioCalidad(
      casaId: casaId,
      espacioId: espacioId,
      partidaId: partidaId,
      estado: estado,
      fechaActualizacion: DateTime.now(),
      actualizadoPor: actualizadoPor,
      frecuencia: frecuencia ??
          anterior?.frecuencia ??
          FrecuenciaPlanificacionCalidad.semanal,
      fechaInicio: fechaInicio ?? anterior?.fechaInicio,
      fechaTermino: fechaTermino ?? anterior?.fechaTermino,
    );
    notifyListeners();
  }

  void guardarPlanificacionRevision({
    required String casaId,
    required String espacioId,
    required String partidaId,
    required FrecuenciaPlanificacionCalidad frecuencia,
    DateTime? fechaInicio,
    DateTime? fechaTermino,
    String? actualizadoPor,
  }) {
    final anterior = obtenerRevision(
      casaId: casaId,
      espacioId: espacioId,
      partidaId: partidaId,
    );

    _revisiones[_key(
      casaId: casaId,
      espacioId: espacioId,
      partidaId: partidaId,
    )] = RevisionPartidaEspacioCalidad(
      casaId: casaId,
      espacioId: espacioId,
      partidaId: partidaId,
      estado: anterior.estado,
      fechaActualizacion: DateTime.now(),
      actualizadoPor: actualizadoPor ?? anterior.actualizadoPor,
      frecuencia: frecuencia,
      fechaInicio: fechaInicio,
      fechaTermino: fechaTermino,
    );
    notifyListeners();
  }

  List<RevisionPartidaEspacioCalidad> obtenerRevisionesPorCasa(String casaId) {
    final revisiones =
        _revisiones.values.where((item) => item.casaId == casaId).toList();
    revisiones.sort(
      (a, b) => b.fechaActualizacion.compareTo(a.fechaActualizacion),
    );
    return revisiones;
  }

  List<RevisionPartidaEspacioCalidad> obtenerTodasLasRevisiones() {
    final revisiones = _revisiones.values.map(_normalizarRevision).toList();
    revisiones.sort(
      (a, b) => b.fechaActualizacion.compareTo(a.fechaActualizacion),
    );
    return revisiones;
  }

  int totalEspaciosPorCasa(String casaId) {
    return _espacios.where((item) => item.casaId == casaId).length;
  }
}
