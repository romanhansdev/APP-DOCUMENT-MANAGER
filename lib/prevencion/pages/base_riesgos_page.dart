import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/prevencion_session.dart';
import '../data/riesgos_data.dart';
import '../models/riesgo_model.dart';
import 'riesgo_detalle_page.dart';

enum PeriodoBaseRiesgo {
  diario,
  semanal,
  mensual,
}

extension PeriodoBaseRiesgoX on PeriodoBaseRiesgo {
  String get etiqueta {
    switch (this) {
      case PeriodoBaseRiesgo.diario:
        return 'Diario';
      case PeriodoBaseRiesgo.semanal:
        return 'Semanal';
      case PeriodoBaseRiesgo.mensual:
        return 'Mensual';
    }
  }
}

class BaseRiesgosPage extends StatefulWidget {
  const BaseRiesgosPage({super.key});

  @override
  State<BaseRiesgosPage> createState() => _BaseRiesgosPageState();
}

class _BaseRiesgosPageState extends State<BaseRiesgosPage> {
  final RiesgosRepository _repository = RiesgosRepository.instance;
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy - HH:mm');

  PeriodoBaseRiesgo _periodoSeleccionado = PeriodoBaseRiesgo.semanal;

  @override
  void initState() {
    super.initState();
    _repository.addListener(_refrescarPantalla);
  }

  @override
  void dispose() {
    _repository.removeListener(_refrescarPantalla);
    super.dispose();
  }

  void _refrescarPantalla() {
    if (mounted) {
      setState(() {});
    }
  }

  List<Riesgo> _riesgosBase() {
    final obraId = PrevencionSession.instance.obraActivaId;
    if (obraId == null) {
      return _repository.todos;
    }

    return _repository.obtenerPorObra(obraId);
  }

  bool _estaDentroDelPeriodo(DateTime fecha, PeriodoBaseRiesgo periodo) {
    final ahora = DateTime.now();

    switch (periodo) {
      case PeriodoBaseRiesgo.diario:
        return fecha.year == ahora.year &&
            fecha.month == ahora.month &&
            fecha.day == ahora.day;
      case PeriodoBaseRiesgo.semanal:
        final inicioSemana = DateTime(
          ahora.year,
          ahora.month,
          ahora.day,
        ).subtract(Duration(days: ahora.weekday - 1));
        final finSemana = inicioSemana.add(const Duration(days: 7));
        return !fecha.isBefore(inicioSemana) && fecha.isBefore(finSemana);
      case PeriodoBaseRiesgo.mensual:
        return fecha.year == ahora.year && fecha.month == ahora.month;
    }
  }

  List<Riesgo> _registradosEn(PeriodoBaseRiesgo periodo) {
    return _riesgosBase()
        .where((riesgo) => _estaDentroDelPeriodo(riesgo.fecha, periodo))
        .toList();
  }

  List<Riesgo> _levantadosEn(PeriodoBaseRiesgo periodo) {
    return _riesgosBase()
        .where(
          (riesgo) =>
              riesgo.fechaLevantamiento != null &&
              _estaDentroDelPeriodo(riesgo.fechaLevantamiento!, periodo),
        )
        .toList();
  }

  List<_PatronRiesgo> _patronesRecurrentes() {
    final Map<String, _PatronRiesgoBuilder> agrupados = {};

    for (final riesgo in _riesgosBase()) {
      final clave =
          '${riesgo.area.trim().toLowerCase()}|${riesgo.ubicacion.trim().toLowerCase()}';

      final actual = agrupados.putIfAbsent(
        clave,
        () => _PatronRiesgoBuilder(
          area: riesgo.area,
          ubicacion: riesgo.ubicacion,
        ),
      );

      actual.total += 1;
      if (riesgo.estado == EstadoRiesgo.controlado) {
        actual.levantados += 1;
      } else {
        actual.activos += 1;
      }
      if (riesgo.fecha.isAfter(actual.ultimaFecha)) {
        actual.ultimaFecha = riesgo.fecha;
      }
      if (riesgo.descripcion.trim().isNotEmpty) {
        actual.ultimaDescripcion = riesgo.descripcion;
      }
    }

    final patrones = agrupados.values
        .map((item) => item.build())
        .where((item) => item.total >= 1)
        .toList();

    patrones.sort((a, b) {
      final total = b.total.compareTo(a.total);
      if (total != 0) {
        return total;
      }
      return b.ultimaFecha.compareTo(a.ultimaFecha);
    });

    return patrones;
  }

  Color _colorEstado(EstadoRiesgo estado) {
    switch (estado) {
      case EstadoRiesgo.pendiente:
        return const Color(0xFFD94B4B);
      case EstadoRiesgo.enRevision:
        return const Color(0xFFE67E22);
      case EstadoRiesgo.controlado:
        return const Color(0xFF2E9E62);
    }
  }

  @override
  Widget build(BuildContext context) {
    final obra = PrevencionSession.instance.obraActiva;
    final diarioRegistrados = _registradosEn(PeriodoBaseRiesgo.diario);
    final diarioLevantados = _levantadosEn(PeriodoBaseRiesgo.diario);
    final semanalRegistrados = _registradosEn(PeriodoBaseRiesgo.semanal);
    final semanalLevantados = _levantadosEn(PeriodoBaseRiesgo.semanal);
    final mensualRegistrados = _registradosEn(PeriodoBaseRiesgo.mensual);
    final mensualLevantados = _levantadosEn(PeriodoBaseRiesgo.mensual);
    final registradosPeriodo = _registradosEn(_periodoSeleccionado);
    final levantadosPeriodo = _levantadosEn(_periodoSeleccionado);
    final patrones = _patronesRecurrentes();

    return Scaffold(
      backgroundColor: const Color(0xFFF6F4F7),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        title: const Text('Base de Riesgos'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Historial y patrones',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1F1F1F),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Consulta riesgos registrados y levantados por período para detectar recurrencias y enfocar acciones preventivas.',
              style: TextStyle(
                fontSize: 15,
                color: Color(0xFF6B6B6B),
                height: 1.4,
              ),
            ),
            if (obra != null) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE4E4E4)),
                ),
                child: Text(
                  'Obra activa: ${obra.nombre}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1F1F1F),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 22),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _ResumenPeriodoCard(
                  titulo: 'Hoy',
                  registrados: diarioRegistrados.length,
                  levantados: diarioLevantados.length,
                  color: const Color(0xFFD94B4B),
                ),
                _ResumenPeriodoCard(
                  titulo: 'Semana',
                  registrados: semanalRegistrados.length,
                  levantados: semanalLevantados.length,
                  color: const Color(0xFF2980B9),
                ),
                _ResumenPeriodoCard(
                  titulo: 'Mes',
                  registrados: mensualRegistrados.length,
                  levantados: mensualLevantados.length,
                  color: const Color(0xFF2E7D4F),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              'Consulta por período',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1F1F1F),
              ),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: PeriodoBaseRiesgo.values
                    .map(
                      (periodo) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(periodo.etiqueta),
                          selected: _periodoSeleccionado == periodo,
                          onSelected: (_) {
                            setState(() {
                              _periodoSeleccionado = periodo;
                            });
                          },
                          selectedColor: const Color(0xFF0A6784),
                          backgroundColor: Colors.white,
                          side: BorderSide(
                            color: _periodoSeleccionado == periodo
                                ? const Color(0xFF0A6784)
                                : const Color(0xFFE2E2E2),
                          ),
                          labelStyle: TextStyle(
                            color: _periodoSeleccionado == periodo
                                ? Colors.white
                                : const Color(0xFF444444),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            const SizedBox(height: 18),
            _PeriodoDetalleCard(
              titulo:
                  'Riesgos registrados ${_periodoSeleccionado.etiqueta.toLowerCase()}s',
              cantidad: registradosPeriodo.length,
              color: const Color(0xFFD94B4B),
            ),
            const SizedBox(height: 12),
            if (registradosPeriodo.isEmpty)
              const _EstadoBaseCard(
                texto:
                    'No hay riesgos registrados para este período en la obra seleccionada.',
              ),
            ...registradosPeriodo.map(
              (riesgo) => _RiesgoBaseCard(
                riesgo: riesgo,
                dateFormat: _dateFormat,
                colorEstado: _colorEstado(riesgo.estado),
              ),
            ),
            const SizedBox(height: 22),
            _PeriodoDetalleCard(
              titulo:
                  'Riesgos levantados ${_periodoSeleccionado.etiqueta.toLowerCase()}s',
              cantidad: levantadosPeriodo.length,
              color: const Color(0xFF2E7D4F),
            ),
            const SizedBox(height: 12),
            if (levantadosPeriodo.isEmpty)
              const _EstadoBaseCard(
                texto:
                    'No hay riesgos levantados para este período en la obra seleccionada.',
              ),
            ...levantadosPeriodo.map(
              (riesgo) => _RiesgoBaseCard(
                riesgo: riesgo,
                dateFormat: _dateFormat,
                colorEstado: const Color(0xFF2E7D4F),
                mostrarFechaLevantamiento: true,
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'Patrones recurrentes',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1F1F1F),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Agrupación simple por área y ubicación para visualizar dónde se repite el riesgo con mayor frecuencia.',
              style: TextStyle(
                fontSize: 14,
                color: Color(0xFF6B6B6B),
                height: 1.35,
              ),
            ),
            const SizedBox(height: 14),
            if (patrones.isEmpty)
              const _EstadoBaseCard(
                texto:
                    'Todavía no hay suficientes registros para mostrar patrones.',
              ),
            ...patrones.take(8).map(
                  (patron) => Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${patron.area} · ${patron.ubicacion}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1F1F1F),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _PatronPill(
                              texto: '${patron.total} registro(s)',
                              color: const Color(0xFF1F1F1F),
                            ),
                            _PatronPill(
                              texto: '${patron.activos} activo(s)',
                              color: const Color(0xFFD94B4B),
                            ),
                            _PatronPill(
                              texto: '${patron.levantados} levantado(s)',
                              color: const Color(0xFF2E7D4F),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          patron.ultimaDescripcion,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Color(0xFF4A4A4A),
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Última aparición: ${_dateFormat.format(patron.ultimaFecha)}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF6B6B6B),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _ResumenPeriodoCard extends StatelessWidget {
  const _ResumenPeriodoCard({
    required this.titulo,
    required this.registrados,
    required this.levantados,
    required this.color,
  });

  final String titulo;
  final int registrados;
  final int levantados;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 180,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '$registrados registrados',
            style: const TextStyle(
              fontSize: 14,
              color: Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$levantados levantados',
            style: const TextStyle(
              fontSize: 14,
              color: Color(0xFF333333),
            ),
          ),
        ],
      ),
    );
  }
}

class _PeriodoDetalleCard extends StatelessWidget {
  const _PeriodoDetalleCard({
    required this.titulo,
    required this.cantidad,
    required this.color,
  });

  final String titulo;
  final int cantidad;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.analytics_outlined, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              titulo,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1F1F1F),
              ),
            ),
          ),
          Text(
            cantidad.toString(),
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _RiesgoBaseCard extends StatelessWidget {
  const _RiesgoBaseCard({
    required this.riesgo,
    required this.dateFormat,
    required this.colorEstado,
    this.mostrarFechaLevantamiento = false,
  });

  final Riesgo riesgo;
  final DateFormat dateFormat;
  final Color colorEstado;
  final bool mostrarFechaLevantamiento;

  @override
  Widget build(BuildContext context) {
    final fechaReferencia =
        mostrarFechaLevantamiento ? riesgo.fechaLevantamiento : riesgo.fecha;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => RiesgoDetallePage(riesgoId: riesgo.id),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${riesgo.area} · ${riesgo.ubicacion}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1F1F1F),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            riesgo.descripcion,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF4A4A4A),
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: colorEstado.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        riesgo.estado.etiqueta,
                        style: TextStyle(
                          color: colorEstado,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _PatronPill(
                      texto: riesgo.id,
                      color: const Color(0xFF1F1F1F),
                    ),
                    _PatronPill(
                      texto: riesgo.registradoPor,
                      color: const Color(0xFF2455A6),
                    ),
                    if (fechaReferencia != null)
                      _PatronPill(
                        texto: dateFormat.format(fechaReferencia),
                        color: const Color(0xFF6B7280),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PatronPill extends StatelessWidget {
  const _PatronPill({
    required this.texto,
    required this.color,
  });

  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        texto,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class _EstadoBaseCard extends StatelessWidget {
  const _EstadoBaseCard({
    required this.texto,
  });

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        texto,
        style: const TextStyle(
          fontSize: 14,
          color: Color(0xFF5B5B5B),
          height: 1.35,
        ),
      ),
    );
  }
}

class _PatronRiesgo {
  const _PatronRiesgo({
    required this.area,
    required this.ubicacion,
    required this.total,
    required this.activos,
    required this.levantados,
    required this.ultimaFecha,
    required this.ultimaDescripcion,
  });

  final String area;
  final String ubicacion;
  final int total;
  final int activos;
  final int levantados;
  final DateTime ultimaFecha;
  final String ultimaDescripcion;
}

class _PatronRiesgoBuilder {
  _PatronRiesgoBuilder({
    required this.area,
    required this.ubicacion,
  }) : ultimaFecha = DateTime.fromMillisecondsSinceEpoch(0);

  final String area;
  final String ubicacion;
  int total = 0;
  int activos = 0;
  int levantados = 0;
  DateTime ultimaFecha;
  String ultimaDescripcion = '';

  _PatronRiesgo build() {
    return _PatronRiesgo(
      area: area,
      ubicacion: ubicacion,
      total: total,
      activos: activos,
      levantados: levantados,
      ultimaFecha: ultimaFecha,
      ultimaDescripcion: ultimaDescripcion,
    );
  }
}
