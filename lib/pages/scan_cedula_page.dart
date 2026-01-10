import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/cedula_scanner_service.dart';

class ScanCedulaPage extends StatelessWidget {
  const ScanCedulaPage({super.key});

  Future<void> _scan(BuildContext context) async {
    final picker = ImagePicker();

    final photo = await picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 85,
    );

    if (photo == null) return;

    final datos =
        await CedulaScannerService.extraerDatos(File(photo.path));

    if (context.mounted) {
      Navigator.pop(context, datos);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Escanear cédula'),
        backgroundColor: Colors.deepPurple,
      ),
      body: Center(
        child: ElevatedButton.icon(
          icon: const Icon(Icons.camera_alt),
          label: const Text('Tomar foto de la cédula'),
          onPressed: () => _scan(context),
        ),
      ),
    );
  }
}
