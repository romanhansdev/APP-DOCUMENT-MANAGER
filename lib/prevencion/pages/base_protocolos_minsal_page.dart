import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/prevencion_session.dart';
import '../data/protocolos_minsal_data.dart';
import '../models/protocolo_minsal_model.dart';

enum FiltroPeriodicidadMinsal {
  todas,
  diarias,
  mensuales,
}

enum FiltroEstadoHistorialMinsal {
  todos,
  pendientes,
  enProceso,
  cumplidos,
}

/// Base histórica de revisiones diarias y mensuales de protocolos MINSAL.
class BaseProtocolosMinsalPage extends StatefulWidget {
  const BaseProtocolosMinsalPage({super.key});

  @override
  State<BaseProtocolosMinsalPage> createState() =>
      _BaseProtocolosMinsalPageState();
}

class _BaseProtocolosMinsalPageState extends State<BaseProtocolosMinsalPage> {
  final ProtocolosMinsalRepository _repository =
      ProtocolosMinsalRepository.instance;
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');

  FiltroPeriodicidadMinsal _filtroPeriodicidad = FiltroPeriodicidadMinsal.todas;
  FiltroEstadoHistorialMinsal _filtroEstado = FiltroEstadoHistorialMinsal.todos;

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

  List<HistorialProtocoloMinsalRegistro> _base() {
    final obraId = PrevencionSession.instance.obraActivaId;
    if (obraId == null) {
      return _repository.historial;
    }

    return _repository.obtenerHistorialPorObra(obraId);
  }

  List<HistorialProtocoloMinsalRegistro> _filtrados() {
    return _base().where((item) {
      final coincidePeriodicidad = switch (_filtroPeriodicidad) {
        FiltroPeriodicidadMinsal.todas => true,
        FiltroPeriodicidadMinsal.diarias =>
          item.periodicidad == PeriodicidadProtocoloMinsal.diaria,
        FiltroPeriodicidadMinsal.mensuales =>
          item.periodicidad == PeriodicidadProtocoloMinsal.mensual,
      };

      final coincideEstado = switch (_filtroEstado) {
        FiltroEstadoHistorialMinsal.todos => true,
        FiltroEstadoHistorialMinsal.pendientes =>
          item.estado == EstadoProtocoloMinsal.pendiente,
        FiltroEstadoHistorialMinsal.enProceso =>
          item.estado == EstadoProtocoloMinsal.enProceso,
        FiltroEstadoHistorialMinsal.cumplidos =>
          item.estado == EstadoProtocoloMinsal.cumplido,
      };

      return coincidePeriodicidad && coincideEstado;
    }).toList();
  }

  Color _colorEstado(EstadoProtocoloMinsal estado) {
    switch (estado) {
      case EstadoProtocoloMinsal.pendiente:
        return const Color(0xFFE67E22);
      case EstadoProtocoloMinsal.enProceso:
        return const Color(0xFF2980B9);
      case EstadoProtocoloMinsal.cumplido:
        return const Color(0xFF2E9E62);
    }
  }

  @override
  Widget build(BuildContext context) {
    final obra = PrevencionSession.instance.obraActiva;
    final historial = _filtrados();
    final base = _base();
    final diarias = base
        .where(
            (item) => item.periodicidad == PeriodicidadProtocoloMinsal.diaria)
        .length;
    final mensuales = base
        .where(
            (item) => item.periodicidad == PeriodicidadProtocoloMinsal.mensual)
        .length;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F4F7),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        title: const Text('Base protocolos MINSAL'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Base de datos de protocolos',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1F1F1F),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Revisa todas las revisiones diarias y mensuales, detecta pendientes y deja trazabilidad del cumplimiento en obra.',
              style: TextStyle(
                fontSize: 15,
                color: Color(0xFF6B6B6B),
                height: 1.4,
              ),
            ),
            if (obra != null) ...[
              const SizedBox(height: 14),
              _BaseInfoCard(texto: 'Obra activa: ${obra.nombre}'),
            ],
            const SizedBox(height: 18),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _ResumenBaseCard(
                  titulo: 'Total registros',
                  valor: base.length.toString(),
                  color: const Color(0xFF1F1F1F),
                ),
                _ResumenBaseCard(
                  titulo: 'Diarios',
                  valor: diarias.toString(),
                  color: const Color(0xFF2455A6),
                ),
                _ResumenBaseCard(
                  titulo: 'Mensuales',
                  valor: mensuales.toString(),
                  color: const Color(0xFF7B3FA3),
                ),
                _ResumenBaseCard(
                  titulo: 'Cumplidos',
                  valor: base
                      .where((item) =>
                          item.estado == EstadoProtocoloMinsal.cumplido)
                      .length
                      .toString(),
                  color: const Color(0xFF2E9E62),
                ),
              ],
            ),
            const SizedBox(height: 18),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FiltroChipMinsal(
                    label: 'Todos',
                    seleccionado:
                        _filtroPeriodicidad == FiltroPeriodicidadMinsal.todas,
                    onTap: () => setState(() {
                      _filtroPeriodicidad = FiltroPeriodicidadMinsal.todas;
                    }),
                  ),
                  _FiltroChipMinsal(
                    label: 'Diarios',
                    seleccionado:
                        _filtroPeriodicidad == FiltroPeriodicidadMinsal.diarias,
                    onTap: () => setState(() {
                      _filtroPeriodicidad = FiltroPeriodicidadMinsal.diarias;
                    }),
                  ),
                  _FiltroChipMinsal(
                    label: 'Mensuales',
                    seleccionado: _filtroPeriodicidad ==
                        FiltroPeriodicidadMinsal.mensuales,
                    onTap: () => setState(() {
                      _filtroPeriodicidad = FiltroPeriodicidadMinsal.mensuales;
                    }),
                  ),
                  _FiltroChipMinsal(
                    label: 'Pendientes',
                    seleccionado:
                        _filtroEstado == FiltroEstadoHistorialMinsal.pendientes,
                    onTap: () => setState(() {
                      _filtroEstado = FiltroEstadoHistorialMinsal.pendientes;
                    }),
                  ),
                  _FiltroChipMinsal(
                    label: 'En proceso',
                    seleccionado:
                        _filtroEstado == FiltroEstadoHistorialMinsal.enProceso,
                    onTap: () => setState(() {
                      _filtroEstado = FiltroEstadoHistorialMinsal.enProceso;
                    }),
                  ),
                  _FiltroChipMinsal(
                    label: 'Cumplidos',
                    seleccionado:
                        _filtroEstado == FiltroEstadoHistorialMinsal.cumplidos,
                    onTap: () => setState(() {
                      _filtroEstado = FiltroEstadoHistorialMinsal.cumplidos;
                    }),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            if (historial.isEmpty)
              const _EstadoVacioBaseCard(
                texto:
                    'Todavía no hay revisiones en esta base con el filtro seleccionado.',
              )
            else
              ...historial.map(
                (item) => Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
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
                                  item.nombre,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF1F1F1F),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  item.observacion,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Color(0xFF4A4A4A),
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: _colorEstado(item.estado)
                                  .withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              item.estado.etiqueta,
                              style: TextStyle(
                                color: _colorEstado(item.estado),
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
                          _PillBaseMinsal(
                            texto: item.periodicidad.etiqueta,
                            icono: item.periodicidad ==
                                    PeriodicidadProtocoloMinsal.diaria
                                ? Icons.today_outlined
                                : Icons.calendar_month_outlined,
                          ),
                          _PillBaseMinsal(
                            texto: _dateFormat.format(item.fechaRevision),
                            icono: Icons.event_outlined,
                          ),
                          _PillBaseMinsal(
                            texto: item.responsable,
                            icono: Icons.person_outline,
                          ),
                          _PillBaseMinsal(
                            texto: item.registradoPor,
                            icono: Icons.badge_outlined,
                          ),
                        ],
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

class _BaseInfoCard extends StatelessWidget {
  const _BaseInfoCard({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE4E4E4)),
      ),
      child: Text(
        texto,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: Color(0xFF1F1F1F),
        ),
      ),
    );
  }
}

class _ResumenBaseCard extends StatelessWidget {
  const _ResumenBaseCard({
    required this.titulo,
    required this.valor,
    required this.color,
  });

  final String titulo;
  final String valor;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 170,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            valor,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            titulo,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF6B6B6B),
            ),
          ),
        ],
      ),
    );
  }
}

class _FiltroChipMinsal extends StatelessWidget {
  const _FiltroChipMinsal({
    required this.label,
    required this.seleccionado,
    required this.onTap,
  });

  final String label;
  final bool seleccionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: seleccionado,
        onSelected: (_) => onTap(),
      ),
    );
  }
}

class _PillBaseMinsal extends StatelessWidget {
  const _PillBaseMinsal({
    required this.texto,
    required this.icono,
  });

  final String texto;
  final IconData icono;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F3F3),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 16, color: const Color(0xFF666666)),
          const SizedBox(width: 6),
          Text(
            texto,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF4A4A4A),
            ),
          ),
        ],
      ),
    );
  }
}

class _EstadoVacioBaseCard extends StatelessWidget {
  const _EstadoVacioBaseCard({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        texto,
        style: const TextStyle(
          fontSize: 14,
          color: Color(0xFF555555),
          height: 1.4,
        ),
      ),
    );
  }
}
