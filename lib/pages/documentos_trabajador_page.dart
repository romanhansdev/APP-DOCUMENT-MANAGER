import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:open_file/open_file.dart';

class DocumentosTrabajadorPage extends StatefulWidget {
  final String rutTrabajador;

  const DocumentosTrabajadorPage({
    super.key,
    required this.rutTrabajador,
  });

  @override
  State<DocumentosTrabajadorPage> createState() =>
      _DocumentosTrabajadorPageState();
}

class _DocumentosTrabajadorPageState
    extends State<DocumentosTrabajadorPage> {
  final List<PlatformFile> documentos = [];

  Future<void> _subirDocumento() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'png'],
    );

    if (result != null) {
      setState(() {
        documentos.addAll(result.files);
      });
    }
  }

  void _abrirDocumento(PlatformFile file) {
    if (file.path != null) {
      OpenFile.open(file.path);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Documentos del trabajador'),
        backgroundColor: Colors.deepPurple,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'RUT: ${widget.rutTrabajador}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            ElevatedButton.icon(
              onPressed: _subirDocumento,
              icon: const Icon(Icons.upload_file),
              label: const Text('Subir documento'),
            ),

            const SizedBox(height: 20),

            Expanded(
              child: documentos.isEmpty
                  ? const Center(
                      child: Text(
                        'No hay documentos cargados',
                        style: TextStyle(color: Colors.grey),
                      ),
                    )
                  : ListView.builder(
                      itemCount: documentos.length,
                      itemBuilder: (_, index) {
                        final doc = documentos[index];
                        return Card(
                          child: ListTile(
                            leading:
                                const Icon(Icons.folder_open),
                            title: Text(doc.name),
                            subtitle: Text(
                              '${(doc.size / 1024).toStringAsFixed(1)} KB',
                            ),
                            trailing: IconButton(
                              icon: const Icon(
                                  Icons.open_in_new),
                              onPressed: () =>
                                  _abrirDocumento(doc),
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
