import 'package:flutter/foundation.dart';

import '../../core/remoto/sincronizador.dart';
import '../models/metricas_seguridad_model.dart';
import '../sync/prevencion_json.dart';

class SeguridadMetricasRepository extends ChangeNotifier {
  SeguridadMetricasRepository._internal() {
    // Los accidentes e incidentes se registran en el servidor (bitácora: no se editan, se anulan).
    Sincronizador.instance.registrar(AdaptadorEntidad(
      modulo: 'prevencion',
      entidad: 'eventos_seguridad',
      limpiarLocal: () {
        _eventos.clear();
        notifyListeners();
      },
      aplicar: (id, datos, anulacion) {
        _eventos.removeWhere((e) => e.id == id);
        if (anulacion == null) _eventos.add(eventoDesdeJson(datos));
        notifyListeners();
      },
    ));
  }

  static final SeguridadMetricasRepository instance =
      SeguridadMetricasRepository._internal();

  final Map<String, int> _dotacionPorObra = const {
    'obra-001': 68,
    'obra-002': 54,
    'obra-003': 41,
  };

  final List<EventoSeguridad> _eventos = [
    EventoSeguridad(
      id: 'SEG-001',
      obraId: 'obra-001',
      fecha: DateTime.now().subtract(const Duration(days: 18)),
      categoria: 'Golpeado por objeto',
      sector: 'Frente norte',
      descripcion: 'Caída de herramienta menor durante maniobra de montaje.',
      severidad: SeveridadEventoSeguridad.conTiempoPerdido,
      diasPerdidos: 2,
    ),
    EventoSeguridad(
      id: 'SEG-002',
      obraId: 'obra-002',
      fecha: DateTime.now().subtract(const Duration(days: 34)),
      categoria: 'Caída mismo nivel',
      sector: 'Patio de acopio',
      descripcion: 'Resbalón por superficie húmeda en traslado de materiales.',
      severidad: SeveridadEventoSeguridad.leve,
    ),
    EventoSeguridad(
      id: 'SEG-003',
      obraId: 'obra-001',
      fecha: DateTime.now().subtract(const Duration(days: 61)),
      categoria: 'Golpeado por objeto',
      sector: 'Nivel 4',
      descripcion:
          'Contacto con material suspendido durante descarga de plataforma.',
      severidad: SeveridadEventoSeguridad.conTiempoPerdido,
      diasPerdidos: 3,
    ),
    EventoSeguridad(
      id: 'SEG-004',
      obraId: 'obra-003',
      fecha: DateTime.now().subtract(const Duration(days: 84)),
      categoria: 'Sobreesfuerzo',
      sector: 'Bodega',
      descripcion: 'Manipulación manual de carga sin apoyo mecánico.',
      severidad: SeveridadEventoSeguridad.leve,
    ),
    EventoSeguridad(
      id: 'SEG-005',
      obraId: 'obra-002',
      fecha: DateTime.now().subtract(const Duration(days: 117)),
      categoria: 'Caída distinto nivel',
      sector: 'Escalera interior',
      descripcion:
          'Descenso por escala con apoyo deficiente y sin tres puntos de contacto.',
      severidad: SeveridadEventoSeguridad.grave,
      diasPerdidos: 9,
    ),
    EventoSeguridad(
      id: 'SEG-006',
      obraId: 'obra-003',
      fecha: DateTime.now().subtract(const Duration(days: 149)),
      categoria: 'Contacto eléctrico',
      sector: 'Sala técnica',
      descripcion:
          'Exposición a conductor energizado durante revisión correctiva.',
      severidad: SeveridadEventoSeguridad.conTiempoPerdido,
      diasPerdidos: 4,
    ),
    EventoSeguridad(
      id: 'SEG-007',
      obraId: 'obra-001',
      fecha: DateTime.now().subtract(const Duration(days: 182)),
      categoria: 'Golpeado por objeto',
      sector: 'Losa primer piso',
      descripcion: 'Proyección de partícula en corte metálico sin pantalla.',
      severidad: SeveridadEventoSeguridad.leve,
    ),
    EventoSeguridad(
      id: 'SEG-008',
      obraId: 'obra-002',
      fecha: DateTime.now().subtract(const Duration(days: 213)),
      categoria: 'Atrapamiento',
      sector: 'Zona de moldajes',
      descripcion: 'Atrapamiento menor de mano en ajuste de moldaje.',
      severidad: SeveridadEventoSeguridad.conTiempoPerdido,
      diasPerdidos: 5,
    ),
  ];

  List<EventoSeguridad> obtenerPorObras(List<String> obraIds) {
    final ids = obraIds.toSet();
    final eventos = _eventos.where((evento) => ids.contains(evento.obraId));
    final copia = List<EventoSeguridad>.from(eventos);
    copia.sort((a, b) => b.fecha.compareTo(a.fecha));
    return List.unmodifiable(copia);
  }

  SeguridadDashboardResumen construirDashboard(List<String> obraIds) {
    final eventos = obtenerPorObras(obraIds);
    final dotacionTotal = obraIds.fold<int>(
      0,
      (suma, obraId) => suma + (_dotacionPorObra[obraId] ?? 0),
    );
    final fechaUltimoAccidente = eventos.isEmpty ? null : eventos.first.fecha;
    final diasSinAccidentes = _calcularDiasSinAccidentes(fechaUltimoAccidente);
    final conTiempoPerdido =
        eventos.where((evento) => evento.diasPerdidos > 0).length;
    final graves = eventos
        .where((evento) => evento.severidad == SeveridadEventoSeguridad.grave)
        .length;
    final diasPerdidos = eventos.fold<int>(
      0,
      (suma, evento) => suma + evento.diasPerdidos,
    );
    final tasa =
        dotacionTotal == 0 ? 0.0 : (eventos.length / dotacionTotal) * 100;

    final categorias = <String, int>{};
    for (final evento in eventos) {
      categorias.update(
        evento.categoria,
        (actual) => actual + 1,
        ifAbsent: () => 1,
      );
    }

    final categoriasOrdenadas = categorias.entries.toList()
      ..sort((a, b) {
        final total = b.value.compareTo(a.value);
        if (total != 0) {
          return total;
        }
        return a.key.compareTo(b.key);
      });

    final categoriaMasRecurrente = categoriasOrdenadas.isEmpty
        ? 'Sin registros'
        : categoriasOrdenadas.first.key;
    final repeticionesCategoria =
        categoriasOrdenadas.isEmpty ? 0 : categoriasOrdenadas.first.value;

    final categoriasRecurrentes = categoriasOrdenadas
        .map(
          (entry) => CategoriaAccidenteResumen(
            categoria: entry.key,
            total: entry.value,
            participacion: eventos.isEmpty ? 0 : entry.value / eventos.length,
          ),
        )
        .toList();

    final resumenPorObra = obraIds
        .map((obraId) => _construirResumenObra(obraId, eventos))
        .toList()
      ..sort((a, b) => b.accidentes.compareTo(a.accidentes));

    return SeguridadDashboardResumen(
      diasSinAccidentes: diasSinAccidentes,
      accidentesRegistrados: eventos.length,
      accidentesConTiempoPerdido: conTiempoPerdido,
      accidentesGraves: graves,
      diasPerdidos: diasPerdidos,
      dotacionTotal: dotacionTotal,
      tasaAccidentabilidad: tasa,
      fechaUltimoAccidente: fechaUltimoAccidente,
      categoriaMasRecurrente: categoriaMasRecurrente,
      repeticionesCategoria: repeticionesCategoria,
      tendenciaMensual: _construirTendenciaMensual(
        eventos: eventos,
        dotacionTotal: dotacionTotal,
      ),
      categoriasRecurrentes: categoriasRecurrentes,
      resumenPorObra: resumenPorObra,
    );
  }

  ObraMetricasSeguridad _construirResumenObra(
    String obraId,
    List<EventoSeguridad> eventos,
  ) {
    final eventosObra = eventos.where((evento) => evento.obraId == obraId);
    final lista = eventosObra.toList()
      ..sort((a, b) => b.fecha.compareTo(a.fecha));
    final fechaUltimoAccidente = lista.isEmpty ? null : lista.first.fecha;
    final accidentes = lista.length;
    final conTiempoPerdido =
        lista.where((evento) => evento.diasPerdidos > 0).length;
    final diasPerdidos = lista.fold<int>(
      0,
      (suma, evento) => suma + evento.diasPerdidos,
    );
    final dotacion = _dotacionPorObra[obraId] ?? 0;
    final tasa = dotacion == 0 ? 0.0 : (accidentes / dotacion) * 100;

    return ObraMetricasSeguridad(
      obraId: obraId,
      accidentes: accidentes,
      conTiempoPerdido: conTiempoPerdido,
      diasSinAccidentes: _calcularDiasSinAccidentes(fechaUltimoAccidente),
      diasPerdidos: diasPerdidos,
      tasaAccidentabilidad: tasa,
      fechaUltimoAccidente: fechaUltimoAccidente,
    );
  }

  List<PuntoTendenciaSeguridad> _construirTendenciaMensual({
    required List<EventoSeguridad> eventos,
    required int dotacionTotal,
  }) {
    final ahora = DateTime.now();
    final puntos = <PuntoTendenciaSeguridad>[];

    for (var offset = 5; offset >= 0; offset--) {
      final referencia = DateTime(ahora.year, ahora.month - offset, 1);
      final accidentes = eventos.where((evento) {
        return evento.fecha.year == referencia.year &&
            evento.fecha.month == referencia.month;
      }).length;

      puntos.add(
        PuntoTendenciaSeguridad(
          etiqueta: _etiquetaMes(referencia.month),
          accidentes: accidentes,
          tasa: dotacionTotal == 0 ? 0.0 : (accidentes / dotacionTotal) * 100,
        ),
      );
    }

    return puntos;
  }

  int _calcularDiasSinAccidentes(DateTime? fechaUltimoAccidente) {
    if (fechaUltimoAccidente == null) {
      return 0;
    }

    final hoy = _soloFecha(DateTime.now());
    final fecha = _soloFecha(fechaUltimoAccidente);
    return hoy.difference(fecha).inDays;
  }

  DateTime _soloFecha(DateTime fecha) {
    return DateTime(fecha.year, fecha.month, fecha.day);
  }

  String _etiquetaMes(int month) {
    const meses = [
      'Ene',
      'Feb',
      'Mar',
      'Abr',
      'May',
      'Jun',
      'Jul',
      'Ago',
      'Sep',
      'Oct',
      'Nov',
      'Dic',
    ];

    return meses[month - 1];
  }
}
