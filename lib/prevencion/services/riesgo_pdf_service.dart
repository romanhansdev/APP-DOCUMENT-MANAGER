import 'dart:io';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/riesgo_model.dart';

class RiesgoPdfService {
  static Future<File> generarRegistroPdf({
    required Riesgo riesgo,
  }) async {
    final pdf = pw.Document();
    final fechaFmt = DateFormat('yyyy-MM-dd_HH-mm').format(DateTime.now());

    final fotosHallazgo = await _cargarImagenes(riesgo.fotoPaths);
    final fotosLevantamiento = await _cargarImagenes(
      riesgo.evidenciaLevantamientoPaths,
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        build: (context) => [
          _buildCabecera(riesgo),
          pw.SizedBox(height: 16),
          _buildBloqueTitulo('Pregunta'),
          _buildBloqueTexto(riesgo.area),
          pw.SizedBox(height: 10),
          _buildBloqueTitulo('Descripción'),
          _buildBloqueTexto(riesgo.descripcion),
          pw.SizedBox(height: 10),
          _buildBloqueTitulo('Ubicación'),
          _buildBloqueTexto(riesgo.ubicacion),
          pw.SizedBox(height: 10),
          _buildBloqueTitulo('Acción inmediata'),
          _buildBloqueTexto(riesgo.accionInmediata),
          if (riesgo.comentario.trim().isNotEmpty) ...[
            pw.SizedBox(height: 10),
            _buildBloqueTitulo('Comentario inicial'),
            _buildBloqueTexto(riesgo.comentario),
          ],
          if (fotosHallazgo.isNotEmpty) ...[
            pw.SizedBox(height: 14),
            _buildBloqueTitulo('Documentos / Evidencia del hallazgo'),
            pw.SizedBox(height: 8),
            _buildGaleria(fotosHallazgo),
          ],
          if (riesgo.estado == EstadoRiesgo.controlado ||
              riesgo.fechaLevantamiento != null ||
              riesgo.comentarioLevantamiento.trim().isNotEmpty ||
              fotosLevantamiento.isNotEmpty) ...[
            pw.SizedBox(height: 16),
            _buildBloqueTitulo('Levantamiento del riesgo'),
            pw.SizedBox(height: 8),
            _buildTablaLevantamiento(riesgo),
          ],
          if (riesgo.comentarioLevantamiento.trim().isNotEmpty) ...[
            pw.SizedBox(height: 10),
            _buildBloqueTexto(riesgo.comentarioLevantamiento),
          ],
          if (fotosLevantamiento.isNotEmpty) ...[
            pw.SizedBox(height: 12),
            _buildBloqueTitulo('Evidencia de levantamiento'),
            pw.SizedBox(height: 8),
            _buildGaleria(fotosLevantamiento),
          ],
        ],
      ),
    );

    final dir = await getApplicationDocumentsDirectory();
    final nombreSeguro = riesgo.id.replaceAll('/', '-');
    final file =
        File('${dir.path}/Registro_Riesgo_${nombreSeguro}_$fechaFmt.pdf');
    await file.writeAsBytes(await pdf.save());
    return file;
  }

  static pw.Widget _buildCabecera(Riesgo riesgo) {
    final registros = [
      ('ID Hallazgo', riesgo.id),
      ('Área', riesgo.area),
      ('Responsable', riesgo.responsable),
      ('Gravedad', riesgo.nivel.etiqueta),
      ('Creación', DateFormat('dd/MM/yyyy HH:mm').format(riesgo.fecha)),
      ('Levantado', riesgo.estado == EstadoRiesgo.controlado ? 'Sí' : 'No'),
      ('Auditor', riesgo.registradoPor),
      (
        'Fecha levantamiento',
        riesgo.fechaLevantamiento == null
            ? 'Pendiente'
            : DateFormat('dd/MM/yyyy HH:mm').format(riesgo.fechaLevantamiento!),
      ),
    ];

    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: PdfColor.fromHex('#0A6784'),
        borderRadius: pw.BorderRadius.circular(10),
      ),
      child: pw.Wrap(
        spacing: 8,
        runSpacing: 8,
        children: registros
            .map(
              (item) => pw.Container(
                width: 240,
                padding: const pw.EdgeInsets.all(8),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#0C5F79'),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      item.$1,
                      style: pw.TextStyle(
                        fontSize: 9,
                        color: PdfColors.white,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      item.$2,
                      style: const pw.TextStyle(
                        fontSize: 11,
                        color: PdfColors.white,
                      ),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  static pw.Widget _buildBloqueTitulo(String titulo) {
    return pw.Text(
      titulo,
      style: pw.TextStyle(
        fontSize: 12,
        fontWeight: pw.FontWeight.bold,
      ),
    );
  }

  static pw.Widget _buildBloqueTexto(String texto) {
    return pw.Text(
      texto,
      style: const pw.TextStyle(fontSize: 11),
    );
  }

  static pw.Widget _buildTablaLevantamiento(Riesgo riesgo) {
    final items = [
      ('Estado', riesgo.estado.etiqueta),
      (
        'Fecha levantamiento',
        riesgo.fechaLevantamiento == null
            ? 'Pendiente'
            : DateFormat('dd/MM/yyyy HH:mm').format(riesgo.fechaLevantamiento!),
      ),
      (
        'Fotos levantamiento',
        riesgo.evidenciaLevantamientoPaths.length.toString(),
      ),
    ];

    return pw.Table(
      border: pw.TableBorder.all(color: PdfColor.fromHex('#CFE8D7')),
      children: items
          .map(
            (item) => pw.TableRow(
              children: [
                pw.Container(
                  color: PdfColor.fromHex('#EDF8F1'),
                  padding: const pw.EdgeInsets.all(8),
                  child: pw.Text(
                    item.$1,
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
                pw.Padding(
                  padding: const pw.EdgeInsets.all(8),
                  child: pw.Text(
                    item.$2,
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ),
              ],
            ),
          )
          .toList(),
    );
  }

  static pw.Widget _buildGaleria(List<pw.MemoryImage> imagenes) {
    return pw.Wrap(
      spacing: 10,
      runSpacing: 10,
      children: imagenes
          .map(
            (imagen) => pw.ClipRRect(
              horizontalRadius: 8,
              verticalRadius: 8,
              child: pw.Image(
                imagen,
                width: 160,
                height: 120,
                fit: pw.BoxFit.cover,
              ),
            ),
          )
          .toList(),
    );
  }

  static Future<List<pw.MemoryImage>> _cargarImagenes(
    List<String> paths,
  ) async {
    final imagenes = <pw.MemoryImage>[];
    for (final path in paths) {
      try {
        final bytes = await File(path).readAsBytes();
        if (bytes.isNotEmpty) {
          imagenes.add(pw.MemoryImage(Uint8List.fromList(bytes)));
        }
      } catch (_) {
        // Ignora archivos faltantes o corruptos para no bloquear la exportación.
      }
    }
    return imagenes;
  }
}
