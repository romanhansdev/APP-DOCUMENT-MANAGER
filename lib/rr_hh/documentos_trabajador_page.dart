import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:document_manager/core/platform/abrir_archivo.dart';

import '../data/contratos_data.dart';
import '../data/documentos_trabajador_data.dart';
import '../data/rrhh_fecha_ingreso_helper.dart';
import '../data/trabajadores_data.dart';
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

    await abrirArchivo(path);
  }

  String _formatearFecha(dynamic fecha) {
    if (fecha is DateTime) {
      return fecha.toLocal().toString().split(' ')[0];
    }
    return '-';
  }

  @override
  Widget build(BuildContext context) {
    final trabajador = TrabajadoresData.obtenerPorRut(widget.rutTrabajador);
    final documentos =
        DocumentosTrabajadorData.obtenerDocumentosPorRut(widget.rutTrabajador);
    final contratos =
        ContratosData.obtenerContratosPorRut(widget.rutTrabajador);
    final contratoBase = ContratosData.obtenerContratoBasePreferido(
      widget.rutTrabajador,
    );
    final contratosBase =
        contratos.where((contrato) => contrato['esAnexo'] == false).toList();
    final anexos =
        contratos.where((contrato) => contrato['esAnexo'] == true).toList();
    final finiquitos = documentos
        .where(
          (documento) => (documento['tipoDocumento'] ?? '')
              .toString()
              .toLowerCase()
              .contains('finiquito'),
        )
        .toList();
    final documentosPersonales = documentos
        .where(
          (documento) => !(documento['tipoDocumento'] ?? '')
              .toString()
              .toLowerCase()
              .contains('finiquito'),
        )
        .toList();

    return Scaffold(
      appBar: RrhhUi.appBar('Documentos del trabajador'),
      backgroundColor: RrhhUi.background,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: RrhhUi.cardDecoration(
              color: RrhhUi.surfaceSoft,
              highlighted: true,
            ),
            child: trabajador == null
                ? Text(
                    'RUT: ${widget.rutTrabajador}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: RrhhUi.textPrimary,
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${trabajador['nombres'] ?? ''} ${trabajador['apellidos'] ?? ''}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: RrhhUi.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'RUT: ${widget.rutTrabajador}',
                        style: const TextStyle(color: RrhhUi.textMuted),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          _datoPill(
                            Icons.business_rounded,
                            (trabajador['empresa'] ?? 'Sin empresa').toString(),
                          ),
                          _datoPill(
                            Icons.location_on_outlined,
                            (trabajador['hito'] ?? 'Sin obra').toString(),
                          ),
                          _datoPill(
                            Icons.event_outlined,
                            formatearFechaIngresoTrabajador(
                              trabajador,
                              contratoBase: contratoBase,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _subirDocumento,
            icon: const Icon(Icons.upload_file),
            label: const Text('Subir documento'),
            style: RrhhUi.primaryButtonStyle,
          ),
          const SizedBox(height: 18),
          _folderSection(
            icon: Icons.badge_outlined,
            title: 'Documentos personales',
            subtitle: 'Carnet, antecedentes, AFP, salud, residencia y otros',
            count: documentosPersonales.length,
            emptyText: 'No hay documentos personales cargados.',
            children: documentosPersonales
                .map((documento) => _documentTile(documento))
                .toList(),
          ),
          const SizedBox(height: 12),
          _folderSection(
            icon: Icons.description_outlined,
            title: 'Contratos',
            subtitle: 'Contrato base y renovaciones del trabajador',
            count: contratosBase.length,
            emptyText: 'No hay contrato base cargado.',
            children: contratosBase
                .map((contrato) => _contractTile(contrato, esAnexo: false))
                .toList(),
          ),
          const SizedBox(height: 12),
          _folderSection(
            icon: Icons.attach_file_rounded,
            title: 'Anexos',
            subtitle: 'Cambios de jornada, cargo, obra o condiciones',
            count: anexos.length,
            emptyText: 'No hay anexos cargados.',
            children: anexos
                .map((contrato) => _contractTile(contrato, esAnexo: true))
                .toList(),
          ),
          const SizedBox(height: 12),
          _folderSection(
            icon: Icons.assignment_turned_in_outlined,
            title: 'Finiquito',
            subtitle: 'Solicitud, respaldo firmado y cierre documental',
            count: finiquitos.length,
            emptyText: 'No hay finiquito cargado.',
            children: finiquitos
                .map((documento) => _documentTile(documento))
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _datoPill(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: RrhhUi.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: RrhhUi.primaryDark),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              color: RrhhUi.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _folderSection({
    required IconData icon,
    required String title,
    required String subtitle,
    required int count,
    required String emptyText,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: RrhhUi.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 42,
                width: 42,
                decoration: BoxDecoration(
                  color: RrhhUi.surfaceSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: RrhhUi.primaryDark),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: RrhhUi.textPrimary,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: RrhhUi.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: RrhhUi.surfaceSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  count.toString(),
                  style: const TextStyle(
                    color: RrhhUi.primaryDark,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (children.isEmpty)
            Text(emptyText, style: const TextStyle(color: RrhhUi.textMuted))
          else
            ...children,
        ],
      ),
    );
  }

  Widget _documentTile(Map<String, dynamic> doc) {
    final tipo = (doc['tipoDocumento'] ?? 'Documento').toString();
    final descripcion = (doc['descripcion'] ?? '').toString().trim();
    final fecha = _formatearFecha(doc['fechaCarga']);

    return _folderItem(
      icon: Icons.insert_drive_file_outlined,
      title: (doc['nombreArchivo'] ?? 'Documento').toString(),
      subtitle: descripcion.isEmpty
          ? '$tipo · Cargado el $fecha'
          : '$tipo · $descripcion\nCargado el $fecha',
      onOpen: () => _abrirDocumento(doc),
    );
  }

  Widget _contractTile(Map<String, dynamic> contrato, {required bool esAnexo}) {
    final tipo = esAnexo ? 'Anexo contractual' : 'Contrato base';
    final inicio = _formatearFecha(contrato['fechaInicio']);
    final termino = _formatearFecha(contrato['fechaTermino']);
    final estado = (contrato['estado'] ?? '-').toString();

    return _folderItem(
      icon: esAnexo ? Icons.attach_file_rounded : Icons.description_outlined,
      title: esAnexo ? tipo : (contrato['tipo'] ?? tipo).toString(),
      subtitle: esAnexo
          ? 'Desde $inicio hasta $termino\nEstado: $estado'
          : 'Inicio: $inicio${termino == '-' ? '' : '\nTermino: $termino'}\nEstado: $estado',
      onOpen: () => _abrirContrato(contrato),
    );
  }

  Widget _folderItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onOpen,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: RrhhUi.surfaceSoft.withValues(alpha: 0.42),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: RrhhUi.border),
      ),
      child: ListTile(
        leading: Icon(icon, color: RrhhUi.primaryDark),
        title: Text(title),
        subtitle: Text(subtitle),
        isThreeLine: subtitle.contains('\n'),
        trailing: IconButton(
          icon: const Icon(Icons.open_in_new, color: RrhhUi.textMuted),
          onPressed: onOpen,
        ),
      ),
    );
  }

  Future<void> _abrirContrato(Map<String, dynamic> contrato) async {
    final path = contrato['archivoPath']?.toString().trim();
    if (path == null || path.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Este contrato aun no tiene un archivo adjunto.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    await abrirArchivo(path);
  }
}
