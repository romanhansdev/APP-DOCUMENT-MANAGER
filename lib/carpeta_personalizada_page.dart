import 'package:flutter/material.dart';
import 'package:document_manager/core/marca/marca.dart';

class CarpetaPersonalizadaPage extends StatelessWidget {
  const CarpetaPersonalizadaPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Carpeta Personalizada'),
        backgroundColor: Marca.navy,
      ),
      body: const Center(
        child: Text('Aquí irá el contenido de la carpeta personalizada.'),
      ),
    );
  }
}
