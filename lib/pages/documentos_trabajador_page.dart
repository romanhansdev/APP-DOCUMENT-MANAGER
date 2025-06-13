import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:open_file/open_file.dart';

// Pantalla para subir y visualizar documentos del trabajador
class DocumentosTrabajadorPage extends StatefulWidget {
  const DocumentosTrabajadorPage({Key? key}) : super(key: key);

  @override
  State<DocumentosTrabajadorPage> createState() => _DocumentosTrabajadorPageState();
}

class _DocumentosTrabajadorPageState extends State<DocumentosTrabajadorPage> {
  // Lista para almacenar los archivos seleccionados
  List<PlatformFile> archivos = [];

  // Método para seleccionar archivos usando file_picker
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

  // Método para abrir un archivo seleccionado
  void abrirArchivo(PlatformFile archivo) {
    OpenFile.open(archivo.path);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Documentos del trabajador'),
        backgroundColor: Colors.deepPurple,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            ElevatedButton.icon(
              onPressed: seleccionarArchivos,
              icon: const Icon(Icons.upload_file),
              label: const Text('Seleccionar documentos'),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: archivos.isEmpty
                  ? const Center(child: Text('No hay documentos seleccionados.'))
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
