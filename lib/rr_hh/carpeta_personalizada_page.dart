// carpeta_personalizada_page.dart
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:document_manager/core/platform/abrir_archivo.dart' as sistema;

class CarpetaPersonalizadaPage extends StatefulWidget {
  const CarpetaPersonalizadaPage({super.key});

  @override
  State<CarpetaPersonalizadaPage> createState() => _CarpetaPersonalizadaPageState();
}

class _CarpetaPersonalizadaPageState extends State<CarpetaPersonalizadaPage> {
  List<PlatformFile> archivos = [];

  // Método para seleccionar archivos
  Future<void> seleccionarArchivos() async {
    final resultado = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
    );

    if (resultado != null) {
      setState(() {
        archivos.addAll(resultado.files);
      });
    }
  }

  // Método para abrir un archivo
  void abrirArchivo(PlatformFile archivo) {
    final ruta = archivo.path;
    if (ruta != null) sistema.abrirArchivo(ruta);
  }

  @override
  Widget build(BuildContext context) {
    final nombreCarpeta = ModalRoute.of(context)!.settings.arguments as String;

    return Scaffold(
      appBar: AppBar(
        title: Text(nombreCarpeta),
        backgroundColor: const Color.fromARGB(255, 42, 120, 255),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            ElevatedButton.icon(
              onPressed: seleccionarArchivos,
              icon: const Icon(Icons.upload_file),
              label: const Text('Seleccionar archivos'),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: archivos.isEmpty
                  ? const Center(child: Text('No hay archivos seleccionados.'))
                  : ListView.builder(
                      itemCount: archivos.length,
                      itemBuilder: (context, index) {
                        final archivo = archivos[index];
                        return Card(
                          child: ListTile(
                            leading: const Icon(Icons.insert_drive_file),
                            title: Text(archivo.name),
                            subtitle: Text('${(archivo.size / 1024).toStringAsFixed(2)} KB'),
                            trailing: IconButton(
                              icon: const Icon(Icons.open_in_new),
                              onPressed: () => abrirArchivo(archivo),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
