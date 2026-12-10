import 'package:flutter/material.dart';
import 'package:document_manager/core/marca/marca.dart';

class DocumentManagerPage extends StatelessWidget {
  const DocumentManagerPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // AppBar superior
      appBar: AppBar(
        title: const Text('Document Manager'),
        backgroundColor: Marca.navyProfundo,
      ),

      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            // Fila 11
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _menuButton(
                  context,
                  icon: Icons.description,
                  label: 'Subir contrato',
                  route: '/contrato',
                ),
                _menuButton(
                  context,
                  icon: Icons.folder_shared,
                  label: 'Doc. trabajador',
                  route: '/documentos',
                ),
              ],
            ),

            // Fila 2
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _menuButton(
                  context,
                  icon: Icons.verified_user_outlined,
                  label: 'Firmas del trabajador',
                  route: '/mis_documentos',
                ),
                _menuButton(
                  context,
                  icon: Icons.history,
                  label: 'Historial',
                  route: '/historial',
                ),
              ],
            ),

            // Fila 3
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _menuButton(
                  context,
                  icon: Icons.person_add_alt_1,
                  label: 'Ingresar trabajador',
                  route: '/ingresar',
                ),
                _menuButton(
                  context,
                  icon: Icons.filter_list_alt,
                  label: 'Documentacion de trabajadores',
                  route: '/filtrar',
                ),
              ],
            ),

            const Spacer(),

            // Botón de asistencia
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: const Icon(Icons.location_on),
              label: const Text('Marcar asistencia'),
              onPressed: () {
                // Aquí podrás poner lógica de asistencia
              },
            ),
          ],
        ),
      ),
    );
  }

  // Widget reutilizable para cada botón de menú
  Widget _menuButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String route,
  }) {
    return Expanded(
      child: InkWell(
        onTap: () => Navigator.pushNamed(context, route),
        child: Container(
          margin: const EdgeInsets.all(8),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
            boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4)],
          ),
          child: Column(
            children: [
              Icon(icon, size: 36, color: Marca.navy),
              const SizedBox(height: 10),
              Text(
                label,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
