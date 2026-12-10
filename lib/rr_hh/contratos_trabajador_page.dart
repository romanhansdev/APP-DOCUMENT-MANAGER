import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:document_manager/core/platform/abrir_archivo.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/platform/pdf_exporter.dart';
import '../data/contratos_data.dart';
import '../data/trabajadores_data.dart';
import 'rrhh_ui.dart';

class ContratosTrabajadorPage extends StatefulWidget {
  final String rutTrabajador;

  const ContratosTrabajadorPage({
    super.key,
    required this.rutTrabajador,
  });

  @override
  State<ContratosTrabajadorPage> createState() =>
      _ContratosTrabajadorPageState();
}

class _ContratosTrabajadorPageState extends State<ContratosTrabajadorPage> {
  @override
  Widget build(BuildContext context) {
    // =========================================================
    // OBTENER CONTRATOS DEL TRABAJADOR
    // =========================================================
    final contratos =
        ContratosData.obtenerContratosPorRut(widget.rutTrabajador);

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

    final contratoBase = contratoBasePreferido;
    final bool tieneContratoBase = contratoBase != null;
    final String estadoContratoBase = ContratosData.obtenerDecisionRrhh(
      widget.rutTrabajador,
    );
    final _GestionContractual gestion = _resolverGestionContractual(
      tieneContratoBase: tieneContratoBase,
      estadoContratoBase: estadoContratoBase,
    );

    return Scaffold(
      appBar: RrhhUi.appBar('Contratos y anexos'),
      backgroundColor: RrhhUi.background,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildGestionCard(gestion),
          const SizedBox(height: 24),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Contrato base',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: RrhhUi.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (!tieneContratoBase)
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'No existe contrato base registrado.',
                style: TextStyle(color: Colors.grey),
              ),
            ),
          if (contratoBase != null) ...[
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
                  child: const Icon(
                    Icons.description_outlined,
                    color: RrhhUi.primaryDark,
                  ),
                ),
                title: Text(contratoBase['tipo'] ?? 'Contrato'),
                subtitle: Text(
                  'Inicio: ${_formatFecha(contratoBase['fechaInicio'])}\n'
                  'Estado: ${contratoBase['estado'] ?? '-'}',
                ),
                isThreeLine: true,
                onTap: () async {
                  final path = contratoBase['archivoPath'];

                  if (path == null || path.toString().trim().isEmpty) {
                    await _visualizarContratoDemo(
                      contrato: contratoBase,
                      esAnexo: false,
                    );
                    return;
                  }

                  await abrirArchivo(path.toString());
                },
                trailing: IconButton(
                  icon: const Icon(
                    Icons.attach_file,
                    color: RrhhUi.primaryDark,
                  ),
                  onPressed: () => _adjuntarDocumento(contratoBase),
                ),
              ),
            ),
            const SizedBox(height: 8),
            if (bases.length > 1)
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Si existe más de un contrato base, se prioriza el vigente o el más reciente.',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ),
          ],
          const SizedBox(height: 24),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Anexos',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: RrhhUi.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (anexos.isEmpty)
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'No hay anexos registrados.',
                style: TextStyle(color: Colors.grey),
              ),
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
                    child: const Icon(
                      Icons.attach_file_rounded,
                      color: RrhhUi.primaryDark,
                    ),
                  ),
                  title: const Text('Anexo contractual'),
                  subtitle: Text(
                    'Desde ${_formatFecha(anexo['fechaInicio'])} '
                    'hasta ${_formatFecha(anexo['fechaTermino'])}\n'
                    'Estado: ${anexo['estado'] ?? '-'}',
                  ),
                  isThreeLine: true,
                  onTap: () async {
                    final path = anexo['archivoPath'];

                    if (path == null || path.toString().trim().isEmpty) {
                      await _visualizarContratoDemo(
                        contrato: anexo,
                        esAnexo: true,
                      );
                      return;
                    }

                    await abrirArchivo(path.toString());
                  },
                  trailing: IconButton(
                    icon: const Icon(
                      Icons.attach_file,
                      color: RrhhUi.primaryDark,
                    ),
                    onPressed: () => _adjuntarDocumento(anexo),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  _GestionContractual _resolverGestionContractual({
    required bool tieneContratoBase,
    required String estadoContratoBase,
  }) {
    if (!tieneContratoBase) {
      return const _GestionContractual(
        titulo: 'Subir contrato base',
        descripcion:
            'Este trabajador aun no tiene contrato registrado. Lo correcto es cargar su primer contrato.',
        botonPrincipal: 'Subir contrato',
        modoPrincipal: null,
        icono: Icons.upload_file_outlined,
      );
    }

    if (estadoContratoBase == 'Vigente') {
      return const _GestionContractual(
        titulo: 'Contrato vigente',
        descripcion:
            'Si hubo un cambio en condiciones, jornada o funciones, corresponde adjuntar un anexo. Si inicia un nuevo periodo contractual, registra una renovacion.',
        botonPrincipal: 'Subir anexo',
        modoPrincipal: 'anexo',
        botonSecundario: 'Renovar contrato',
        modoSecundario: 'renovacion',
        icono: Icons.assignment_turned_in_outlined,
      );
    }

    if (estadoContratoBase == 'Por finiquitar' ||
        estadoContratoBase == 'Finiquito en proceso' ||
        estadoContratoBase == 'Finiquitado') {
      return _GestionContractual(
        titulo: estadoContratoBase == 'Finiquitado'
            ? 'Contrato cerrado'
            : estadoContratoBase,
        descripcion: estadoContratoBase == 'Finiquitado'
            ? 'Este trabajador ya figura como finiquitado. Solo corresponde revisar respaldo y documentos historicos.'
            : estadoContratoBase == 'Por finiquitar'
                ? 'Este trabajador esta marcado para iniciar cierre. Primero solicita el finiquito con motivo y fecha programada.'
                : 'Este trabajador tiene un finiquito solicitado. Antes de cargar una renovacion, revisa si el cierre sigue vigente o si corresponde reabrir el flujo.',
        botonPrincipal: 'Sin acciones contractuales',
        modoPrincipal: null,
        icono: estadoContratoBase == 'Finiquitado'
            ? Icons.verified_user_outlined
            : Icons.assignment_late_outlined,
      );
    }

    return const _GestionContractual(
      titulo: 'Contrato para renovar',
      descripcion:
          'El contrato base no esta vigente. La accion recomendada es registrar una renovacion o nuevo periodo contractual.',
      botonPrincipal: 'Renovar contrato',
      modoPrincipal: 'renovacion',
      icono: Icons.autorenew_rounded,
    );
  }

  Widget _buildGestionCard(_GestionContractual gestion) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: RrhhUi.cardDecoration(
        color: RrhhUi.surfaceSoft,
        highlighted: true,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(gestion.icono, color: RrhhUi.primaryDark),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      gestion.titulo,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: RrhhUi.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      gestion.descripcion,
                      style: const TextStyle(
                        color: RrhhUi.textMuted,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: gestion.modoPrincipal == null
                  ? null
                  : () => _abrirFormularioContrato(gestion.modoPrincipal),
              icon: const Icon(Icons.arrow_forward_rounded),
              label: Text(gestion.botonPrincipal),
              style: RrhhUi.primaryButtonStyle,
            ),
          ),
          if (gestion.botonSecundario != null &&
              gestion.modoSecundario != null) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () =>
                    _abrirFormularioContrato(gestion.modoSecundario),
                icon: const Icon(Icons.add_chart_rounded),
                label: Text(gestion.botonSecundario!),
                style: RrhhUi.secondaryButtonStyle,
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _abrirFormularioContrato(String? modo) {
    Navigator.pushNamed(
      context,
      '/ingresar_trabajador',
      arguments: {
        'rut': widget.rutTrabajador,
        if (modo != null) 'modo': modo,
      },
    ).then((_) {
      if (mounted) {
        setState(() {});
      }
    });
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
      if (!mounted) return;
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

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Documento adjuntado correctamente'),
        backgroundColor: Colors.green,
      ),
    );
  }

  Future<void> _visualizarContratoDemo({
    required Map<String, dynamic> contrato,
    required bool esAnexo,
  }) async {
    final trabajador = TrabajadoresData.obtenerPorRut(widget.rutTrabajador);
    final nombres = (trabajador?['nombres'] ?? '').toString().trim();
    final apellidos = (trabajador?['apellidos'] ?? '').toString().trim();
    final nombreCompleto = '$nombres $apellidos'.trim();
    final cargo = (trabajador?['cargo'] ?? 'Trabajador').toString().trim();
    final empresa =
        (contrato['empresa'] ?? trabajador?['empresa'] ?? 'Empresa demo')
            .toString()
            .trim();
    final obra = (contrato['hito'] ?? trabajador?['hito'] ?? 'Obra demo')
        .toString()
        .trim();
    final tipo = (contrato['tipo'] ?? 'Contrato').toString().trim();
    final estado = (contrato['estado'] ?? 'Vigente').toString().trim();
    final inicio = _formatFecha(contrato['fechaInicio']);
    final termino = _formatFecha(contrato['fechaTermino']);
    final rutNormalizado =
        widget.rutTrabajador.replaceAll('.', '').replaceAll('-', '').trim();

    final pdf = pw.Document();
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          pw.Text(
            esAnexo ? 'ANEXO CONTRACTUAL DEMO' : 'CONTRATO DE TRABAJO DEMO',
            style: pw.TextStyle(
              fontSize: 16,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 14),
          pw.Text(
            'Documento ficticio generado automaticamente para visualizacion dentro de Document Manager.',
            style: const pw.TextStyle(fontSize: 10),
          ),
          pw.SizedBox(height: 22),
          _pdfRow(
            'Trabajador',
            nombreCompleto.isEmpty ? 'Sin nombre' : nombreCompleto,
          ),
          _pdfRow('RUT', widget.rutTrabajador),
          _pdfRow('Empresa', empresa),
          _pdfRow('Obra', obra),
          _pdfRow('Cargo', cargo),
          _pdfRow('Tipo', tipo),
          _pdfRow('Estado', estado),
          _pdfRow('Inicio', inicio),
          _pdfRow('Termino', termino),
          pw.SizedBox(height: 22),
          pw.Text(
            esAnexo
                ? 'Este anexo demo refleja una modificacion contractual ficticia para efectos de prueba y visualizacion.'
                : 'Este contrato demo refleja un vinculo laboral ficticio para efectos de prueba y visualizacion.',
            style: const pw.TextStyle(fontSize: 10.5, lineSpacing: 2),
          ),
          pw.SizedBox(height: 18),
          pw.Text(
            'Las condiciones laborales, remuneracion, obra y vigencia expuestas en este PDF son solo referenciales para mostrar como se veria un contrato cargado en el sistema.',
            style: const pw.TextStyle(fontSize: 10.5, lineSpacing: 2),
          ),
          pw.SizedBox(height: 24),
          pw.Text(
            'Firma empleador: ____________________________',
            style: const pw.TextStyle(fontSize: 10.5),
          ),
          pw.SizedBox(height: 12),
          pw.Text(
            'Firma trabajador: ____________________________',
            style: const pw.TextStyle(fontSize: 10.5),
          ),
        ],
      ),
    );

    await exportPdfBytes(
      bytes: Uint8List.fromList(await pdf.save()),
      filename: '${esAnexo ? 'AnexoDemo' : 'ContratoDemo'}_$rutNormalizado.pdf',
    );

    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Se genero un PDF demo para visualizacion.'),
      ),
    );
  }

  pw.Widget _pdfRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 8),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 110,
            child: pw.Text(
              label,
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value.isEmpty ? '-' : value,
              style: const pw.TextStyle(fontSize: 10),
            ),
          ),
        ],
      ),
    );
  }
}

class _GestionContractual {
  final String titulo;
  final String descripcion;
  final String botonPrincipal;
  final String? modoPrincipal;
  final String? botonSecundario;
  final String? modoSecundario;
  final IconData icono;

  const _GestionContractual({
    required this.titulo,
    required this.descripcion,
    required this.botonPrincipal,
    required this.modoPrincipal,
    required this.icono,
    this.botonSecundario,
    this.modoSecundario,
  });
}
