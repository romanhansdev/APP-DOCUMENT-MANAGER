import 'package:flutter/material.dart';

/// =======================================
/// PANTALLA PRINCIPAL DEL MÓDULO CALIDAD
/// =======================================
///
/// Esta pantalla actúa como punto de entrada al módulo de calidad.
/// Se simplifica la navegación para trabajar por vivienda,
/// eliminando accesos globales a plano y observaciones.
///
/// Flujo definido:
/// Calidad → Casas → Casa específica → Plano / Observaciones
///
class CalidadPage extends StatelessWidget {
  const CalidadPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: AppBar(
        title: const Text('Calidad'),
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
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Control de calidad',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF22313F),
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Entra por viviendas o por una galería de avances más ejecutiva para mirar porcentajes, partidas y estado general.',
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.45,
                    color: Color(0xFF66788A),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pushNamed(
                context,
                '/calidad_casas',
                arguments: 'crear_proyecto',
              );
            },
            icon: const Icon(Icons.add_business_outlined),
            label: const Text('Crear proyecto'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2B5876),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 16,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
          const SizedBox(height: 14),
          _buildNavigationCard(
            context: context,
            titulo: 'Proyectos',
            subtitulo: 'Administra proyectos y sus casas por nivel y espacio.',
            icono: Icons.home_outlined,
            ruta: '/calidad_casas',
          ),
          const SizedBox(height: 14),
          _buildNavigationCard(
            context: context,
            titulo: 'Galería de avances',
            subtitulo:
                'Resumen general, por casa y por partida con porcentajes.',
            icono: Icons.insert_chart_outlined_rounded,
            ruta: '/calidad_galeria',
          ),
          const SizedBox(height: 14),
          _buildNavigationCard(
            context: context,
            titulo: 'Programación',
            subtitulo:
                'Plan diario, semanal y mensual de partidas por casa y espacio.',
            icono: Icons.event_note_outlined,
            ruta: '/calidad_programacion',
          ),
        ],
      ),
    );
  }

  /// =======================================
  /// TARJETA DE NAVEGACIÓN REUTILIZABLE
  /// =======================================
  ///
  /// Este widget genera una tarjeta interactiva tipo iOS,
  /// utilizada para navegar entre pantallas del módulo.
  ///
  /// Parámetros:
  /// - context: contexto de navegación
  /// - titulo: texto principal de la tarjeta
  /// - icono: ícono representativo
  /// - ruta: nombre de la ruta a la que se navega
  ///
  Widget _buildNavigationCard({
    required BuildContext context,
    required String titulo,
    required String subtitulo,
    required IconData icono,
    required String ruta,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: () {
        Navigator.pushNamed(context, ruta);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFE1EAF2)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF274055).withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFEAF3FA),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                icono,
                color: const Color(0xFF2B5876),
                size: 24,
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF22313F),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitulo,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.35,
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
}
