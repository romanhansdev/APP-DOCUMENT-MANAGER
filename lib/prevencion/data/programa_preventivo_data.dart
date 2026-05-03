import 'package:flutter/foundation.dart';

import '../models/programa_preventivo_model.dart';

/// Repositorio en memoria para las actividades del programa preventivo.
class ProgramaPreventivoRepository extends ChangeNotifier {
  ProgramaPreventivoRepository._internal();

  static final ProgramaPreventivoRepository instance =
      ProgramaPreventivoRepository._internal();

  final List<ActividadPreventiva> _actividades = [
    ActividadPreventiva(
      id: 'PP-001',
      obraId: 'obra-001',
      obraNombre: 'Edificio Vista Norte',
      nombreActividad: 'Charla mensual de trabajo en altura',
      descripcion:
          'Actividad preventiva para reforzar uso de líneas de vida y revisión de anclajes.',
      fechaProgramada: DateTime.now().add(const Duration(days: 2)),
      periodoInicio: DateTime(DateTime.now().year, DateTime.now().month, 1),
      periodoFin: DateTime(DateTime.now().year, DateTime.now().month + 1, 0),
      responsable: 'Patricio Salinas',
      estado: EstadoActividadPreventiva.pendiente,
      registradoPor: 'Claudia Navarro',
      frecuencia: FrecuenciaActividadPreventiva.mensual,
      tipo: TipoActividadPreventiva.actividad,
      programaMensualId: 'PM-2026-04-obra-001-a',
      programaMensualNombre: 'Programa mensual abril - Edificio Vista Norte',
      programaMensualMes: DateTime.now().month,
      programaMensualAno: DateTime.now().year,
    ),
    ActividadPreventiva(
      id: 'PP-002',
      obraId: 'obra-001',
      obraNombre: 'Edificio Vista Norte',
      nombreActividad: 'Inspección de señalización de excavación',
      descripcion:
          'Revisión semanal del cierre perimetral y actualización de barreras de control.',
      fechaProgramada: DateTime.now(),
      periodoInicio: DateTime(DateTime.now().year, DateTime.now().month, 1),
      periodoFin: DateTime(DateTime.now().year, DateTime.now().month + 1, 0),
      responsable: 'Daniela Flores',
      estado: EstadoActividadPreventiva.enProceso,
      registradoPor: 'Patricio Salinas',
      frecuencia: FrecuenciaActividadPreventiva.semanal,
      tipo: TipoActividadPreventiva.charlaPlanificada,
      programaMensualId: 'PM-2026-04-obra-001-a',
      programaMensualNombre: 'Programa mensual abril - Edificio Vista Norte',
      programaMensualMes: DateTime.now().month,
      programaMensualAno: DateTime.now().year,
      charlaPlantillaId: 'plantilla-excavaciones',
      charlaPlantillaTema: 'Excavaciones y control del borde de zanja',
      charlaSector: 'Excavaciones - frente norte',
      supervisorIds: ['usr-sup-001'],
      supervisorNombres: ['Daniela Flores'],
    ),
    ActividadPreventiva(
      id: 'PP-003',
      obraId: 'obra-002',
      obraNombre: 'Condominio Parque Sur',
      nombreActividad: 'Campaña de hidratación',
      descripcion:
          'Entrega de agua, bloqueador solar y refuerzo de pausas activas en terreno.',
      fechaProgramada: DateTime.now().subtract(const Duration(days: 1)),
      periodoInicio: DateTime(DateTime.now().year, DateTime.now().month, 1),
      periodoFin: DateTime(DateTime.now().year, DateTime.now().month + 1, 0),
      responsable: 'Mauricio Rojas',
      estado: EstadoActividadPreventiva.terminada,
      registradoPor: 'Andrea Pizarro',
      frecuencia: FrecuenciaActividadPreventiva.diaria,
      tipo: TipoActividadPreventiva.actividad,
      programaMensualId: 'PM-2026-04-obra-002-a',
      programaMensualNombre: 'Programa mensual abril - Condominio Parque Sur',
      programaMensualMes: DateTime.now().month,
      programaMensualAno: DateTime.now().year,
    ),
  ];

  List<ActividadPreventiva> get todas {
    final copia = List<ActividadPreventiva>.from(_actividades);
    copia.sort((a, b) => a.fechaProgramada.compareTo(b.fechaProgramada));
    return List.unmodifiable(copia);
  }

  List<ActividadPreventiva> obtenerPorObra(String obraId) {
    return todas.where((item) => item.obraId == obraId).toList();
  }

  ActividadPreventiva? obtenerPorId(String actividadId) {
    for (final actividad in _actividades) {
      if (actividad.id == actividadId) {
        return actividad;
      }
    }
    return null;
  }

  void agregarActividad(ActividadPreventiva actividad) {
    _actividades.add(actividad);
    notifyListeners();
  }

  void agregarActividades(List<ActividadPreventiva> actividades) {
    _actividades.addAll(actividades);
    notifyListeners();
  }

  void actualizarActividad(ActividadPreventiva actividadActualizada) {
    final index =
        _actividades.indexWhere((item) => item.id == actividadActualizada.id);
    if (index == -1) {
      return;
    }

    _actividades[index] = actividadActualizada;
    notifyListeners();
  }

  void actualizarEstadoActividad(
    String actividadId,
    EstadoActividadPreventiva nuevoEstado,
  ) {
    final actividad = obtenerPorId(actividadId);
    if (actividad == null) {
      return;
    }

    actualizarActividad(
      actividad.copyWith(estado: nuevoEstado),
    );
  }

  String generarNuevoId() {
    var correlativoMayor = 0;

    for (final actividad in _actividades) {
      final match = RegExp(r'(\d+)$').firstMatch(actividad.id);
      if (match == null) {
        continue;
      }

      final numero = int.tryParse(match.group(1)!);
      if (numero != null && numero > correlativoMayor) {
        correlativoMayor = numero;
      }
    }

    final siguiente = correlativoMayor + 1;
    return 'PP-${siguiente.toString().padLeft(3, '0')}';
  }

  List<ActividadPreventiva> generarProgramaMensual({
    required String obraId,
    required String obraNombre,
    required String nombreActividad,
    required String descripcion,
    required DateTime fechaBase,
    required String responsable,
    required EstadoActividadPreventiva estado,
    required String registradoPor,
    required FrecuenciaActividadPreventiva frecuencia,
  }) {
    return generarProgramaMensualCompleto(
      obraId: obraId,
      obraNombre: obraNombre,
      periodoPrograma: DateTime(fechaBase.year, fechaBase.month, 1),
      programaMensualNombre:
          'Programa mensual ${_nombreMes(fechaBase.month).toLowerCase()} - $obraNombre',
      registradoPor: registradoPor,
      actividadesPlanificadas: [
        ActividadPreventivaPlan(
          nombreActividad: nombreActividad,
          descripcion: descripcion,
          fechaInicio: fechaBase,
          fechaFin: DateTime(fechaBase.year, fechaBase.month + 1, 0),
          responsable: responsable,
          estado: estado,
          frecuencia: frecuencia,
          tipo: TipoActividadPreventiva.actividad,
        ),
      ],
    );
  }

  List<ActividadPreventiva> generarProgramaPorPeriodo({
    required String obraId,
    required String obraNombre,
    required DateTime periodoInicio,
    required DateTime periodoFin,
    required String programaNombre,
    required String registradoPor,
    required List<ActividadPreventivaPlan> actividadesPlanificadas,
  }) {
    final nombreNormalizado = programaNombre.trim().isEmpty
        ? 'Programa preventivo ${_nombreMes(periodoInicio.month).toLowerCase()} - $obraNombre'
        : programaNombre.trim();
    final programaId =
        'PPROG-${periodoInicio.year}-${periodoInicio.month.toString().padLeft(2, '0')}-$obraId-${nombreNormalizado.hashCode.abs()}';
    var correlativoMayor = _obtenerCorrelativoMayor();
    final actividades = <ActividadPreventiva>[];

    for (final plan in actividadesPlanificadas) {
      final fechaInicio = _ajustarFechaAlPeriodo(
        fecha: plan.fechaInicio,
        periodoInicio: periodoInicio,
        periodoFin: periodoFin,
      );
      final fechaFin = _ajustarFechaAlPeriodo(
        fecha: plan.fechaFin,
        periodoInicio: periodoInicio,
        periodoFin: periodoFin,
      );
      final fechas = _generarFechasEnPeriodo(
        fechaInicio: fechaInicio,
        fechaFin: fechaFin.isBefore(fechaInicio) ? fechaInicio : fechaFin,
        frecuencia: plan.frecuencia,
      );

      for (final fecha in fechas) {
        correlativoMayor += 1;
        actividades.add(
          ActividadPreventiva(
            id: 'PP-${correlativoMayor.toString().padLeft(3, '0')}',
            obraId: obraId,
            obraNombre: obraNombre,
            nombreActividad: plan.nombreActividad,
            descripcion: plan.descripcion,
            fechaProgramada: fecha,
            responsable: plan.responsable,
            estado: plan.estado,
            registradoPor: registradoPor,
            frecuencia: plan.frecuencia,
            tipo: plan.tipo,
            periodoInicio: periodoInicio,
            periodoFin: periodoFin,
            programaMensualId: programaId,
            programaMensualNombre: nombreNormalizado,
            programaMensualMes: periodoInicio.month,
            programaMensualAno: periodoInicio.year,
            charlaPlantillaId: plan.charlaPlantillaId,
            charlaPlantillaTema: plan.charlaPlantillaTema,
            charlaSector: plan.charlaSector,
            supervisorIds: List<String>.from(plan.supervisorIds),
            supervisorNombres: List<String>.from(plan.supervisorNombres),
          ),
        );
      }
    }

    return actividades;
  }

  ActividadPreventiva crearActividadExtraordinaria({
    required String obraId,
    required String obraNombre,
    required String nombreActividad,
    required String descripcion,
    required DateTime fecha,
    required String responsable,
    required EstadoActividadPreventiva estado,
    required String registradoPor,
    required TipoActividadPreventiva tipo,
    String? charlaPlantillaId,
    String? charlaPlantillaTema,
    String? charlaSector,
    List<String> supervisorIds = const [],
    List<String> supervisorNombres = const [],
  }) {
    return ActividadPreventiva(
      id: generarNuevoId(),
      obraId: obraId,
      obraNombre: obraNombre,
      nombreActividad: nombreActividad,
      descripcion: descripcion,
      fechaProgramada: fecha,
      responsable: responsable,
      estado: estado,
      registradoPor: registradoPor,
      frecuencia: FrecuenciaActividadPreventiva.extraordinaria,
      tipo: tipo,
      periodoInicio: fecha,
      periodoFin: fecha,
      programaMensualId:
          'PEX-${fecha.year}-${fecha.month.toString().padLeft(2, '0')}-$obraId',
      programaMensualNombre: 'Actividad extraordinaria',
      programaMensualMes: fecha.month,
      programaMensualAno: fecha.year,
      charlaPlantillaId: charlaPlantillaId,
      charlaPlantillaTema: charlaPlantillaTema,
      charlaSector: charlaSector,
      supervisorIds: supervisorIds,
      supervisorNombres: supervisorNombres,
    );
  }

  List<ActividadPreventiva> generarProgramaMensualCompleto({
    required String obraId,
    required String obraNombre,
    required DateTime periodoPrograma,
    required String programaMensualNombre,
    required String registradoPor,
    required List<ActividadPreventivaPlan> actividadesPlanificadas,
  }) {
    return generarProgramaPorPeriodo(
      obraId: obraId,
      obraNombre: obraNombre,
      periodoInicio: DateTime(periodoPrograma.year, periodoPrograma.month, 1),
      periodoFin: DateTime(periodoPrograma.year, periodoPrograma.month + 1, 0),
      programaNombre: programaMensualNombre,
      registradoPor: registradoPor,
      actividadesPlanificadas: actividadesPlanificadas,
    );
  }

  int estimarCantidadActividades({
    required DateTime fechaInicio,
    required DateTime fechaFin,
    required FrecuenciaActividadPreventiva frecuencia,
  }) {
    return _generarFechasEnPeriodo(
      fechaInicio: fechaInicio,
      fechaFin: fechaFin,
      frecuencia: frecuencia,
    ).length;
  }

  List<ActividadPreventiva> obtenerPorRango({
    required DateTime inicio,
    required DateTime fin,
    String? obraId,
  }) {
    final base = obraId == null ? todas : obtenerPorObra(obraId);
    return base.where((item) {
      final fecha = DateTime(
        item.fechaProgramada.year,
        item.fechaProgramada.month,
        item.fechaProgramada.day,
      );
      return !fecha.isBefore(inicio) && !fecha.isAfter(fin);
    }).toList();
  }

  List<DateTime> _generarFechasEnPeriodo({
    required DateTime fechaInicio,
    required DateTime fechaFin,
    required FrecuenciaActividadPreventiva frecuencia,
  }) {
    final inicio =
        DateTime(fechaInicio.year, fechaInicio.month, fechaInicio.day);
    final fin = DateTime(fechaFin.year, fechaFin.month, fechaFin.day);

    switch (frecuencia) {
      case FrecuenciaActividadPreventiva.mensual:
        final fechas = <DateTime>[];
        var cursor = inicio;
        while (!cursor.isAfter(fin)) {
          fechas.add(cursor);
          final siguienteMes =
              DateTime(cursor.year, cursor.month + 1, cursor.day);
          if (siguienteMes.isAtSameMomentAs(cursor)) {
            break;
          }
          cursor = siguienteMes;
        }
        return fechas;
      case FrecuenciaActividadPreventiva.semanal:
        final fechas = <DateTime>[];
        var cursor = inicio;
        while (!cursor.isAfter(fin)) {
          fechas.add(cursor);
          cursor = cursor.add(const Duration(days: 7));
        }
        return fechas;
      case FrecuenciaActividadPreventiva.diaria:
        final fechas = <DateTime>[];
        var cursor = inicio;
        while (!cursor.isAfter(fin)) {
          fechas.add(cursor);
          cursor = cursor.add(const Duration(days: 1));
        }
        return fechas;
      case FrecuenciaActividadPreventiva.extraordinaria:
        return [inicio];
    }
  }

  DateTime _ajustarFechaAlPeriodo({
    required DateTime fecha,
    required DateTime periodoInicio,
    required DateTime periodoFin,
  }) {
    final ultimoDiaDelMes =
        DateTime(periodoInicio.year, periodoInicio.month + 1, 0).day;
    final dia = fecha.day <= ultimoDiaDelMes ? fecha.day : ultimoDiaDelMes;
    final base = DateTime(periodoInicio.year, periodoInicio.month, dia);
    if (base.isBefore(periodoInicio)) {
      return periodoInicio;
    }
    if (base.isAfter(periodoFin)) {
      return periodoFin;
    }
    return base;
  }

  String _nombreMes(int mes) {
    const meses = [
      'Enero',
      'Febrero',
      'Marzo',
      'Abril',
      'Mayo',
      'Junio',
      'Julio',
      'Agosto',
      'Septiembre',
      'Octubre',
      'Noviembre',
      'Diciembre',
    ];
    return meses[mes - 1];
  }

  int _obtenerCorrelativoMayor() {
    var correlativoMayor = 0;

    for (final actividad in _actividades) {
      final match = RegExp(r'(\d+)$').firstMatch(actividad.id);
      if (match == null) {
        continue;
      }

      final numero = int.tryParse(match.group(1)!);
      if (numero != null && numero > correlativoMayor) {
        correlativoMayor = numero;
      }
    }

    return correlativoMayor;
  }
}
