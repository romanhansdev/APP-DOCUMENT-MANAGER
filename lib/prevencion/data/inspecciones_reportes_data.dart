import 'package:flutter/foundation.dart';

import '../models/inspeccion_reporte_model.dart';

class InspeccionesReportesRepository extends ChangeNotifier {
  InspeccionesReportesRepository._internal();

  static final InspeccionesReportesRepository instance =
      InspeccionesReportesRepository._internal();

  final List<InspeccionReporte> _inspecciones = [
    InspeccionReporte(
      id: 'IR-001',
      obraId: 'obra-001',
      obraNombre: 'Edificio Vista Norte',
      registradoPor: 'Patricio Salinas',
      inspector: 'Patricio Salinas',
      sector: 'Excavaciones - frente norte',
      tipo: TipoInspeccion.rutina,
      resultado: ResultadoInspeccion.conObservaciones,
      descripcionGeneral:
          'Se revisa borde de excavación, señalización y tránsito de maquinaria durante turno mañana.',
      accionesInmediatas:
          'Reforzar cierre perimetral y restringir tránsito peatonal por pasillo oriente.',
      comentario:
          'Se detectan dos puntos con señalización insuficiente en cambio de turno.',
      checklist: [
        ItemChecklistInspeccion(
          titulo: 'Señalización visible en accesos',
          cumplido: true,
        ),
        ItemChecklistInspeccion(
          titulo: 'Barreras físicas instaladas',
          cumplido: false,
        ),
        ItemChecklistInspeccion(
          titulo: 'Ruta peatonal segregada',
          cumplido: false,
        ),
        ItemChecklistInspeccion(
          titulo: 'Uso correcto de EPP',
          cumplido: true,
        ),
      ],
      fecha: DateTime.now().subtract(const Duration(hours: 3)),
      estado: EstadoInspeccion.enSeguimiento,
    ),
    InspeccionReporte(
      id: 'IR-002',
      obraId: 'obra-001',
      obraNombre: 'Edificio Vista Norte',
      registradoPor: 'Daniela Flores',
      inspector: 'Daniela Flores',
      sector: 'Bodega central',
      tipo: TipoInspeccion.cierreDiario,
      resultado: ResultadoInspeccion.conforme,
      descripcionGeneral:
          'Inspección de orden, limpieza y almacenamiento al cierre del turno.',
      accionesInmediatas:
          'Mantener segregación de residuos y checklist de herramientas al final de la jornada.',
      comentario: 'Sector queda liberado sin hallazgos críticos.',
      checklist: [
        ItemChecklistInspeccion(
          titulo: 'Pasillos despejados',
          cumplido: true,
        ),
        ItemChecklistInspeccion(
          titulo: 'Extintor accesible',
          cumplido: true,
        ),
        ItemChecklistInspeccion(
          titulo: 'Tablero eléctrico protegido',
          cumplido: true,
        ),
        ItemChecklistInspeccion(
          titulo: 'Materiales correctamente apilados',
          cumplido: true,
        ),
      ],
      fecha: DateTime.now().subtract(const Duration(days: 1, hours: 1)),
      comentarioCierre:
          'Cierre validado al final del turno con sector despejado y checklist conforme.',
      cerradoPor: 'Daniela Flores',
      fechaCierre: DateTime.now().subtract(const Duration(days: 1)),
      estado: EstadoInspeccion.cerrada,
    ),
    InspeccionReporte(
      id: 'IR-003',
      obraId: 'obra-002',
      obraNombre: 'Condominio Parque Sur',
      registradoPor: 'Andrea Pizarro',
      inspector: 'Andrea Pizarro',
      sector: 'Subterráneo - sala técnica',
      tipo: TipoInspeccion.extraordinaria,
      resultado: ResultadoInspeccion.critica,
      descripcionGeneral:
          'Revisión especial por intervención eléctrica y acceso no autorizado a zona técnica.',
      accionesInmediatas:
          'Cerrar ingreso, reforzar bloqueo y repetir charla preventiva al equipo de apoyo.',
      comentario: 'Se requiere nueva verificación antes de reabrir el sector.',
      checklist: [
        ItemChecklistInspeccion(
          titulo: 'Bloqueo físico instalado',
          cumplido: false,
        ),
        ItemChecklistInspeccion(
          titulo: 'Señalética de alto riesgo',
          cumplido: true,
        ),
        ItemChecklistInspeccion(
          titulo: 'Control de acceso por supervisor',
          cumplido: false,
        ),
        ItemChecklistInspeccion(
          titulo: 'Registro de intervención actualizado',
          cumplido: true,
        ),
      ],
      fecha: DateTime.now().subtract(const Duration(minutes: 45)),
      estado: EstadoInspeccion.abierta,
    ),
  ];

  List<InspeccionReporte> get todas {
    final copia = List<InspeccionReporte>.from(_inspecciones);
    copia.sort((a, b) => b.fecha.compareTo(a.fecha));
    return List.unmodifiable(copia);
  }

  List<InspeccionReporte> obtenerPorObra(String obraId) {
    return todas.where((inspeccion) => inspeccion.obraId == obraId).toList();
  }

  int get total => _inspecciones.length;

  int get abiertas => _inspecciones
      .where((inspeccion) => inspeccion.estado != EstadoInspeccion.cerrada)
      .length;

  int get criticas => _inspecciones
      .where(
        (inspeccion) => inspeccion.resultado == ResultadoInspeccion.critica,
      )
      .length;

  int get conFotos => _inspecciones
      .where((inspeccion) => inspeccion.fotoPaths.isNotEmpty)
      .length;

  String generarNuevoId() {
    var correlativoMayor = 0;

    for (final inspeccion in _inspecciones) {
      final match = RegExp(r'(\d+)$').firstMatch(inspeccion.id);
      if (match == null) {
        continue;
      }

      final numero = int.tryParse(match.group(1)!);
      if (numero != null && numero > correlativoMayor) {
        correlativoMayor = numero;
      }
    }

    final siguiente = correlativoMayor + 1;
    return 'IR-${siguiente.toString().padLeft(3, '0')}';
  }

  void agregarInspeccion(InspeccionReporte inspeccion) {
    _inspecciones.add(inspeccion);
    notifyListeners();
  }

  void avanzarEstado(String inspeccionId) {
    for (final inspeccion in _inspecciones) {
      if (inspeccion.id == inspeccionId) {
        switch (inspeccion.estado) {
          case EstadoInspeccion.abierta:
            inspeccion.estado = EstadoInspeccion.enSeguimiento;
            break;
          case EstadoInspeccion.enSeguimiento:
            inspeccion.estado = EstadoInspeccion.cerrada;
            break;
          case EstadoInspeccion.cerrada:
            return;
        }

        notifyListeners();
        return;
      }
    }
  }

  void pasarASeguimiento(String inspeccionId) {
    for (final inspeccion in _inspecciones) {
      if (inspeccion.id == inspeccionId &&
          inspeccion.estado == EstadoInspeccion.abierta) {
        inspeccion.estado = EstadoInspeccion.enSeguimiento;
        notifyListeners();
        return;
      }
    }
  }

  void cerrarInspeccion(
    String inspeccionId, {
    required String comentarioCierre,
    required String cerradoPor,
    List<String> evidenciaCierrePaths = const [],
    DateTime? fechaCierre,
  }) {
    for (final inspeccion in _inspecciones) {
      if (inspeccion.id == inspeccionId) {
        inspeccion.estado = EstadoInspeccion.cerrada;
        inspeccion.comentarioCierre = comentarioCierre;
        inspeccion.cerradoPor = cerradoPor;
        inspeccion.fechaCierre = fechaCierre ?? DateTime.now();
        inspeccion.evidenciaCierrePaths =
            List<String>.from(evidenciaCierrePaths);
        notifyListeners();
        return;
      }
    }
  }

  void eliminarInspeccion(String inspeccionId) {
    _inspecciones.removeWhere(
      (inspeccion) => inspeccion.id == inspeccionId,
    );
    notifyListeners();
  }
}
