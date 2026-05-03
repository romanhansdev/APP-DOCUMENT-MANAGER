import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:open_file/open_file.dart';

import '../data/documentos_trabajador_data.dart';
import 'rrhh_ui.dart';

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

class _DocumentosTrabajadorPageState extends State<DocumentosTrabajadorPage> {
  static const List<String> _tiposDocumento = [
    'Antecedente',
    'Documento personal',
    'Documento laboral',
    'Certificado',
    'Finiquito',
    'Otro',
  ];

  Future<void> _subirDocumento() async {
    final tipoDocumento = await _seleccionarTipoDocumento();
    if (tipoDocumento == null) return;

    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
    );

    if (result == null) return;

    for (final file in result.files) {
      DocumentosTrabajadorData.agregarDocumento(
        rutTrabajador: widget.rutTrabajador,
        tipoDocumento: tipoDocumento,
        nombreArchivo: file.name,
        archivoPath: file.path,
        descripcion: 'Documento cargado desde RRHH',
      );
    }

    if (!mounted) return;

    setState(() {});

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.files.length == 1
              ? 'Documento cargado correctamente'
              : '${result.files.length} documentos cargados',
        ),
        backgroundColor: Colors.green,
      ),
    );
  }

  Future<String?> _seleccionarTipoDocumento() async {
    String valorSeleccionado = _tiposDocumento.first;

    return showDialog<String>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Tipo de documento'),
              content: DropdownButtonFormField<String>(
                initialValue: valorSeleccionado,
                items: _tiposDocumento
                    .map(
                      (tipo) => DropdownMenuItem(
                        value: tipo,
                        child: Text(tipo),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value == null) return;
                  setDialogState(() => valorSeleccionado = value);
                },
                decoration: RrhhUi.inputDecoration(
                  'Clasificacion',
                  icon: Icons.label_outline_rounded,
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  style: RrhhUi.primaryButtonStyle,
                  onPressed: () => Navigator.pop(context, valorSeleccionado),
                  child: const Text('Continuar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _abrirDocumento(Map<String, dynamic> documento) async {
    final path = documento['archivoPath']?.toString().trim();
    if (path == null || path.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Este documento aun no tiene un archivo adjunto.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    await OpenFile.open(path);
  }

  String _formatearFecha(dynamic fecha) {
    if (fecha is DateTime) {
      return fecha.toLocal().toString().split(' ')[0];
    }
    return '-';
  }

  @override
  Widget build(BuildContext context) {
    final documentos =
        DocumentosTrabajadorData.obtenerDocumentosPorRut(widget.rutTrabajador);

    return Scaffold(
      appBar: RrhhUi.appBar('Documentos del trabajador'),
      backgroundColor: RrhhUi.background,
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: RrhhUi.cardDecoration(
                color: RrhhUi.surfaceSoft,
                highlighted: true,
              ),
              child: Text(
                'RUT: ${widget.rutTrabajador}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: RrhhUi.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _subirDocumento,
              icon: const Icon(Icons.upload_file),
              label: const Text('Subir documento'),
              style: RrhhUi.primaryButtonStyle,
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
                        final tipo = (doc['tipoDocumento'] ?? 'Documento').toString();
                        final descripcion =
                            (doc['descripcion'] ?? '').toString().trim();
                        final fecha = _formatearFecha(doc['fechaCarga']);

                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: RrhhUi.cardDecoration(),
                          child: ListTile(
                            leading: Container(
                              height: 46,
                              width: 46,
                              decoration: BoxDecoration(
                                color: RrhhUi.surfaceSoft,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.folder_open_rounded,
                                color: RrhhUi.primaryDark,
                              ),
                            ),
                            title: Text(doc['nombreArchivo'] ?? 'Documento'),
                            subtitle: Text(
                              descripcion.isEmpty
                                  ? '$tipo • Cargado el $fecha'
                                  : '$tipo • $descripcion\nCargado el $fecha',
                            ),
                            isThreeLine: descripcion.isNotEmpty,
                            trailing: IconButton(
                              icon: const Icon(Icons.open_in_new, color: RrhhUi.textMuted),
                              onPressed: () => _abrirDocumento(doc),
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
