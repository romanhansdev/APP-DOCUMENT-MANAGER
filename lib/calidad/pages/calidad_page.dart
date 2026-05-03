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
      // Fondo tipo iOS consistente con el resto de la app
      backgroundColor: const Color(0xFFF2F2F7),

      appBar: AppBar(
        title: const Text('Calidad'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),

      body: Padding(
        padding: const EdgeInsets.all(20),

        /// Se utiliza Column porque actualmente hay una sola opción.
        /// Escalable en caso de agregar más módulos en el futuro.
        child: Column(
          children: [
            _buildNavigationCard(
              context: context,
              titulo: 'Casas',
              icono: Icons.home_outlined,
              ruta: '/calidad_casas',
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
    required IconData icono,
    required String ruta,
  }) {
    return GestureDetector(
      /// Evento de navegación al presionar la tarjeta
      onTap: () {
        Navigator.pushNamed(context, ruta);
      },

      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),

        /// Estilo visual de la tarjeta
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),

          /// Sombra suave para profundidad visual
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),

        child: Row(
          children: [
            /// Icono dentro de contenedor gris
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFE5E5EA),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icono,
                color: Colors.black87,
                size: 24,
              ),
            ),

            const SizedBox(width: 15),

            /// Texto principal
            Expanded(
              child: Text(
                titulo,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),

            /// Indicador visual de navegación
            const Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: Colors.grey,
            ),
          ],
        ),
      ),
    );
  }
}