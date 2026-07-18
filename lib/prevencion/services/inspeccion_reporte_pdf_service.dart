import 'dart:io';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/inspeccion_reporte_model.dart';

class InspeccionReportePdfService {
  static Future<File> generarReportePdf({
    required InspeccionReporte inspeccion,
  }) async {
    final pdf = pw.Document();
    final fechaFmt = DateFormat('yyyy-MM-dd_HH-mm').format(DateTime.now());
    final fotosIniciales = await _cargarImagenes(inspeccion.fotoPaths);
    final fotosCierre = await _cargarImagenes(inspeccion.evidenciaCierrePaths);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        build: (context) => [
          _buildCabecera(inspeccion),
          pw.SizedBox(height: 16),
          _buildBloqueTitulo('Descripción general'),
          _buildBloqueTexto(inspeccion.descripcionGeneral),
          pw.SizedBox(height: 10),
          _buildBloqueTitulo('Acciones inmediatas'),
          _buildBloqueTexto(inspeccion.accionesInmediatas),
          if (inspeccion.comentario.trim().isNotEmpty) ...[
            pw.SizedBox(height: 10),
            _buildBloqueTitulo('Comentario inicial'),
            _buildBloqueTexto(inspeccion.comentario),
          ],
          pw.SizedBox(height: 14),
          _buildBloqueTitulo('Checklist preventivo'),
          pw.SizedBox(height: 8),
          _buildChecklist(inspeccion.checklist),
          if (fotosIniciales.isNotEmpty) ...[
            pw.SizedBox(height: 14),
            _buildBloqueTitulo('Evidencia fotográfica inicial'),
            pw.SizedBox(height: 8),
            _buildGaleria(fotosIniciales),
          ],
          if (inspeccion.estado == EstadoInspeccion.cerrada ||
              inspeccion.fechaCierre != null ||
              inspeccion.comentarioCierre.trim().isNotEmpty ||
              fotosCierre.isNotEmpty) ...[
            pw.SizedBox(height: 16),
            _buildBloqueTitulo('Cierre formal del reporte'),
            pw.SizedBox(height: 8),
            _buildTablaCierre(inspeccion),
          ],
          if (inspeccion.comentarioCierre.trim().isNotEmpty) ...[
            pw.SizedBox(height: 10),
            _buildBloqueTexto(inspeccion.comentarioCierre),
          ],
          if (fotosCierre.isNotEmpty) ...[
            pw.SizedBox(height: 12),
            _buildBloqueTitulo('Evidencia de cierre'),
            pw.SizedBox(height: 8),
            _buildGaleria(fotosCierre),
          ],
        ],
      ),
    );

    final dir = await getApplicationDocumentsDirectory();
    final nombreSeguro = inspeccion.id.replaceAll('/', '-');
    final file = File(
      '${dir.path}/Inspeccion_Reporte_${nombreSeguro}_$fechaFmt.pdf',
    );
    await file.writeAsBytes(await pdf.save());
    return file;
  }

  static pw.Widget _buildCabecera(InspeccionReporte inspeccion) {
    final registros = [
      ('ID Reporte', inspeccion.id),
      ('Obra', inspeccion.obraNombre),
      ('Sector', inspeccion.sector),
      ('Inspector', inspeccion.inspector),
      ('Tipo', inspeccion.tipo.etiqueta),
      ('Resultado', inspeccion.resultado.etiqueta),
      ('Estado', inspeccion.estado.etiqueta),
      ('Creación', DateFormat('dd/MM/yyyy HH:mm').format(inspeccion.fecha)),
      ('Registrado por', inspeccion.registradoPor),
    ];

    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: PdfColor.fromHex('#2980B9'),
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
                  color: PdfColor.fromHex('#1F6D9E'),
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

  static pw.Widget _buildChecklist(List<ItemChecklistInspeccion> checklist) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColor.fromHex('#DCEAF4')),
      children: checklist
          .map(
            (item) => pw.TableRow(
              children: [
                pw.Container(
                  width: 48,
                  color: item.cumplido
                      ? PdfColor.fromHex('#EAF7EF')
                      : PdfColor.fromHex('#FFF2D8'),
                  padding: const pw.EdgeInsets.all(8),
                  child: pw.Text(
                    item.cumplido ? 'OK' : 'NO',
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
                pw.Padding(
                  padding: const pw.EdgeInsets.all(8),
                  child: pw.Text(
                    item.titulo,
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ),
              ],
            ),
          )
          .toList(),
    );
  }

  static pw.Widget _buildTablaCierre(InspeccionReporte inspeccion) {
    final items = [
      ('Estado', inspeccion.estado.etiqueta),
      ('Cerrado por', inspeccion.cerradoPor ?? 'Pendiente'),
      (
        'Fecha cierre',
        inspeccion.fechaCierre == null
            ? 'Pendiente'
            : DateFormat('dd/MM/yyyy HH:mm').format(inspeccion.fechaCierre!),
      ),
      ('Fotos cierre', inspeccion.evidenciaCierrePaths.length.toString()),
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
        // Ignora archivos faltantes o corruptos para no bloquear el PDF.
      }
    }
    return imagenes;
  }
}
