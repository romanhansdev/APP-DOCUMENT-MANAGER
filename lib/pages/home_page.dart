import 'package:flutter/material.dart';

/// =======================================
/// PANTALLA: HOME PRINCIPAL
/// =======================================
///
/// Esta pantalla es la entrada principal de la app.
/// Desde aquí el usuario puede acceder a los módulos
/// actualmente habilitados.
///
/// Por ahora se muestran:
/// - Prevención
/// - RR.HH
/// - Calidad
///
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      /// Barra superior principal de la app
      appBar: AppBar(
        title: const Text('Document Manager'),
        backgroundColor: Colors.deepPurple,
      ),

      /// Color de fondo general
      backgroundColor: const Color(0xFFF3EEF7),

      /// Contenedor principal centrado
      body: Center(
        /// Wrap permite que los botones se acomoden mejor
        /// si en algún dispositivo no caben en una sola fila.
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 20,
          runSpacing: 20,
          children: [
            // ======================
            // BOTÓN PREVENCIÓN
            // ======================
            ElevatedButton.icon(
              onPressed: () {
                /// Navega al menú principal del módulo Prevención
                Navigator.pushNamed(context, '/prevencion');
              },
              icon: const Icon(Icons.health_and_safety),
              label: const Text('Prevención'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple.shade100,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(
                  horizontal: 30,
                  vertical: 20,
                ),
                textStyle: const TextStyle(fontSize: 20),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            // ======================
            // BOTÓN RR.HH
            // ======================
            ElevatedButton.icon(
              onPressed: () {
                /// Navega al módulo de Recursos Humanos
                Navigator.pushNamed(context, '/rrhh');
              },
              icon: const Icon(Icons.folder_shared),
              label: const Text('RR.HH'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple.shade100,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(
                  horizontal: 30,
                  vertical: 20,
                ),
                textStyle: const TextStyle(fontSize: 20),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            // ======================
            // BOTÓN CALIDAD
            // ======================
            ElevatedButton.icon(
              onPressed: () {
                /// Navega al módulo de Calidad
                Navigator.pushNamed(context, '/calidad');
              },
              icon: const Icon(Icons.verified),
              label: const Text('Calidad'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple.shade100,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(
                  horizontal: 30,
                  vertical: 20,
                ),
                textStyle: const TextStyle(fontSize: 20),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
