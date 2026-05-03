import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/prevencion_session.dart';
import '../data/protocolos_minsal_data.dart';
import '../models/protocolo_minsal_model.dart';
import 'base_protocolos_minsal_page.dart';
import 'revision_protocolo_minsal_page.dart';

/// Checklist de protocolos MINSAL con foco en seguimiento por obra.
class ProtocolosMinsalPage extends StatefulWidget {
  const ProtocolosMinsalPage({super.key});

  @override
  State<ProtocolosMinsalPage> createState() => _ProtocolosMinsalPageState();
}

class _ProtocolosMinsalPageState extends State<ProtocolosMinsalPage> {
  final ProtocolosMinsalRepository _repository =
      ProtocolosMinsalRepository.instance;
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');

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
    final protocolos =
        obra == null ? _repository.todos : _repository.obtenerPorObra(obra.id);

    return Scaffold(
      backgroundColor: const Color(0xFFF6F4F7),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        title: const Text('Protocolos MINSAL'),
        actions: [
          TextButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const BaseProtocolosMinsalPage(),
                ),
              );
            },
            icon: const Icon(Icons.inventory_2_outlined),
            label: const Text('Base'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Checklist de protocolos',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1F1F1F),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Haz seguimiento del cumplimiento de PREXOR, TMERT y Radiación UV con responsable, observación y fecha de revisión.',
              style: TextStyle(
                fontSize: 15,
                color: Color(0xFF6B6B6B),
                height: 1.4,
              ),
            ),
            if (obra != null) ...[
              const SizedBox(height: 14),
              _ChecklistInfoCard(
                texto: 'Obra activa: ${obra.nombre}',
              ),
            ],
            const SizedBox(height: 22),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _ResumenProtocoloCard(
                  titulo: 'Pendientes',
                  valor: protocolos
                      .where(
                        (item) =>
                            item.estado == EstadoProtocoloMinsal.pendiente,
                      )
                      .length
                      .toString(),
                  color: const Color(0xFFE67E22),
                ),
                _ResumenProtocoloCard(
                  titulo: 'En proceso',
                  valor: protocolos
                      .where(
                        (item) =>
                            item.estado == EstadoProtocoloMinsal.enProceso,
                      )
                      .length
                      .toString(),
                  color: const Color(0xFF2980B9),
                ),
                _ResumenProtocoloCard(
                  titulo: 'Cumplidos',
                  valor: protocolos
                      .where(
                        (item) => item.estado == EstadoProtocoloMinsal.cumplido,
                      )
                      .length
                      .toString(),
                  color: const Color(0xFF2E9E62),
                ),
              ],
            ),
            const SizedBox(height: 18),
            ...protocolos.map(
              (registro) => Container(
                margin: const EdgeInsets.only(bottom: 14),
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => RevisionProtocoloMinsalPage(
                            protocoloId: registro.id,
                          ),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 54,
                            height: 54,
                            decoration: BoxDecoration(
                              color: _colorEstado(registro.estado)
                                  .withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(
                              registro.estado == EstadoProtocoloMinsal.cumplido
                                  ? Icons.task_alt_outlined
                                  : Icons.fact_check_outlined,
                              color: _colorEstado(registro.estado),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  registro.nombre,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF1F1F1F),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  registro.observacion,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Color(0xFF444444),
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    _ChecklistPill(
                                      texto: registro.responsable,
                                      icono: Icons.person_outline,
                                    ),
                                    _ChecklistPill(
                                      texto: _dateFormat.format(
                                        registro.fechaRevision,
                                      ),
                                      icono: Icons.event_outlined,
                                    ),
                                    _ChecklistPill(
                                      texto:
                                          registro.periodicidadSegura.etiqueta,
                                      icono: registro.periodicidadSegura ==
                                              PeriodicidadProtocoloMinsal.diaria
                                          ? Icons.today_outlined
                                          : Icons.calendar_month_outlined,
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _colorEstado(
                                          registro.estado,
                                        ).withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Text(
                                        registro.estado.etiqueta,
                                        style: TextStyle(
                                          color: _colorEstado(registro.estado),
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResumenProtocoloCard extends StatelessWidget {
  const _ResumenProtocoloCard({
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

class _ChecklistPill extends StatelessWidget {
  const _ChecklistPill({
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

class _ChecklistInfoCard extends StatelessWidget {
  const _ChecklistInfoCard({
    required this.texto,
  });

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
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
