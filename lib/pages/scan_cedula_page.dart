import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/cedula_scanner_service.dart';
import 'package:document_manager/core/marca/marca.dart';
import 'package:document_manager/core/platform/escritorio.dart';

class ScanCedulaPage extends StatelessWidget {
  const ScanCedulaPage({super.key});

  Future<void> _scan(BuildContext context) async {
    if (esEscritorio) {
      // El lector de texto (ML Kit) solo existe en Android e iOS.
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'El escaneo de cédula funciona en el teléfono. En el computador ingresa los datos a mano.',
          ),
        ),
      );
      return;
    }
    final picker = ImagePicker();

    final photo = await picker.pickImage(
      source: fuenteImagenSegura(ImageSource.camera),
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
        backgroundColor: Marca.navy,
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
