import 'package:flutter/material.dart';

class CarpetaPersonalizadaPage extends StatelessWidget {
  const CarpetaPersonalizadaPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Carpeta Personalizada'),
        backgroundColor: Colors.deepPurple,
      ),
      body: const Center(
        child: Text('Aquí irá el contenido de la carpeta personalizada.'),
      ),
    );
  }
}
