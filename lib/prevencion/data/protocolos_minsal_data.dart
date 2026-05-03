import 'package:flutter/foundation.dart';

import '../models/protocolo_minsal_model.dart';

/// Repositorio en memoria para el checklist de protocolos MINSAL por obra.
class ProtocolosMinsalRepository extends ChangeNotifier {
  ProtocolosMinsalRepository._internal();

  static final ProtocolosMinsalRepository instance =
      ProtocolosMinsalRepository._internal();

  final List<ProtocoloMinsalRegistro> _protocolos = [
    ProtocoloMinsalRegistro(
      id: 'MINSAL-001',
      obraId: 'obra-001',
      obraNombre: 'Edificio Vista Norte',
      nombre: 'PREXOR',
      estado: EstadoProtocoloMinsal.enProceso,
      observacion:
          'Se levantó revisión de ruido y falta reforzar evidencia de inducción.',
      fechaRevision: DateTime.now().subtract(const Duration(days: 2)),
      responsable: 'Patricio Salinas',
      registradoPor: 'Patricio Salinas',
      periodicidadActual: PeriodicidadProtocoloMinsal.mensual,
    ),
    ProtocoloMinsalRegistro(
      id: 'MINSAL-002',
      obraId: 'obra-001',
      obraNombre: 'Edificio Vista Norte',
      nombre: 'TMERT',
      estado: EstadoProtocoloMinsal.pendiente,
      observacion:
          'Pendiente actualización de matriz por cuadrilla de moldajes.',
      fechaRevision: DateTime.now().subtract(const Duration(days: 4)),
      responsable: 'Daniela Flores',
      registradoPor: 'Patricio Salinas',
      periodicidadActual: PeriodicidadProtocoloMinsal.diaria,
    ),
    ProtocoloMinsalRegistro(
      id: 'MINSAL-003',
      obraId: 'obra-001',
      obraNombre: 'Edificio Vista Norte',
      nombre: 'Radiación UV',
      estado: EstadoProtocoloMinsal.cumplido,
      observacion: 'Estación de hidratación y entrega de bloqueador al día.',
      fechaRevision: DateTime.now().subtract(const Duration(days: 1)),
      responsable: 'Daniela Flores',
      registradoPor: 'Patricio Salinas',
      periodicidadActual: PeriodicidadProtocoloMinsal.diaria,
    ),
    ProtocoloMinsalRegistro(
      id: 'MINSAL-004',
      obraId: 'obra-002',
      obraNombre: 'Condominio Parque Sur',
      nombre: 'PREXOR',
      estado: EstadoProtocoloMinsal.pendiente,
      observacion: 'Pendiente programar medición con apoyo externo.',
      fechaRevision: DateTime.now().subtract(const Duration(days: 5)),
      responsable: 'Andrea Pizarro',
      registradoPor: 'Andrea Pizarro',
      periodicidadActual: PeriodicidadProtocoloMinsal.mensual,
    ),
    ProtocoloMinsalRegistro(
      id: 'MINSAL-005',
      obraId: 'obra-002',
      obraNombre: 'Condominio Parque Sur',
      nombre: 'TMERT',
      estado: EstadoProtocoloMinsal.enProceso,
      observacion: 'Se está cerrando la revisión de manipulación de sacos.',
      fechaRevision: DateTime.now().subtract(const Duration(days: 1)),
      responsable: 'Mauricio Rojas',
      registradoPor: 'Andrea Pizarro',
      periodicidadActual: PeriodicidadProtocoloMinsal.diaria,
    ),
    ProtocoloMinsalRegistro(
      id: 'MINSAL-006',
      obraId: 'obra-002',
      obraNombre: 'Condominio Parque Sur',
      nombre: 'Radiación UV',
      estado: EstadoProtocoloMinsal.cumplido,
      observacion:
          'Campaña preventiva vigente y controles visibles en terreno.',
      fechaRevision: DateTime.now().subtract(const Duration(days: 2)),
      responsable: 'Mauricio Rojas',
      registradoPor: 'Andrea Pizarro',
      periodicidadActual: PeriodicidadProtocoloMinsal.mensual,
    ),
    ProtocoloMinsalRegistro(
      id: 'MINSAL-007',
      obraId: 'obra-003',
      obraNombre: 'Centro Logístico Los Boldos',
      nombre: 'PREXOR',
      estado: EstadoProtocoloMinsal.enProceso,
      observacion: 'En revisión el mapa de exposición del frente logístico.',
      fechaRevision: DateTime.now().subtract(const Duration(days: 3)),
      responsable: 'Andrea Pizarro',
      registradoPor: 'Andrea Pizarro',
      periodicidadActual: PeriodicidadProtocoloMinsal.mensual,
    ),
    ProtocoloMinsalRegistro(
      id: 'MINSAL-008',
      obraId: 'obra-003',
      obraNombre: 'Centro Logístico Los Boldos',
      nombre: 'TMERT',
      estado: EstadoProtocoloMinsal.pendiente,
      observacion: 'Pendiente observación ergonómica del picking manual.',
      fechaRevision: DateTime.now().subtract(const Duration(days: 6)),
      responsable: 'Andrea Pizarro',
      registradoPor: 'Andrea Pizarro',
      periodicidadActual: PeriodicidadProtocoloMinsal.diaria,
    ),
    ProtocoloMinsalRegistro(
      id: 'MINSAL-009',
      obraId: 'obra-003',
      obraNombre: 'Centro Logístico Los Boldos',
      nombre: 'Radiación UV',
      estado: EstadoProtocoloMinsal.cumplido,
      observacion: 'Sombras operativas y control de exposición implementado.',
      fechaRevision: DateTime.now().subtract(const Duration(days: 1)),
      responsable: 'Andrea Pizarro',
      registradoPor: 'Andrea Pizarro',
      periodicidadActual: PeriodicidadProtocoloMinsal.mensual,
    ),
  ];

  late final List<HistorialProtocoloMinsalRegistro> _historial =
      _crearHistorialInicial();

  List<ProtocoloMinsalRegistro> get todos {
    final copia = List<ProtocoloMinsalRegistro>.from(_protocolos);
    copia.sort((a, b) => a.nombre.compareTo(b.nombre));
    return List.unmodifiable(copia);
  }

  List<ProtocoloMinsalRegistro> obtenerPorObra(String obraId) {
    return todos.where((item) => item.obraId == obraId).toList();
  }

  ProtocoloMinsalRegistro? obtenerPorId(String protocoloId) {
    for (final protocolo in _protocolos) {
      if (protocolo.id == protocoloId) {
        return protocolo;
      }
    }
    return null;
  }

  List<HistorialProtocoloMinsalRegistro> get historial {
    final copia = List<HistorialProtocoloMinsalRegistro>.from(_historial);
    copia.sort((a, b) => b.fechaRevision.compareTo(a.fechaRevision));
    return List.unmodifiable(copia);
  }

  List<HistorialProtocoloMinsalRegistro> obtenerHistorialPorObra(
      String obraId) {
    return historial.where((item) => item.obraId == obraId).toList();
  }

  void registrarRevision({
    required ProtocoloMinsalRegistro registroActualizado,
    required PeriodicidadProtocoloMinsal periodicidad,
  }) {
    final index =
        _protocolos.indexWhere((item) => item.id == registroActualizado.id);
    if (index == -1) {
      return;
    }

    final actualizado = registroActualizado.copyWith(
      periodicidadActual: periodicidad,
    );
    _protocolos[index] = actualizado;
    _historial.add(
      HistorialProtocoloMinsalRegistro(
        id: _generarNuevoHistorialId(),
        protocoloId: actualizado.id,
        obraId: actualizado.obraId,
        obraNombre: actualizado.obraNombre,
        nombre: actualizado.nombre,
        estado: actualizado.estado,
        observacion: actualizado.observacion,
        fechaRevision: actualizado.fechaRevision,
        responsable: actualizado.responsable,
        registradoPor: actualizado.registradoPor,
        periodicidad: periodicidad,
      ),
    );
    notifyListeners();
  }

  List<HistorialProtocoloMinsalRegistro> _crearHistorialInicial() {
    final historial = <HistorialProtocoloMinsalRegistro>[];
    for (final registro in _protocolos) {
      historial.add(
        HistorialProtocoloMinsalRegistro(
          id: 'HIST-MINSAL-${(historial.length + 1).toString().padLeft(3, '0')}',
          protocoloId: registro.id,
          obraId: registro.obraId,
          obraNombre: registro.obraNombre,
          nombre: registro.nombre,
          estado: registro.estado,
          observacion: registro.observacion,
          fechaRevision: registro.fechaRevision,
          responsable: registro.responsable,
          registradoPor: registro.registradoPor,
          periodicidad: registro.periodicidadSegura,
        ),
      );
    }
    return historial;
  }

  String _generarNuevoHistorialId() {
    return 'HIST-MINSAL-${(_historial.length + 1).toString().padLeft(3, '0')}';
  }
}
