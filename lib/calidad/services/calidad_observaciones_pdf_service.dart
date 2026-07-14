import 'dart:convert';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/platform/file_bytes_reader.dart';
import '../models/casa_model.dart';
import '../models/observacion_model.dart';

class CalidadObservacionesPdfService {
  static String nombreArchivoCasa(CasaModel casa) {
    final fechaFmt = DateFormat('yyyy-MM-dd_HH-mm').format(DateTime.now());
    return 'Observaciones_${casa.id}_$fechaFmt.pdf';
  }

  static Future<Uint8List> generarPdfCasa({
    required CasaModel casa,
    required List<ObservacionCalidad> observaciones,
  }) async {
    final pdf = pw.Document();
    final imagenesPorClave = await _cargarImagenes(observaciones);
    final fechaEmision = DateTime.now();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(28, 28, 28, 34),
        footer: (context) => _buildFooter(context),
        build: (_) => [
          _buildHeader(
            titulo: 'INFORME DE OBSERVACIONES',
            subtitulo: 'Control de Calidad - Avance de Obra',
          ),
          pw.SizedBox(height: 18),
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#F4F7FB'),
              borderRadius: pw.BorderRadius.circular(12),
              border: pw.Border.all(color: PdfColor.fromHex('#D7E2EC')),
            ),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  child: _buildDatoPortada('Vivienda', casa.nombre),
                ),
                pw.Expanded(
                  child: _buildDatoPortada('Tipo', casa.tipo),
                ),
                pw.Expanded(
                  child: _buildDatoPortada(
                    'Estado',
                    casa.estadoGeneral.etiqueta,
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 10),
          pw.Text(
            'Fecha de emisión: ${DateFormat('dd/MM/yyyy HH:mm').format(fechaEmision)}',
            style: pw.TextStyle(
              fontSize: 10,
              color: PdfColor.fromHex('#536576'),
            ),
          ),
          pw.SizedBox(height: 22),
          pw.Text(
            'RESUMEN DE OBSERVACIONES',
            style: pw.TextStyle(
              fontSize: 13,
              fontWeight: pw.FontWeight.bold,
              color: PdfColor.fromHex('#22313F'),
            ),
          ),
          pw.SizedBox(height: 10),
          if (observaciones.isEmpty)
            pw.Text(
              'No existen observaciones registradas para esta casa.',
              style: pw.TextStyle(
                fontSize: 11,
                color: PdfColor.fromHex('#536576'),
              ),
            )
          else
            _buildResumenTable(observaciones),
        ],
      ),
    );

    for (final observacion in observaciones) {
      final clave = _claveImagen(observacion);
      final imagen = clave == null ? null : imagenesPorClave[clave];

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.fromLTRB(28, 28, 28, 34),
          build: (context) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _buildHeader(
                titulo: observacion.id,
                subtitulo:
                    '${observacion.partidaNombre} - ${observacion.estado.etiqueta}',
              ),
              pw.SizedBox(height: 14),
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(
                    child: _buildDatoFicha(
                      'Unidad',
                      observacion.casaNombre,
                    ),
                  ),
                  pw.SizedBox(width: 8),
                  pw.Expanded(
                    child: _buildDatoFicha(
                      'Nivel / espacio',
                      observacion.espacioNombre?.trim().isNotEmpty == true
                          ? '${observacion.nivelEtiqueta} - ${observacion.espacioNombre}'
                          : observacion.nivelEtiqueta,
                    ),
                  ),
                  pw.SizedBox(width: 8),
                  pw.Expanded(
                    child: _buildDatoFicha(
                      'Fecha',
                      DateFormat('dd/MM/yyyy HH:mm')
                          .format(observacion.fechaCreacion),
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 10),
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(
                    child: _buildDatoFicha('Sector', observacion.sector),
                  ),
                  pw.SizedBox(width: 8),
                  pw.Expanded(
                    child: _buildDatoFicha('Ubicación', observacion.cara),
                  ),
                  pw.SizedBox(width: 8),
                  pw.Expanded(
                    child: _buildDatoFicha(
                      'Responsable',
                      observacion.creadaPor ?? 'Sin usuario',
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 18),
              pw.Text(
                'REGISTRO FOTOGRÁFICO',
                style: pw.TextStyle(
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColor.fromHex('#22313F'),
                ),
              ),
              pw.SizedBox(height: 8),
              _buildFotoFicha(observacion, imagen),
              pw.SizedBox(height: 18),
              pw.Text(
                'DESCRIPCIÓN DE LA OBSERVACIÓN',
                style: pw.TextStyle(
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColor.fromHex('#22313F'),
                ),
              ),
              pw.SizedBox(height: 8),
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(14),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#F8FBFE'),
                  border: pw.Border.all(color: PdfColor.fromHex('#D7E2EC')),
                  borderRadius: pw.BorderRadius.circular(12),
                ),
                child: pw.Text(
                  observacion.descripcion,
                  style: const pw.TextStyle(
                    fontSize: 11,
                    lineSpacing: 3,
                  ),
                ),
              ),
              pw.Spacer(),
              _buildFooter(context),
            ],
          ),
        ),
      );
    }

    return pdf.save();
  }

  static pw.Widget _buildHeader({
    required String titulo,
    required String subtitulo,
  }) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: pw.BoxDecoration(
        color: PdfColor.fromHex('#22313F'),
        borderRadius: pw.BorderRadius.circular(14),
      ),
      child: pw.Row(
        children: [
          pw.Container(
            width: 38,
            height: 38,
            alignment: pw.Alignment.center,
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#FFFFFF'),
              borderRadius: pw.BorderRadius.circular(10),
            ),
            child: pw.Text(
              'QC',
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
                color: PdfColor.fromHex('#22313F'),
              ),
            ),
          ),
          pw.SizedBox(width: 12),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  titulo,
                  style: pw.TextStyle(
                    fontSize: 17,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white,
                  ),
                ),
                pw.SizedBox(height: 3),
                pw.Text(
                  subtitulo,
                  style: pw.TextStyle(
                    fontSize: 10,
                    color: PdfColor.fromHex('#D7E2EC'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildDatoPortada(String titulo, String valor) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          titulo.toUpperCase(),
          style: pw.TextStyle(
            fontSize: 8,
            fontWeight: pw.FontWeight.bold,
            color: PdfColor.fromHex('#617487'),
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          valor,
          style: pw.TextStyle(
            fontSize: 11,
            fontWeight: pw.FontWeight.bold,
            color: PdfColor.fromHex('#22313F'),
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildDatoFicha(String titulo, String valor) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: PdfColor.fromHex('#F4F7FB'),
        border: pw.Border.all(color: PdfColor.fromHex('#D7E2EC')),
        borderRadius: pw.BorderRadius.circular(10),
      ),
      child: _buildDatoPortada(titulo, valor),
    );
  }

  static pw.Widget _buildResumenTable(List<ObservacionCalidad> observaciones) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColor.fromHex('#D7E2EC')),
      columnWidths: const {
        0: pw.FixedColumnWidth(74),
        1: pw.FixedColumnWidth(90),
        2: pw.FixedColumnWidth(92),
        3: pw.FlexColumnWidth(),
      },
      children: [
        pw.TableRow(
          decoration: pw.BoxDecoration(color: PdfColor.fromHex('#EAF3FA')),
          children: [
            _buildCell('ID', bold: true),
            _buildCell('Unidad', bold: true),
            _buildCell('Espacio', bold: true),
            _buildCell('Observación', bold: true),
          ],
        ),
        ...observaciones.map(
          (observacion) => pw.TableRow(
            children: [
              _buildCell(observacion.id),
              _buildCell(observacion.casaNombre),
              _buildCell(
                observacion.espacioNombre?.trim().isNotEmpty == true
                    ? observacion.espacioNombre!
                    : observacion.elementoCodigo,
              ),
              _buildCell(observacion.descripcion),
            ],
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildCell(String text, {bool bold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(7),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 8.5,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: PdfColor.fromHex('#22313F'),
        ),
      ),
    );
  }

  static pw.Widget _buildFotoFicha(
    ObservacionCalidad observacion,
    pw.MemoryImage? imagen,
  ) {
    const width = 500.0;
    const height = 285.0;

    if (imagen == null) {
      return pw.Container(
        width: width,
        height: height,
        alignment: pw.Alignment.center,
        decoration: pw.BoxDecoration(
          color: PdfColor.fromHex('#F4F7FB'),
          border: pw.Border.all(color: PdfColor.fromHex('#D7E2EC')),
          borderRadius: pw.BorderRadius.circular(12),
        ),
        child: pw.Text(
          'Fotografía no disponible',
          style: pw.TextStyle(
            fontSize: 11,
            color: PdfColor.fromHex('#617487'),
          ),
        ),
      );
    }

    return pw.ClipRRect(
      horizontalRadius: 12,
      verticalRadius: 12,
      child: pw.Container(
        width: width,
        height: height,
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColor.fromHex('#D7E2EC')),
        ),
        child: pw.Stack(
          children: [
            pw.Positioned.fill(
              child: pw.Image(
                imagen,
                fit: pw.BoxFit.cover,
              ),
            ),
            if (observacion.senalizacionX != null &&
                observacion.senalizacionY != null)
              pw.Positioned(
                left: (observacion.senalizacionX! * width) - 15,
                top: (observacion.senalizacionY! * height) - 15,
                child: pw.Container(
                  width: 30,
                  height: 30,
                  decoration: pw.BoxDecoration(
                    shape: pw.BoxShape.circle,
                    border: pw.Border.all(
                      color: PdfColor.fromHex('#E53935'),
                      width: 3,
                    ),
                  ),
                  child: pw.Center(
                    child: pw.Text(
                      '!',
                      style: pw.TextStyle(
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColor.fromHex('#E53935'),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  static pw.Widget _buildFooter(pw.Context context) {
    return pw.Container(
      alignment: pw.Alignment.centerRight,
      child: pw.Text(
        'Informe de Observaciones | Página ${context.pageNumber}',
        style: pw.TextStyle(
          fontSize: 8,
          color: PdfColor.fromHex('#617487'),
        ),
      ),
    );
  }

  static String? _claveImagen(ObservacionCalidad observacion) {
    if (observacion.fotoBase64 != null && observacion.fotoBase64!.isNotEmpty) {
      return 'base64-${observacion.id}';
    }
    return observacion.fotoPath;
  }

  static Future<Map<String, pw.MemoryImage>> _cargarImagenes(
    List<ObservacionCalidad> observaciones,
  ) async {
    final imagenes = <String, pw.MemoryImage>{};
    for (final observacion in observaciones) {
      final clave = _claveImagen(observacion);
      if (clave == null) {
        continue;
      }
      try {
        Uint8List bytes;
        if (observacion.fotoBase64 != null &&
            observacion.fotoBase64!.isNotEmpty) {
          bytes = base64Decode(observacion.fotoBase64!);
        } else if (observacion.fotoPath != null) {
          bytes = await readFileBytesFromPath(observacion.fotoPath!);
        } else {
          continue;
        }

        if (bytes.isNotEmpty) {
          imagenes[clave] = pw.MemoryImage(bytes);
        }
      } catch (_) {
        // Ignora archivos faltantes o imágenes inválidas para no bloquear el PDF.
      }
    }
    return imagenes;
  }
}
