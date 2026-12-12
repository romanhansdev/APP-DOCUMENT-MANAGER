import 'dart:async';

import 'package:flutter/material.dart';

import '../services/evidencias_calidad.dart';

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
class ObservacionesRepository extends ChangeNotifier
    with RepositorioSincronizado {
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
    unawaited(_asegurarFotoOriginal(observacion));
  }

  /// La cámara deja la foto en una carpeta temporal que el sistema puede borrar:
  /// se copia a la carpeta de la app y se sube al servidor si hay sesión.
  Future<void> _asegurarFotoOriginal(ObservacionCalidad o) async {
    if (!guardarFotos ||
        ((o.fotoPath ?? '').isEmpty && (o.fotoBase64 ?? '').isEmpty)) {
      return;
    }
    final g = await EvidenciasCalidad.instance
        .asegurar(path: o.fotoPath, base64: o.fotoBase64);
    if (g == null) return;
    _modificar(
        o.id,
        (x) => x.copyWith(
            fotoPath: g.path ?? x.fotoPath,
            fotoArchivoId: g.archivoId ?? x.fotoArchivoId));
  }

  /// Para tests: no tocar disco ni red al agregar observaciones.
  @visibleForTesting
  bool guardarFotos = true;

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

  ObservacionCalidad? porId(String id) {
    for (final o in _observaciones) {
      if (o.id == id) return o;
    }
    return null;
  }

  void _modificar(
      String id, ObservacionCalidad Function(ObservacionCalidad o) cambio) {
    final i = _observaciones.indexWhere((o) => o.id == id);
    if (i == -1) return;
    _observaciones[i] = cambio(_observaciones[i]);
    notifyListeners();
  }

  List<EventoObservacion> _con(
          ObservacionCalidad o, String texto, String? autor) =>
      [
        ...o.historial,
        EventoObservacion(fecha: DateTime.now(), texto: texto, autor: autor),
      ];

  /// Asigna el trabajador de RR.HH. que corrige la observación.
  void asignarResponsable(String id,
      {required String? trabajadorId, required String? nombre, String? autor}) {
    _modificar(
        id,
        (o) => o.copyWith(
              responsableId: trabajadorId,
              responsableNombre: nombre,
              estado: o.estado == EstadoObservacion.pendiente && nombre != null
                  ? EstadoObservacion.enProceso
                  : o.estado,
              historial: _con(
                  o,
                  nombre == null ? 'Responsable quitado' : 'Asignada a $nombre',
                  autor),
            ));
  }

  /// Guarda la foto del detalle corregido y marca la observación levantada (queda por aprobar).
  /// La foto original no se toca.
  void registrarLevantamiento(
    String id, {
    String? path,
    String? base64,
    String? archivoId,
    String? autor,
  }) {
    _modificar(
        id,
        (o) => o.copyWith(
              evidenciaLevantamientoPath: path,
              evidenciaLevantamientoBase64: base64,
              evidenciaArchivoId: archivoId,
              estado: EstadoObservacion.levantada,
              fechaLevantamiento: DateTime.now(),
              fechaAprobacion: null,
              aprobadaPor: null,
              historial: _con(o, 'Marcada levantada con foto', autor),
            ));
  }

  /// Completa el id del servidor de una foto que se subió después (sin cambiar el estado).
  void vincularArchivo(String id,
      {String? fotoArchivoId, String? evidenciaArchivoId}) {
    _modificar(
        id,
        (o) => o.copyWith(
              fotoArchivoId: fotoArchivoId ?? o.fotoArchivoId,
              evidenciaArchivoId: evidenciaArchivoId ?? o.evidenciaArchivoId,
            ));
  }

  void aprobarLevantamiento(String id, {String? autor}) {
    _modificar(id, (o) {
      if (o.estado != EstadoObservacion.levantada) return o;
      return o.copyWith(
        fechaAprobacion: DateTime.now(),
        aprobadaPor: autor,
        historial: _con(o, 'Levantamiento aprobado', autor),
      );
    });
  }

  /// Rechaza el levantamiento: vuelve a "en proceso" y conserva ambas fotos en el historial.
  void rechazarLevantamiento(String id,
      {required String motivo, String? autor}) {
    _modificar(
        id,
        (o) => o.copyWith(
              estado: EstadoObservacion.enProceso,
              fechaAprobacion: null,
              aprobadaPor: null,
              historial: _con(o, 'Levantamiento rechazado: $motivo', autor),
            ));
  }

  void eliminarObservacion(String observacionId) {
    _observaciones
        .removeWhere((observacion) => observacion.id == observacionId);
    notifyListeners();
  }
}
