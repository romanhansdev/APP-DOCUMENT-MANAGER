import 'dart:io';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/riesgo_model.dart';

class RiesgoPdfService {
  static Future<File> generarConsolidadoPdf({
    required List<Riesgo> riesgos,
    required String obraNombre,
    String titulo = 'Reporte formal de riesgos',
  }) async {
    final pdf = pw.Document();
    final fechaFmt = DateFormat('yyyy-MM-dd_HH-mm').format(DateTime.now());
    final riesgosOrdenados = List<Riesgo>.from(riesgos)
      ..sort((a, b) => b.fecha.compareTo(a.fecha));
    final bloquesRiesgos = <pw.Widget>[];
    for (final riesgo in riesgosOrdenados) {
      bloquesRiesgos.add(await _buildRiesgoResumen(riesgo));
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        build: (context) => [
          _buildReporteCabecera(
            titulo: titulo,
            obraNombre: obraNombre,
            total: riesgosOrdenados.length,
          ),
          pw.SizedBox(height: 16),
          if (riesgosOrdenados.isEmpty)
            _buildBloqueTexto('No hay riesgos para el filtro seleccionado.')
          else
            ...bloquesRiesgos,
        ],
      ),
    );

    final dir = await getApplicationDocumentsDirectory();
    final nombreSeguro = obraNombre
        .replaceAll(RegExp(r'[^a-zA-Z0-9_-]+'), '_')
        .replaceAll(RegExp(r'_+'), '_');
    final file =
        File('${dir.path}/Reporte_Riesgos_${nombreSeguro}_$fechaFmt.pdf');
    await file.writeAsBytes(await pdf.save());
    return file;
  }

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

  static pw.Widget _buildReporteCabecera({
    required String titulo,
    required String obraNombre,
    required int total,
  }) {
    final fecha = DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now());

    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        color: PdfColor.fromHex('#0A6784'),
        borderRadius: pw.BorderRadius.circular(10),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            titulo,
            style: pw.TextStyle(
              fontSize: 18,
              color: PdfColors.white,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            'Obra: $obraNombre',
            style: const pw.TextStyle(fontSize: 11, color: PdfColors.white),
          ),
          pw.Text(
            'Generado: $fecha',
            style: const pw.TextStyle(fontSize: 11, color: PdfColors.white),
          ),
          pw.Text(
            'Hallazgos incluidos: $total',
            style: const pw.TextStyle(fontSize: 11, color: PdfColors.white),
          ),
        ],
      ),
    );
  }

  static Future<pw.Widget> _buildRiesgoResumen(Riesgo riesgo) async {
    final fecha = DateFormat('dd/MM/yyyy HH:mm').format(riesgo.fecha);
    final fechaLevantamiento = riesgo.fechaLevantamiento == null
        ? 'Pendiente'
        : DateFormat('dd/MM/yyyy HH:mm').format(riesgo.fechaLevantamiento!);
    final fotosHallazgo = await _cargarImagenes(riesgo.fotoPaths.take(2));
    final fotosLevantamiento = await _cargarImagenes(
      riesgo.evidenciaLevantamientoPaths.take(2),
    );

    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 12),
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColor.fromHex('#D7E2EA')),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Text(
                  '${riesgo.id} · ${riesgo.area}',
                  style: pw.TextStyle(
                    fontSize: 13,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex(
                    riesgo.estado == EstadoRiesgo.controlado
                        ? '#E7F6ED'
                        : '#FFF1E1',
                  ),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Text(
                  riesgo.estado.etiqueta,
                  style: pw.TextStyle(
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 8),
          _buildReporteFila('Ubicación', riesgo.ubicacion),
          _buildReporteFila('Gravedad', riesgo.nivel.etiqueta),
          _buildReporteFila('Responsable', riesgo.responsable),
          _buildReporteFila('Registrado', '$fecha por ${riesgo.registradoPor}'),
          _buildReporteFila('Levantamiento', fechaLevantamiento),
          pw.SizedBox(height: 6),
          _buildBloqueTexto(riesgo.descripcion),
          if (riesgo.accionInmediata.trim().isNotEmpty) ...[
            pw.SizedBox(height: 6),
            _buildReporteFila('Acción inmediata', riesgo.accionInmediata),
          ],
          if (fotosHallazgo.isNotEmpty) ...[
            pw.SizedBox(height: 8),
            _buildBloqueTitulo('Fotografía del hallazgo'),
            pw.SizedBox(height: 6),
            _buildGaleria(fotosHallazgo),
          ],
          if (fotosLevantamiento.isNotEmpty) ...[
            pw.SizedBox(height: 8),
            _buildBloqueTitulo('Evidencia de levantamiento'),
            pw.SizedBox(height: 6),
            _buildGaleria(fotosLevantamiento),
          ],
        ],
      ),
    );
  }

  static pw.Widget _buildReporteFila(String etiqueta, String valor) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 3),
      child: pw.RichText(
        text: pw.TextSpan(
          children: [
            pw.TextSpan(
              text: '$etiqueta: ',
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.TextSpan(
              text: valor,
              style: const pw.TextStyle(fontSize: 10),
            ),
          ],
        ),
      ),
    );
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
    Iterable<String> paths,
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
