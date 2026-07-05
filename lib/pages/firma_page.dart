import 'dart:io';
import 'package:flutter/material.dart';
import 'package:signature/signature.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class FirmaPage extends StatefulWidget {
  const FirmaPage({super.key});

  @override
  State<FirmaPage> createState() => _FirmaPageState();
}

class _FirmaPageState extends State<FirmaPage> {
  final SignatureController _firmaController = SignatureController(
    penStrokeWidth: 3,
    penColor: Colors.black,
    exportBackgroundColor: Colors.white,
  );

  @override
  void dispose() {
    _firmaController.dispose();
    super.dispose();
  }

  Future<void> guardarFirmaComoImagen() async {
    final messenger = ScaffoldMessenger.of(context);

    if (_firmaController.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Primero debes firmar.')),
      );
      return;
    }

    try {
      if (Platform.isAndroid) {
        final status = await Permission.storage.request();
        if (!mounted) return;

        if (!status.isGranted) {
          messenger.showSnackBar(
            const SnackBar(content: Text('Permiso denegado.')),
          );
          return;
        }
      }

      final firmaBytes = await _firmaController.toPngBytes();
      if (!mounted) return;

      if (firmaBytes != null) {
        final directory = await getApplicationDocumentsDirectory();
        final path =
            '${directory.path}/firma_${DateTime.now().millisecondsSinceEpoch}.png';

        final file = File(path);
        await file.writeAsBytes(firmaBytes);
        if (!mounted) return;

        messenger.showSnackBar(
          SnackBar(content: Text('Firma guardada en:\n$path')),
        );
      }
    } catch (e) {
      debugPrint('Error al guardar firma: $e');
      if (!mounted) return;

      messenger.showSnackBar(
        const SnackBar(content: Text('Error al guardar la firma.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Firma electrónica'),
        backgroundColor: Colors.deepPurple,
      ),
      body: Column(
        children: [
          const SizedBox(height: 20),
          const Text(
            'Dibuja tu firma debajo:',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Container(
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Signature(
              controller: _firmaController,
              height: 250,
              backgroundColor: Colors.white,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton.icon(
                icon: const Icon(Icons.clear),
                label: const Text('Borrar'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => _firmaController.clear(),
              ),
              const SizedBox(width: 20),
              ElevatedButton.icon(
                icon: const Icon(Icons.save),
                label: const Text('Guardar firma'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                ),
                onPressed: guardarFirmaComoImagen,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
