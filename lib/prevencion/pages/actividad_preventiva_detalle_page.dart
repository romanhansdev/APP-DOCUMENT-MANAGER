import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/programa_preventivo_data.dart';
import '../models/programa_preventivo_model.dart';

/// Detalle para revisar una actividad del programa preventivo.
class ActividadPreventivaDetallePage extends StatelessWidget {
  const ActividadPreventivaDetallePage({
    super.key,
    required this.actividadId,
  });

  final String actividadId;

  @override
  Widget build(BuildContext context) {
    final actividad =
        ProgramaPreventivoRepository.instance.obtenerPorId(actividadId);
    if (actividad == null) {
      return const Scaffold(
        body: Center(
          child: Text('No se encontró la actividad solicitada'),
        ),
      );
    }

    final dateFormat = DateFormat('dd/MM/yyyy');
    final colorEstado = switch (actividad.estado) {
      EstadoActividadPreventiva.pendiente => const Color(0xFFE67E22),
      EstadoActividadPreventiva.enProceso => const Color(0xFF2980B9),
      EstadoActividadPreventiva.terminada => const Color(0xFF2E9E62),
    };

    return Scaffold(
      backgroundColor: const Color(0xFFF6F4F7),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        title: const Text('Detalle actividad'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F3F3),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      actividad.id,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF5A5A5A),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    actividad.nombreActividad,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1F1F1F),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _ActividadPill(
                        texto: actividad.obraNombre,
                        icono: Icons.apartment_outlined,
                      ),
                      _ActividadPill(
                        texto: actividad.responsable,
                        icono: Icons.person_outline,
                      ),
                      _ActividadPill(
                        texto: dateFormat.format(actividad.fechaProgramada),
                        icono: Icons.event_outlined,
                      ),
                      _ActividadPill(
                        texto: actividad.frecuenciaSegura.etiqueta,
                        icono: Icons.repeat_outlined,
                      ),
                      _ActividadPill(
                        texto: actividad.tipoSeguro.etiqueta,
                        icono: actividad.esCharlaPlanificada
                            ? Icons.record_voice_over_outlined
                            : Icons.task_alt_outlined,
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: colorEstado.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          actividad.estado.etiqueta,
                          style: TextStyle(
                            color: colorEstado,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _ActividadDetalleCard(
              titulo: 'Descripción',
              contenido: actividad.descripcion,
            ),
            const SizedBox(height: 14),
            _ActividadDetalleCard(
              titulo: 'Programa mensual',
              contenido:
                  '${actividad.programaMensualNombreSeguro}\nPeriodo: ${dateFormat.format(actividad.periodoInicioSeguro)} al ${dateFormat.format(actividad.periodoFinSeguro)}',
            ),
            if (actividad.esCharlaPlanificada) ...[
              const SizedBox(height: 14),
              _ActividadDetalleCard(
                titulo: 'Planificación de charla',
                contenido:
                    'Tema base: ${actividad.charlaPlantillaTema ?? actividad.nombreActividad}\nSector: ${actividad.charlaSector ?? 'Por definir'}\nSupervisores: ${actividad.supervisorNombres.isEmpty ? 'Sin supervisores asignados' : actividad.supervisorNombres.join(', ')}',
              ),
            ],
            const SizedBox(height: 14),
            _ActividadDetalleCard(
              titulo: 'Registro',
              contenido: 'Registrado por ${actividad.registradoPor}',
            ),
          ],
        ),
      ),
    );
  }
}

class _ActividadDetalleCard extends StatelessWidget {
  const _ActividadDetalleCard({
    required this.titulo,
    required this.contenido,
  });

  final String titulo;
  final String contenido;

  @override
  Widget build(BuildContext context) {
    return Container(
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
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1F1F1F),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            contenido,
            style: const TextStyle(
              fontSize: 14,
              color: Color(0xFF444444),
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActividadPill extends StatelessWidget {
  const _ActividadPill({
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
