import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:open_file/open_file.dart';

import '../data/contratos_data.dart';
import 'rrhh_ui.dart';

class ContratosTrabajadorPage extends StatefulWidget {
  final String rutTrabajador;

  const ContratosTrabajadorPage({
    super.key,
    required this.rutTrabajador,
  });

  @override
  State<ContratosTrabajadorPage> createState() => _ContratosTrabajadorPageState();
}

class _ContratosTrabajadorPageState extends State<ContratosTrabajadorPage> {
  @override
  Widget build(BuildContext context) {
    // =========================================================
    // OBTENER CONTRATOS DEL TRABAJADOR
    // =========================================================
    final contratos = ContratosData.obtenerContratosPorRut(widget.rutTrabajador);

    // =========================================================
    // SEPARAR CONTRATO BASE Y ANEXOS
    // =========================================================
    final bases = contratos.where((c) => c['esAnexo'] == false).toList();
    final anexos = contratos.where((c) => c['esAnexo'] == true).toList();

    // =========================================================
    // ELEGIR CONTRATO BASE A MOSTRAR
    // =========================================================
    // Preferimos vigente; si no hay vigente, el más reciente.
    final contratoBasePreferido =
        ContratosData.obtenerContratoBasePreferido(widget.rutTrabajador);

    final bool tieneContratoBase = contratoBasePreferido != null;

    return Scaffold(
      appBar: RrhhUi.appBar('Contratos y anexos'),
      backgroundColor: RrhhUi.background,
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // =========================================================
            // SECCIÓN: CONTRATO BASE
            // =========================================================
            const Text(
              'Contrato base',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: RrhhUi.textPrimary,
              ),
            ),
            const SizedBox(height: 8),

            if (!tieneContratoBase)
              const Text(
                'No existe contrato base registrado.',
                style: TextStyle(color: Colors.grey),
              ),

            if (tieneContratoBase) ...[
              Container(
                decoration: RrhhUi.cardDecoration(),
                child: ListTile(
                  leading: Container(
                    height: 46,
                    width: 46,
                    decoration: BoxDecoration(
                      color: RrhhUi.surfaceSoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.description_outlined, color: RrhhUi.primaryDark),
                  ),
                  title: Text(contratoBasePreferido['tipo'] ?? 'Contrato'),
                  subtitle: Text(
                    'Inicio: ${_formatFecha(contratoBasePreferido['fechaInicio'])}\n'
                    'Estado: ${contratoBasePreferido['estado'] ?? '-'}',
                  ),
                  isThreeLine: true,

                  // =========================================================
                  // ACCIÓN: ABRIR PDF SI EXISTE archivoPath
                  // =========================================================
                  onTap: () async {
                    final path = contratoBasePreferido['archivoPath'];

                    if (path == null || path.toString().trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Este contrato no tiene un PDF asociado. Adjunta el archivo con el clip.',
                          ),
                          backgroundColor: Colors.red,
                        ),
                      );
                      return;
                    }

                    await OpenFile.open(path.toString());
                  },

                  // =========================================================
                  // ACCIÓN: ADJUNTAR O REEMPLAZAR ARCHIVO
                  // =========================================================
                  trailing: IconButton(
                    icon: const Icon(Icons.attach_file, color: RrhhUi.primaryDark),
                    onPressed: () => _adjuntarDocumento(contratoBasePreferido),
                  ),
                ),
              ),

              const SizedBox(height: 8),

              // =========================================================
              // INFORMACIÓN ADICIONAL SI EXISTE MÁS DE UN CONTRATO BASE
              // =========================================================
              if (bases.length > 1)
                Text(
                  'Se detectaron ${bases.length} contratos base. Se muestra el vigente o el más reciente.',
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
            ],

            const SizedBox(height: 24),

            // =========================================================
            // SECCIÓN: ANEXOS
            // =========================================================
            const Text(
              'Anexos',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: RrhhUi.textPrimary,
              ),
            ),
            const SizedBox(height: 8),

            if (anexos.isEmpty)
              const Text(
                'No hay anexos registrados.',
                style: TextStyle(color: Colors.grey),
              ),

            if (anexos.isNotEmpty)
              ...anexos.map(
                (anexo) => Container(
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
                      child: const Icon(Icons.attach_file_rounded, color: RrhhUi.primaryDark),
                    ),
                    title: const Text('Anexo contractual'),
                    subtitle: Text(
                      'Desde ${_formatFecha(anexo['fechaInicio'])} '
                      'hasta ${_formatFecha(anexo['fechaTermino'])}\n'
                      'Estado: ${anexo['estado'] ?? '-'}',
                    ),
                    isThreeLine: true,

                    // =========================================================
                    // ACCIÓN: ABRIR PDF DEL ANEXO SI EXISTE archivoPath
                    // =========================================================
                    onTap: () async {
                      final path = anexo['archivoPath'];

                      if (path == null || path.toString().trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Este anexo no tiene un documento asociado. Adjunta el archivo con el clip.',
                            ),
                            backgroundColor: Colors.red,
                          ),
                        );
                        return;
                      }

                      await OpenFile.open(path.toString());
                    },

                    // =========================================================
                    // ACCIÓN: ADJUNTAR O REEMPLAZAR ARCHIVO DEL ANEXO
                    // =========================================================
                    trailing: IconButton(
                      icon: const Icon(Icons.attach_file, color: RrhhUi.primaryDark),
                      onPressed: () => _adjuntarDocumento(anexo),
                    ),
                  ),
                ),
              ),

            const Spacer(),

            // =========================================================
            // ACCIÓN: CREAR ANEXO (REQUIERE CONTRATO BASE)
            // =========================================================
            ElevatedButton.icon(
              onPressed: tieneContratoBase
                  ? () {
                      Navigator.pushNamed(
                        context,
                        '/ingresar_trabajador',
                        arguments: {
                          'rut': widget.rutTrabajador,
                          'modo': 'anexo',
                        },
                      );
                    }
                  : null,
              icon: const Icon(Icons.add),
              label: const Text('Agregar anexo'),
              style: RrhhUi.primaryButtonStyle,
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // FORMATO DE FECHA PARA PANTALLA
  // =========================================================
  String _formatFecha(dynamic fecha) {
    if (fecha == null) return '-';
    if (fecha is DateTime) return fecha.toLocal().toString().split(' ')[0];
    return fecha.toString().split('T')[0];
  }

  // =========================================================
  // ADJUNTAR PDF/IMAGEN Y GUARDAR archivoPath EN EL CONTRATO
  // =========================================================
  Future<void> _adjuntarDocumento(Map<String, dynamic> contrato) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'png'],
    );

    if (result == null) return;

    final pickedPath = result.files.first.path;

    if (pickedPath == null || pickedPath.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo obtener la ruta del archivo seleccionado.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      ContratosData.actualizarArchivoContrato(
        contrato: contrato,
        archivoPath: pickedPath,
      );
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Documento adjuntado correctamente'),
        backgroundColor: Colors.green,
      ),
    );
  }
}
