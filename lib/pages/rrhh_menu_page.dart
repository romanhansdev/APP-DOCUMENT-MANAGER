import 'package:flutter/material.dart';

class RRHHMenuPage extends StatelessWidget {
  const RRHHMenuPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Recursos Humanos'),
        backgroundColor: Colors.deepPurple,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: GridView.count(
          crossAxisCount: 2,
          mainAxisSpacing: 20,
          crossAxisSpacing: 20,
          children: [
            _menuButton(
              context,
              Icons.person_add,
              'Ingresar trabajador',
              '/ingresar_trabajador',
            ),
            _menuButton(
              context,
              Icons.groups,
              'Trabajadores',
              '/trabajadores',
            ),
            _menuButton(
              context,
              Icons.filter_alt,
              'Filtrar documentos',
              '/filtrar_documentos',
            ),
            _menuButton(
              context,
              Icons.history,
              'Historial',
              '/historial',
            ),
          ],
        ),
      ),
    );
  }

  Widget _menuButton(
    BuildContext context,
    IconData icon,
    String label,
    String route,
  ) {
    return InkWell(
      onTap: () => Navigator.pushNamed(context, route),
      child: Card(
        elevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 40, color: Colors.deepPurple),
            const SizedBox(height: 10),
            Text(
              label,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
