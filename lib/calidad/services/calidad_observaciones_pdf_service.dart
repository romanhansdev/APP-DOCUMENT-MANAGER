import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/casa_model.dart';
import '../models/observacion_model.dart';

class CalidadObservacionesPdfService {
  static Future<File> generarPdfCasa({
    required CasaModel casa,
    required List<ObservacionCalidad> observaciones,
  }) async {
    final pdf = pw.Document();
    final imagenesPorClave = await _cargarImagenes(observaciones);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        build: (_) => [
          pw.Text(
            'Informe de observaciones - ${casa.nombre}',
            style: pw.TextStyle(
              fontSize: 18,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            '${casa.tipo} · ${casa.estadoGeneral.etiqueta}',
            style: const pw.TextStyle(fontSize: 11),
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            'Generado: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}',
            style: const pw.TextStyle(fontSize: 10),
          ),
          pw.SizedBox(height: 18),
          if (observaciones.isEmpty)
            pw.Text(
              'No existen observaciones registradas para esta casa.',
              style: const pw.TextStyle(fontSize: 11),
            )
          else
            ...observaciones.map(
              (observacion) => pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 14),
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColor.fromHex('#D8D0C4')),
                  borderRadius: pw.BorderRadius.circular(10),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      '${observacion.partidaNombre} · ${observacion.nivelEtiqueta}',
                      style: pw.TextStyle(
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      observacion.espacioNombre?.trim().isNotEmpty == true
                          ? 'Espacio: ${observacion.espacioNombre}'
                          : 'Elemento: ${observacion.elementoCodigo}',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Estado: ${observacion.estado.etiqueta}',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Fecha: ${DateFormat('dd/MM/yyyy HH:mm').format(observacion.fechaCreacion)}',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                    pw.SizedBox(height: 8),
                    pw.Text(
                      observacion.descripcion,
                      style: const pw.TextStyle(fontSize: 11),
                    ),
                    if (_claveImagen(observacion) != null &&
                        imagenesPorClave
                            .containsKey(_claveImagen(observacion))) ...[
                      pw.SizedBox(height: 10),
                      pw.ClipRRect(
                        horizontalRadius: 8,
                        verticalRadius: 8,
                        child: pw.Image(
                          imagenesPorClave[_claveImagen(observacion)]!,
                          width: 180,
                          height: 130,
                          fit: pw.BoxFit.cover,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );

    final dir = await getApplicationDocumentsDirectory();
    final fechaFmt = DateFormat('yyyy-MM-dd_HH-mm').format(DateTime.now());
    final file = File('${dir.path}/Observaciones_${casa.id}_$fechaFmt.pdf');
    await file.writeAsBytes(await pdf.save());
    return file;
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
          bytes = await File(observacion.fotoPath!).readAsBytes();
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
