import 'package:flutter/material.dart';

import '../data/calidad_session.dart';
import '../models/calidad_usuario_model.dart';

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
    final session = CalidadSession.instance;

    return AnimatedBuilder(
      animation: session,
      builder: (context, _) => Scaffold(
        backgroundColor: const Color(0xFFF4F7FB),
        appBar: AppBar(
          title: const Text('Calidad'),
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF274055),
          elevation: 0,
          actions: [
            if (session.usuarioActivo != null)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF3FA),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${session.usuarioActivo!.nombre} · ${session.usuarioActivo!.rol.etiqueta}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF2B5876),
                      ),
                    ),
                  ),
                ),
              ),
            IconButton(
              onPressed: () {
                session.cerrarSesion();
                Navigator.pushReplacementNamed(context, '/calidad');
              },
              icon: const Icon(Icons.logout_rounded),
              tooltip: 'Cerrar sesión',
            ),
          ],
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
                    'Control de calidad',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF22313F),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Entra por viviendas o por una galería de avances más ejecutiva para mirar porcentajes, partidas y estado general.',
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.45,
                      color: Color(0xFF66788A),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    session.esAdministrador
                        ? 'Perfil activo: administrador con acceso para crear y gestionar proyectos.'
                        : 'Perfil activo: supervisor de obra con acceso operativo al módulo.',
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.35,
                      color: Color(0xFF4C6578),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            if (session.esAdministrador)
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
              )
            else
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF6E8),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFF0D49A)),
                ),
                child: const Text(
                  'El perfil Supervisor puede revisar y operar el módulo, pero la creación de proyectos queda reservada al administrador.',
                  style: TextStyle(
                    color: Color(0xFF7E5A16),
                    height: 1.35,
                  ),
                ),
              ),
            const SizedBox(height: 14),
            _buildNavigationCard(
              context: context,
              titulo: 'Proyectos',
              subtitulo:
                  'Administra proyectos y sus casas por nivel y espacio.',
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
              titulo: 'Plan de avance visual',
              subtitulo:
                  'Visualiza el plano, departamentos y estados por partida.',
              icono: Icons.map_outlined,
              ruta: '/avance_plano',
            ),
            const SizedBox(height: 14),
            _buildNavigationCard(
              context: context,
              titulo: 'Programación',
              subtitulo:
                  'Plan diario, semanal y mensual de partidas por casa y espacio.',
              icono: Icons.event_note_outlined,
              ruta: '/calidad_planilla_programacion',
            ),
          ],
        ),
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
