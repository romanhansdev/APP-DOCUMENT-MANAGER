import 'package:flutter/foundation.dart';

import '../models/planilla_programacion_model.dart';
import '../../core/remoto/repositorio_sincronizado.dart';
import '../sync/calidad_json.dart';

const Object _valorNoDefinidoEtapaPlanilla = Object();

class PlanillaProgramacionRepository extends ChangeNotifier with RepositorioSincronizado {
  PlanillaProgramacionRepository._internal() {
    sincronizarColeccion(ColeccionSync<FilaPlanillaProgramacionModel>(
      modulo: 'calidad',
      entidad: 'planilla_programacion',
      elementos: () => _filas,
      id: (e) => e.id,
      aJson: filaAJson,
      desdeJson: filaDesdeJson,
      poner: (id, e) => ponerEnLista(_filas, id, e, (e) => e.id),
      quitar: (id) => _filas.removeWhere((e) => ((e) => e.id)(e) == id),
      vaciar: _filas.clear,
    ));
  }

  static final PlanillaProgramacionRepository instance =
      PlanillaProgramacionRepository._internal();

  final List<FilaPlanillaProgramacionModel> _filas = [
    FilaPlanillaProgramacionModel(
      id: 'prog-1',
      proyectoId: 'proyecto-pullmahue',
      etapaId: 'etapa-pullmahue-1',
      casaId: 'casa-071',
      partidaId: 'pasta-muro',
      responsable: 'Mauricio Díaz',
      responsableUsuarioId: 'cal-sup-001',
      fechaInicio: DateTime(2026, 5, 4),
      fechaTermino: DateTime(2026, 5, 6),
      campoExtraNombre: 'Sector',
      campoExtraValor: 'Casa 71',
      meta: '3 días por casa',
      estado: EstadoFilaProgramacion.atrasada,
      celdas: [
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 4),
          valor: '71',
          estado: EstadoCeldaProgramacion.completada,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 5),
          valor: '71',
          estado: EstadoCeldaProgramacion.completada,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 6),
          valor: '71',
          estado: EstadoCeldaProgramacion.completada,
        ),
      ],
    ),
    FilaPlanillaProgramacionModel(
      id: 'prog-2',
      proyectoId: 'proyecto-pullmahue',
      etapaId: 'etapa-pullmahue-1',
      casaId: 'casa-071',
      partidaId: 'aparejo-latex-cielo-muro',
      responsable: 'Pedro Arancibia',
      fechaInicio: DateTime(2026, 5, 7),
      fechaTermino: DateTime(2026, 5, 11),
      campoExtraNombre: 'Sector',
      campoExtraValor: 'Casa 71',
      meta: '5 días por casa',
      estado: EstadoFilaProgramacion.cumplida,
      celdas: [
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 7),
          valor: '71',
          estado: EstadoCeldaProgramacion.completada,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 8),
          valor: '71',
          estado: EstadoCeldaProgramacion.completada,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 9),
          valor: '71',
          estado: EstadoCeldaProgramacion.completada,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 10),
          valor: '71',
          estado: EstadoCeldaProgramacion.completada,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 11),
          valor: '71',
          estado: EstadoCeldaProgramacion.completada,
        ),
      ],
    ),
    FilaPlanillaProgramacionModel(
      id: 'prog-3',
      proyectoId: 'proyecto-pullmahue',
      etapaId: 'etapa-pullmahue-1',
      casaId: 'casa-071',
      partidaId: 'esmalte-cielo-muros',
      responsable: 'Pepe Mujica',
      fechaInicio: DateTime(2026, 5, 12),
      fechaTermino: DateTime(2026, 5, 16),
      campoExtraNombre: 'Sector',
      campoExtraValor: 'Casa 71',
      meta: '5 días por casa',
      estado: EstadoFilaProgramacion.enCurso,
      celdas: [
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 12),
          valor: '71',
          estado: EstadoCeldaProgramacion.completada,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 13),
          valor: '71',
          estado: EstadoCeldaProgramacion.completada,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 14),
          valor: '71',
          estado: EstadoCeldaProgramacion.enProceso,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 15),
          valor: '71',
          estado: EstadoCeldaProgramacion.programada,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 16),
          valor: '71',
          estado: EstadoCeldaProgramacion.programada,
        ),
      ],
    ),
    FilaPlanillaProgramacionModel(
      id: 'prog-4',
      proyectoId: 'proyecto-pullmahue',
      etapaId: 'etapa-pullmahue-1',
      casaId: 'casa-071',
      partidaId: 'esmalte-maderas',
      responsable: 'Carlos Rivas',
      fechaInicio: DateTime(2026, 5, 17),
      fechaTermino: DateTime(2026, 5, 20),
      campoExtraNombre: 'Sector',
      campoExtraValor: 'Casa 71',
      meta: '4 días por casa',
      estado: EstadoFilaProgramacion.pendiente,
      celdas: [
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 17),
          valor: '71',
          estado: EstadoCeldaProgramacion.programada,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 18),
          valor: '71',
          estado: EstadoCeldaProgramacion.programada,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 19),
          valor: '71',
          estado: EstadoCeldaProgramacion.programada,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 20),
          valor: '71',
          estado: EstadoCeldaProgramacion.programada,
        ),
      ],
    ),
    FilaPlanillaProgramacionModel(
      id: 'prog-5',
      proyectoId: 'proyecto-pullmahue',
      etapaId: 'etapa-pullmahue-1',
      casaId: 'casa-073',
      partidaId: 'pasta-muro',
      responsable: 'Juan Soto',
      fechaInicio: DateTime(2026, 5, 7),
      fechaTermino: DateTime(2026, 5, 9),
      campoExtraNombre: 'Sector',
      campoExtraValor: 'Casa 73',
      meta: '3 días por casa',
      estado: EstadoFilaProgramacion.cumplida,
      celdas: [
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 7),
          valor: '73',
          estado: EstadoCeldaProgramacion.completada,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 8),
          valor: '73',
          estado: EstadoCeldaProgramacion.completada,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 9),
          valor: '73',
          estado: EstadoCeldaProgramacion.completada,
        ),
      ],
    ),
    FilaPlanillaProgramacionModel(
      id: 'prog-6',
      proyectoId: 'proyecto-pullmahue',
      etapaId: 'etapa-pullmahue-1',
      casaId: 'casa-073',
      partidaId: 'aparejo-latex-cielo-muro',
      responsable: 'René Moreno',
      fechaInicio: DateTime(2026, 5, 10),
      fechaTermino: DateTime(2026, 5, 14),
      campoExtraNombre: 'Sector',
      campoExtraValor: 'Casa 73',
      meta: '5 días por casa',
      estado: EstadoFilaProgramacion.cumplida,
      celdas: [
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 10),
          valor: '73',
          estado: EstadoCeldaProgramacion.completada,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 11),
          valor: '73',
          estado: EstadoCeldaProgramacion.completada,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 12),
          valor: '73',
          estado: EstadoCeldaProgramacion.completada,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 13),
          valor: '73',
          estado: EstadoCeldaProgramacion.completada,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 14),
          valor: '73',
          estado: EstadoCeldaProgramacion.completada,
        ),
      ],
    ),
    FilaPlanillaProgramacionModel(
      id: 'prog-7',
      proyectoId: 'proyecto-pullmahue',
      etapaId: 'etapa-pullmahue-1',
      casaId: 'casa-073',
      partidaId: 'esmalte-cielo-muros',
      responsable: 'Luis Araya',
      fechaInicio: DateTime(2026, 5, 15),
      fechaTermino: DateTime(2026, 5, 19),
      campoExtraNombre: 'Sector',
      campoExtraValor: 'Casa 73',
      meta: '5 días por casa',
      estado: EstadoFilaProgramacion.porVencer,
      celdas: [
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 15),
          valor: '73',
          estado: EstadoCeldaProgramacion.completada,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 16),
          valor: '73',
          estado: EstadoCeldaProgramacion.completada,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 17),
          valor: '73',
          estado: EstadoCeldaProgramacion.enProceso,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 18),
          valor: '73',
          estado: EstadoCeldaProgramacion.programada,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 19),
          valor: '73',
          estado: EstadoCeldaProgramacion.programada,
        ),
      ],
    ),
    FilaPlanillaProgramacionModel(
      id: 'prog-8',
      proyectoId: 'proyecto-pullmahue',
      etapaId: 'etapa-pullmahue-1',
      casaId: 'casa-073',
      partidaId: 'esmalte-maderas',
      responsable: 'Carlos Rivas',
      fechaInicio: DateTime(2026, 5, 20),
      fechaTermino: DateTime(2026, 5, 23),
      campoExtraNombre: 'Sector',
      campoExtraValor: 'Casa 73',
      meta: '4 días por casa',
      estado: EstadoFilaProgramacion.pendiente,
      celdas: [
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 20),
          valor: '73',
          estado: EstadoCeldaProgramacion.programada,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 21),
          valor: '73',
          estado: EstadoCeldaProgramacion.programada,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 22),
          valor: '73',
          estado: EstadoCeldaProgramacion.programada,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 23),
          valor: '73',
          estado: EstadoCeldaProgramacion.programada,
        ),
      ],
    ),
    FilaPlanillaProgramacionModel(
      id: 'prog-9',
      proyectoId: 'proyecto-pullmahue',
      etapaId: 'etapa-pullmahue-1',
      casaId: 'casa-075',
      partidaId: 'pasta-muro',
      responsable: 'Miguel Paredes',
      fechaInicio: DateTime(2026, 5, 10),
      fechaTermino: DateTime(2026, 5, 12),
      campoExtraNombre: 'Sector',
      campoExtraValor: 'Casa 75',
      meta: '3 días por casa',
      estado: EstadoFilaProgramacion.cumplida,
      celdas: [
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 10),
          valor: '75',
          estado: EstadoCeldaProgramacion.completada,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 11),
          valor: '75',
          estado: EstadoCeldaProgramacion.completada,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 12),
          valor: '75',
          estado: EstadoCeldaProgramacion.completada,
        ),
      ],
    ),
    FilaPlanillaProgramacionModel(
      id: 'prog-10',
      proyectoId: 'proyecto-pullmahue',
      etapaId: 'etapa-pullmahue-1',
      casaId: 'casa-075',
      partidaId: 'aparejo-latex-cielo-muro',
      responsable: 'Felipe Contreras',
      fechaInicio: DateTime(2026, 5, 13),
      fechaTermino: DateTime(2026, 5, 17),
      campoExtraNombre: 'Sector',
      campoExtraValor: 'Casa 75',
      meta: '5 días por casa',
      estado: EstadoFilaProgramacion.enCurso,
      celdas: [
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 13),
          valor: '75',
          estado: EstadoCeldaProgramacion.completada,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 14),
          valor: '75',
          estado: EstadoCeldaProgramacion.completada,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 15),
          valor: '75',
          estado: EstadoCeldaProgramacion.enProceso,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 16),
          valor: '75',
          estado: EstadoCeldaProgramacion.programada,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 17),
          valor: '75',
          estado: EstadoCeldaProgramacion.programada,
        ),
      ],
    ),
    FilaPlanillaProgramacionModel(
      id: 'prog-11',
      proyectoId: 'proyecto-pullmahue',
      etapaId: 'etapa-pullmahue-1',
      casaId: 'casa-075',
      partidaId: 'esmalte-cielo-muros',
      responsable: 'Víctor Ibáñez',
      fechaInicio: DateTime(2026, 5, 18),
      fechaTermino: DateTime(2026, 5, 22),
      campoExtraNombre: 'Sector',
      campoExtraValor: 'Casa 75',
      meta: '5 días por casa',
      estado: EstadoFilaProgramacion.pendiente,
      celdas: [
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 18),
          valor: '75',
          estado: EstadoCeldaProgramacion.programada,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 19),
          valor: '75',
          estado: EstadoCeldaProgramacion.programada,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 20),
          valor: '75',
          estado: EstadoCeldaProgramacion.programada,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 21),
          valor: '75',
          estado: EstadoCeldaProgramacion.programada,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 22),
          valor: '75',
          estado: EstadoCeldaProgramacion.programada,
        ),
      ],
    ),
    FilaPlanillaProgramacionModel(
      id: 'prog-12',
      proyectoId: 'proyecto-pullmahue',
      etapaId: 'etapa-pullmahue-1',
      casaId: 'casa-075',
      partidaId: 'esmalte-maderas',
      responsable: 'Carlos Rivas',
      fechaInicio: DateTime(2026, 5, 23),
      fechaTermino: DateTime(2026, 5, 26),
      campoExtraNombre: 'Sector',
      campoExtraValor: 'Casa 75',
      meta: '4 días por casa',
      estado: EstadoFilaProgramacion.pendiente,
      celdas: [
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 23),
          valor: '75',
          estado: EstadoCeldaProgramacion.programada,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 24),
          valor: '75',
          estado: EstadoCeldaProgramacion.programada,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 25),
          valor: '75',
          estado: EstadoCeldaProgramacion.programada,
        ),
        CeldaPlanillaProgramacionModel(
          fecha: DateTime(2026, 5, 26),
          valor: '75',
          estado: EstadoCeldaProgramacion.programada,
        ),
      ],
    ),
  ];

  bool _esMismoDia(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  DateTime _soloFecha(DateTime fecha) {
    return DateTime(fecha.year, fecha.month, fecha.day);
  }

  bool _esMismoMes(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month;
  }

  bool _filaIntersectaMes(
    FilaPlanillaProgramacionModel fila,
    DateTime mesReferencia,
  ) {
    final inicioMes = DateTime(mesReferencia.year, mesReferencia.month, 1);
    final finMes = DateTime(mesReferencia.year, mesReferencia.month + 1, 0);
    return !fila.fechaTermino.isBefore(inicioMes) &&
        !fila.fechaInicio.isAfter(finMes);
  }

  EstadoFilaProgramacion _recalcularEstado({
    required DateTime fechaTermino,
    required List<CeldaPlanillaProgramacionModel> celdas,
  }) {
    final hoy = _soloFecha(DateTime.now());
    final termino = _soloFecha(fechaTermino);

    if (celdas.isNotEmpty &&
        celdas.every(
          (celda) => celda.estado == EstadoCeldaProgramacion.completada,
        )) {
      return EstadoFilaProgramacion.cumplida;
    }

    if (termino.isBefore(hoy)) {
      return EstadoFilaProgramacion.atrasada;
    }

    final porVencer = termino.difference(hoy).inDays <= 2;
    if (porVencer) {
      return EstadoFilaProgramacion.porVencer;
    }

    final tieneMovimiento = celdas.any(
      (celda) =>
          celda.estado == EstadoCeldaProgramacion.enProceso ||
          celda.estado == EstadoCeldaProgramacion.completada ||
          celda.estado == EstadoCeldaProgramacion.observada,
    );
    return tieneMovimiento
        ? EstadoFilaProgramacion.enCurso
        : EstadoFilaProgramacion.pendiente;
  }

  EstadoFilaProgramacion obtenerEstadoVisual(
    FilaPlanillaProgramacionModel fila, {
    DateTime? fechaReferencia,
    DateTime? mesVisible,
  }) {
    if (fila.celdas.isNotEmpty &&
        fila.celdas.every(
          (celda) => celda.estado == EstadoCeldaProgramacion.completada,
        )) {
      return EstadoFilaProgramacion.cumplida;
    }

    final hoy = _soloFecha(fechaReferencia ?? DateTime.now());
    final termino = _soloFecha(fila.fechaTermino);

    if (termino.isBefore(hoy)) {
      return EstadoFilaProgramacion.atrasada;
    }

    if (mesVisible != null && _esMismoMes(termino, mesVisible)) {
      return EstadoFilaProgramacion.porVencer;
    }

    final porVencer = termino.difference(hoy).inDays <= 2;
    if (porVencer) {
      return EstadoFilaProgramacion.porVencer;
    }

    final tieneMovimiento = fila.celdas.any(
      (celda) =>
          celda.estado == EstadoCeldaProgramacion.enProceso ||
          celda.estado == EstadoCeldaProgramacion.completada ||
          celda.estado == EstadoCeldaProgramacion.observada,
    );
    return tieneMovimiento
        ? EstadoFilaProgramacion.enCurso
        : EstadoFilaProgramacion.pendiente;
  }

  List<CeldaPlanillaProgramacionModel> _crearCeldasRango({
    required DateTime fechaInicio,
    required DateTime fechaTermino,
    List<CeldaPlanillaProgramacionModel> existentes = const [],
  }) {
    final celdas = <CeldaPlanillaProgramacionModel>[];
    var cursor = _soloFecha(fechaInicio);
    final termino = _soloFecha(fechaTermino);

    while (!cursor.isAfter(termino)) {
      final existente =
          existentes.cast<CeldaPlanillaProgramacionModel?>().firstWhere(
                (item) => item != null && _esMismoDia(item.fecha, cursor),
                orElse: () => null,
              );
      celdas.add(
        existente ??
            CeldaPlanillaProgramacionModel(
              fecha: cursor,
            ),
      );
      cursor = cursor.add(const Duration(days: 1));
    }

    return celdas;
  }

  List<FilaPlanillaProgramacionModel> obtenerFilas({
    String? proyectoId,
    String? casaId,
  }) {
    final filas = _filas.where((fila) {
      final coincideProyecto =
          proyectoId == null || fila.proyectoId == proyectoId;
      final coincideCasa = casaId == null || fila.casaId == casaId;
      return coincideProyecto && coincideCasa;
    }).toList()
      ..sort((a, b) {
        final inicio = a.fechaInicio.compareTo(b.fechaInicio);
        if (inicio != 0) return inicio;
        return a.id.compareTo(b.id);
      });
    return filas;
  }

  List<FilaPlanillaProgramacionModel> obtenerAlertas({
    String? proyectoId,
    String? casaId,
    DateTime? fechaReferencia,
    DateTime? mesVisible,
  }) {
    return obtenerFilas(proyectoId: proyectoId, casaId: casaId).where(
      (fila) {
        if (mesVisible != null && !_filaIntersectaMes(fila, mesVisible)) {
          return false;
        }
        final estado = obtenerEstadoVisual(
          fila,
          fechaReferencia: fechaReferencia,
          mesVisible: mesVisible,
        );
        return estado == EstadoFilaProgramacion.atrasada ||
            estado == EstadoFilaProgramacion.porVencer;
      },
    ).toList();
  }

  FilaPlanillaProgramacionModel agregarFila({
    required String proyectoId,
    required String casaId,
    required String partidaId,
    required DateTime fechaInicio,
    required DateTime fechaTermino,
    String? etapaId,
    String? responsable,
    String? responsableUsuarioId,
    String? campoExtraNombre,
    String? campoExtraValor,
    String meta = '',
  }) {
    final celdas = _crearCeldasRango(
      fechaInicio: fechaInicio,
      fechaTermino: fechaTermino,
    );
    final fila = FilaPlanillaProgramacionModel(
      id: 'prog-${DateTime.now().microsecondsSinceEpoch}',
      proyectoId: proyectoId,
      etapaId: etapaId,
      casaId: casaId,
      partidaId: partidaId,
      responsable:
          responsable?.trim().isEmpty ?? true ? null : responsable?.trim(),
      responsableUsuarioId: responsableUsuarioId,
      fechaInicio: _soloFecha(fechaInicio),
      fechaTermino: _soloFecha(fechaTermino),
      campoExtraNombre: campoExtraNombre?.trim().isEmpty ?? true
          ? null
          : campoExtraNombre?.trim(),
      campoExtraValor: campoExtraValor?.trim().isEmpty ?? true
          ? null
          : campoExtraValor?.trim(),
      meta: meta.trim(),
      estado: _recalcularEstado(
        fechaTermino: fechaTermino,
        celdas: celdas,
      ),
      celdas: celdas,
    );
    _filas.add(fila);
    notifyListeners();
    return fila;
  }

  bool actualizarFila({
    required String filaId,
    String? proyectoId,
    String? casaId,
    String? partidaId,
    Object? etapaId = _valorNoDefinidoEtapaPlanilla,
    required DateTime fechaInicio,
    required DateTime fechaTermino,
    String? responsable,
    String? responsableUsuarioId,
    String? campoExtraNombre,
    String? campoExtraValor,
    String? meta,
  }) {
    final index = _filas.indexWhere((fila) => fila.id == filaId);
    if (index < 0) return false;
    final actual = _filas[index];
    final celdas = _crearCeldasRango(
      fechaInicio: fechaInicio,
      fechaTermino: fechaTermino,
      existentes: actual.celdas,
    );
    _filas[index] = actual.copyWith(
      proyectoId: proyectoId ?? actual.proyectoId,
      casaId: casaId ?? actual.casaId,
      partidaId: partidaId ?? actual.partidaId,
      etapaId:
          etapaId == _valorNoDefinidoEtapaPlanilla ? actual.etapaId : etapaId,
      fechaInicio: _soloFecha(fechaInicio),
      fechaTermino: _soloFecha(fechaTermino),
      responsable: responsable,
      responsableUsuarioId: responsableUsuarioId,
      campoExtraNombre: campoExtraNombre,
      campoExtraValor: campoExtraValor,
      meta: meta,
      estado: _recalcularEstado(
        fechaTermino: fechaTermino,
        celdas: celdas,
      ),
      celdas: celdas,
    );
    notifyListeners();
    return true;
  }

  bool actualizarCelda({
    required String filaId,
    required DateTime fecha,
    required String valor,
    required EstadoCeldaProgramacion estado,
  }) {
    final index = _filas.indexWhere((fila) => fila.id == filaId);
    if (index < 0) return false;
    final actual = _filas[index];
    final celdas = actual.celdas
        .map(
          (celda) => _esMismoDia(celda.fecha, fecha)
              ? celda.copyWith(
                  valor: valor.trim(),
                  estado: estado,
                )
              : celda,
        )
        .toList(growable: false);
    _filas[index] = actual.copyWith(
      estado: _recalcularEstado(
        fechaTermino: actual.fechaTermino,
        celdas: celdas,
      ),
      celdas: celdas,
    );
    notifyListeners();
    return true;
  }

  bool eliminarFila(String filaId) {
    final original = _filas.length;
    _filas.removeWhere((fila) => fila.id == filaId);
    final cambio = original != _filas.length;
    if (cambio) {
      notifyListeners();
    }
    return cambio;
  }
}
