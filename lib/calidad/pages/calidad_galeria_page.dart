import 'package:flutter/material.dart';

import '../services/calidad_avance_service.dart';

enum TipoVistaAvanceCalidad {
  general,
  porProyecto,
  porCasa,
  porPartida,
}

extension TipoVistaAvanceCalidadX on TipoVistaAvanceCalidad {
  String get titulo {
    switch (this) {
      case TipoVistaAvanceCalidad.general:
        return 'Avance general';
      case TipoVistaAvanceCalidad.porProyecto:
        return 'Avance por proyecto';
      case TipoVistaAvanceCalidad.porCasa:
        return 'Avance por casa';
      case TipoVistaAvanceCalidad.porPartida:
        return 'Avance por partida';
    }
  }

  String get subtitulo {
    switch (this) {
      case TipoVistaAvanceCalidad.general:
        return 'Resumen ejecutivo del estado total del proyecto.';
      case TipoVistaAvanceCalidad.porProyecto:
        return 'Compara el avance de cada proyecto con sus unidades asociadas.';
      case TipoVistaAvanceCalidad.porCasa:
        return 'Elige una vivienda y revisa sus partidas y porcentajes.';
      case TipoVistaAvanceCalidad.porPartida:
        return 'Compara una partida específica entre varias casas.';
    }
  }
}

class CalidadGaleriaPage extends StatelessWidget {
  const CalidadGaleriaPage({super.key});

  @override
  Widget build(BuildContext context) {
    final avanceService = CalidadAvanceService.instance;
    final avanceGeneral = avanceService.porcentajeGeneral();

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: AppBar(
        title: const Text('Galería de avances'),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF274055),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: const LinearGradient(
                colors: [
                  Color(0xFFEEF5FB),
                  Color(0xFFD9E9F6),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '¿Qué quieres ver?',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF22313F),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Entrando por galería puedes mirar el proyecto completo, una casa puntual o una partida específica.',
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.45,
                    color: Color(0xFF66788A),
                  ),
                ),
                const SizedBox(height: 16),
                _buildMetricPill(
                  'Avance total ${avanceGeneral.toStringAsFixed(1)}%',
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          ...TipoVistaAvanceCalidad.values.map(
            (tipo) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _buildOptionCard(
                context: context,
                tipo: tipo,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOptionCard({
    required BuildContext context,
    required TipoVistaAvanceCalidad tipo,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: () {
        Navigator.pushNamed(
          context,
          '/calidad_avances',
          arguments: tipo,
        );
      },
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFE1EAF2)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFEAF3FA),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.analytics_outlined,
                color: Color(0xFF2B5876),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tipo.titulo,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF22313F),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tipo.subtitulo,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: Color(0xFF66788A),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: Color(0xFF90A5B7),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricPill(String texto) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.64),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        texto,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Color(0xFF2B5876),
        ),
      ),
    );
  }
}
