import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/asistente_charla_model.dart';
import '../models/charla_seguridad_model.dart';

class CharlaSeguridadPdfService {
  static Future<File> generarCharlaPdf({
    required CharlaSeguridad charla,
  }) async {
    final pdf = pw.Document();
    final fechaFmt = DateFormat('yyyy-MM-dd_HH-mm').format(DateTime.now());
    final fotoPersonal = await _cargarImagen(charla.fotoPersonalPath);
    final fotoRegistro = await _cargarImagen(charla.fotoRegistroFirmadoSegura);
    final firmas = await _cargarFirmas(charla.asistentesDetalle);
    // Firma con clave: el documento sellado vive en el servidor; aquí va su huella SHA-256.
    final firmasClave = [
      for (final a in charla.asistentesDetalle)
        if (a.firmaPath?.startsWith('clave:') ?? false)
          '${a.nombre}${a.rut == null ? '' : ' (${a.rut})'} · SHA-256 ${a.firmaPath!.split(':').last}',
    ];

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        build: (context) => [
          _buildCabecera(charla),
          pw.SizedBox(height: 16),
          _buildBloqueTitulo('Objetivo'),
          _buildBloqueTexto(charla.objetivo),
          pw.SizedBox(height: 10),
          _buildBloqueTitulo('Acuerdos y compromisos'),
          _buildBloqueTexto(charla.acuerdos),
          if (charla.riesgosClaves.isNotEmpty) ...[
            pw.SizedBox(height: 12),
            _buildBloqueTitulo('Riesgos clave tratados'),
            _buildLista(charla.riesgosClaves),
          ],
          if (charla.referenciasNormativas.isNotEmpty) ...[
            pw.SizedBox(height: 12),
            _buildBloqueTitulo('Referencias normativas'),
            _buildLista(charla.referenciasNormativas),
          ],
          pw.SizedBox(height: 14),
          _buildBloqueTitulo('Asistentes'),
          pw.SizedBox(height: 8),
          _buildTablaAsistentes(charla),
          if (firmasClave.isNotEmpty) ...[
            pw.SizedBox(height: 14),
            _buildBloqueTitulo('Asistencia firmada por cada trabajador con su clave'),
            pw.SizedBox(height: 8),
            _buildLista(firmasClave),
          ],
          if (firmas.isNotEmpty) ...[
            pw.SizedBox(height: 14),
            _buildBloqueTitulo('Firmas registradas (sistema anterior)'),
            pw.SizedBox(height: 8),
            _buildFirmas(firmas),
          ],
          pw.SizedBox(height: 16),
          _buildBloqueTitulo('Evidencia obligatoria de terreno'),
          pw.SizedBox(height: 8),
          _buildEvidenciaTerreno(
            fotoPersonal: fotoPersonal,
            fotoRegistro: fotoRegistro,
          ),
        ],
      ),
    );

    final dir = await getApplicationDocumentsDirectory();
    final nombreSeguro = charla.id.replaceAll('/', '-');
    final file =
        File('${dir.path}/Charla_Seguridad_${nombreSeguro}_$fechaFmt.pdf');
    await file.writeAsBytes(await pdf.save());
    return file;
  }

  static pw.Widget _buildCabecera(CharlaSeguridad charla) {
    final registros = [
      ('ID Charla', charla.id),
      ('Obra', charla.obraNombre),
      ('Supervisor', charla.supervisor),
      ('Sector', charla.sector),
      ('Tema', charla.tema),
      ('Estado', charla.estado.etiqueta),
      ('Fecha', DateFormat('dd/MM/yyyy HH:mm').format(charla.fecha)),
      ('Registrado por', charla.registradoPor),
      ('Asistentes', charla.totalAsistentes.toString()),
      (
        'Evidencia',
        charla.tieneEvidenciaTerrenoCompleta ? 'Completa' : 'Incompleta',
      ),
    ];

    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: PdfColor.fromHex('#8E44AD'),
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
                  color: PdfColor.fromHex('#74408C'),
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
      style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
    );
  }

  static pw.Widget _buildBloqueTexto(String texto) {
    return pw.Text(texto, style: const pw.TextStyle(fontSize: 11));
  }

  static pw.Widget _buildLista(List<String> items) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: items
          .map(
            (item) => pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 4),
              child:
                  pw.Text('• $item', style: const pw.TextStyle(fontSize: 10)),
            ),
          )
          .toList(),
    );
  }

  static pw.Widget _buildTablaAsistentes(CharlaSeguridad charla) {
    final asistentes = charla.asistentesDetalle.isNotEmpty
        ? charla.asistentesDetalle
        : charla.asistentes
            .map((nombre) => AsistenteCharla(nombre: nombre))
            .toList();

    if (asistentes.isEmpty) {
      return _buildVacio('Sin asistentes registrados.');
    }

    return pw.Table(
      border: pw.TableBorder.all(color: PdfColor.fromHex('#E4D7ED')),
      children: [
        pw.TableRow(
          decoration: pw.BoxDecoration(color: PdfColor.fromHex('#F4ECF7')),
          children: ['Nombre', 'RUT', 'Tipo', 'Firma']
              .map(
                (header) => pw.Padding(
                  padding: const pw.EdgeInsets.all(7),
                  child: pw.Text(
                    header,
                    style: pw.TextStyle(
                      fontSize: 9,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        ...asistentes.map(
          (asistente) => pw.TableRow(
            children: [
              asistente.nombre,
              asistente.rut ?? '-',
              asistente.tipo.etiqueta,
              asistente.tieneFirmaDigital ? 'Digital' : 'Pendiente',
            ]
                .map(
                  (value) => pw.Padding(
                    padding: const pw.EdgeInsets.all(7),
                    child:
                        pw.Text(value, style: const pw.TextStyle(fontSize: 9)),
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildFirmas(
      List<({String nombre, pw.MemoryImage firma})> firmas) {
    return pw.Wrap(
      spacing: 10,
      runSpacing: 10,
      children: firmas
          .map(
            (item) => pw.Container(
              width: 160,
              padding: const pw.EdgeInsets.all(8),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColor.fromHex('#E4D7ED')),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    item.nombre,
                    style: pw.TextStyle(
                      fontSize: 9,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 6),
                  pw.Image(item.firma,
                      width: 140, height: 60, fit: pw.BoxFit.contain),
                ],
              ),
            ),
          )
          .toList(),
    );
  }

  static pw.Widget _buildEvidenciaTerreno({
    required pw.MemoryImage? fotoPersonal,
    required pw.MemoryImage? fotoRegistro,
  }) {
    return pw.Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _buildFotoEvidencia('Foto del personal presente', fotoPersonal),
        _buildFotoEvidencia('Foto de charla física firmada', fotoRegistro),
      ],
    );
  }

  static pw.Widget _buildFotoEvidencia(String titulo, pw.MemoryImage? imagen) {
    return pw.Container(
      width: 250,
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColor.fromHex('#E4D7ED')),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            titulo,
            style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          if (imagen == null)
            _buildVacio('Evidencia no cargada.')
          else
            pw.Image(imagen, width: 230, height: 150, fit: pw.BoxFit.cover),
        ],
      ),
    );
  }

  static pw.Widget _buildVacio(String texto) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(10),
      color: PdfColor.fromHex('#F4F4F4'),
      child: pw.Text(texto, style: const pw.TextStyle(fontSize: 10)),
    );
  }

  static Future<List<({String nombre, pw.MemoryImage firma})>> _cargarFirmas(
    List<AsistenteCharla> asistentes,
  ) async {
    final firmas = <({String nombre, pw.MemoryImage firma})>[];
    for (final asistente in asistentes) {
      final imagen = await _cargarImagen(asistente.firmaPath);
      if (imagen != null) {
        firmas.add((nombre: asistente.nombre, firma: imagen));
      }
    }
    return firmas;
  }

  static Future<pw.MemoryImage?> _cargarImagen(String? source) async {
    if (source == null || source.trim().isEmpty || source.startsWith('clave:')) {
      return null;
    }

    try {
      Uint8List bytes;
      if (source.startsWith('data:image/')) {
        bytes = base64Decode(source.split(',').last);
      } else {
        bytes = await File(source).readAsBytes();
      }
      if (bytes.isEmpty) {
        return null;
      }
      return pw.MemoryImage(bytes);
    } catch (_) {
      return null;
    }
  }
}
