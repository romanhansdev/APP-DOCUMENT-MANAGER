// Importación de paquetes necesarios para la funcionalidad
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart'; // Permite seleccionar archivos desde el dispositivo
import 'package:open_file/open_file.dart';     // Permite abrir archivos con apps instaladas

// Widget principal que representa la pantalla para subir contratos (reutilizable por carpeta)
class ContratoPage extends StatefulWidget {
  final String titulo;           // Título personalizado de la AppBar
  final String nombreCarpeta;    // Carpeta asociada (ej: Contrato, Documentos del trabajador)

  const ContratoPage({
    super.key,
    required this.titulo,
    required this.nombreCarpeta,
  });

  @override
  _ContratoPageState createState() => _ContratoPageState();
}

class _ContratoPageState extends State<ContratoPage> {
  // Lista donde se almacenarán los archivos seleccionados (simulada para esta vista)
  List<PlatformFile> archivos = [];

  // Método para seleccionar archivos desde el dispositivo
  Future<void> seleccionarArchivo() async {
    final resultado = await FilePicker.platform.pickFiles(
      allowMultiple: true, // Permite seleccionar varios archivos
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
    OpenFile.open(archivo.path);
  }

  // Interfaz de la pantalla
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.titulo), // Título dinámico según carpeta
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Botón de carga
            ElevatedButton.icon(
              onPressed: seleccionarArchivo,
              icon: Icon(Icons.upload_file),
              label: Text('Seleccionar archivos'),
            ),
            const SizedBox(height: 20),

            // Lista de archivos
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