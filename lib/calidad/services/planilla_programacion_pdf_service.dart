import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'planilla_programacion_excel_service.dart';

class PlanillaProgramacionPdfExport {
  const PlanillaProgramacionPdfExport({
    required this.filename,
    required this.bytes,
  });

  final String filename;
  final Uint8List bytes;
}

class PlanillaProgramacionPdfService {
  static Future<PlanillaProgramacionPdfExport> build({
    required String proyectoNombre,
    required DateTime mesVisible,
    required List<DateTime> diasDelMes,
    required List<PlanillaProgramacionCasaExportData> casas,
    required List<PlanillaProgramacionAlertaExportData> alertas,
  }) async {
    final pdf = pw.Document();
    final mesTexto = DateFormat('MMMM yyyy', 'es_CL').format(mesVisible);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(20),
        build: (_) => [
          _buildCabecera(
            proyectoNombre: proyectoNombre,
            mesTexto: mesTexto,
            casas: casas,
          ),
          pw.SizedBox(height: 14),
          _buildAlertas(alertas),
          pw.SizedBox(height: 16),
          ...casas.expand(
            (casa) => [
              _buildTituloCasa(casa),
              pw.SizedBox(height: 8),
              _buildTablaCasa(diasDelMes: diasDelMes, casa: casa),
              pw.SizedBox(height: 18),
            ],
          ),
        ],
      ),
    );

    final bytes = await pdf.save();
    final mesToken = DateFormat('yyyy_MM', 'es_CL').format(mesVisible);
    return PlanillaProgramacionPdfExport(
      filename: 'programacion_${_slug(proyectoNombre)}_$mesToken.pdf',
      bytes: Uint8List.fromList(bytes),
    );
  }

  static pw.Widget _buildCabecera({
    required String proyectoNombre,
    required String mesTexto,
    required List<PlanillaProgramacionCasaExportData> casas,
  }) {
    final cumplimiento = casas.isEmpty
        ? 0.0
        : casas
                .map((casa) => casa.cumplimientoPromedio)
                .reduce((a, b) => a + b) /
            casas.length;

    return pw.Container(
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        color: PdfColor.fromHex('#EEF5FB'),
        borderRadius: pw.BorderRadius.circular(16),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Planilla de programación',
            style: pw.TextStyle(
              fontSize: 20,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            '$proyectoNombre · $mesTexto',
            style: const pw.TextStyle(fontSize: 11),
          ),
          pw.SizedBox(height: 10),
          pw.Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _chipResumen('Casas: ${casas.length}'),
              _chipResumen(
                'Cumplimiento: ${cumplimiento.toStringAsFixed(0)}%',
              ),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildAlertas(
    List<PlanillaProgramacionAlertaExportData> alertas,
  ) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Alertas de plazo',
          style: pw.TextStyle(
            fontSize: 14,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 8),
        if (alertas.isEmpty)
          pw.Text(
            'No hay alertas activas para esta selección.',
            style: const pw.TextStyle(fontSize: 10),
          )
        else
          pw.Column(
            children: alertas
                .map(
                  (alerta) => pw.Container(
                    margin: const pw.EdgeInsets.only(bottom: 6),
                    padding: const pw.EdgeInsets.all(8),
                    decoration: pw.BoxDecoration(
                      color: PdfColor.fromHex('#FFF7E7'),
                      borderRadius: pw.BorderRadius.circular(10),
                    ),
                    child: pw.Text(
                      '${alerta.casaNombre} · ${alerta.actividad} · ${alerta.responsable} · ${alerta.estado} · vence ${DateFormat('dd/MM/yyyy').format(alerta.fechaTermino)}',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                  ),
                )
                .toList(),
          ),
      ],
    );
  }

  static pw.Widget _buildTituloCasa(
    PlanillaProgramacionCasaExportData casa,
  ) {
    return pw.Row(
      children: [
        pw.Text(
          casa.casaNombre,
          style: pw.TextStyle(
            fontSize: 14,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(width: 10),
        _chipResumen(
          '${casa.cumplimientoPromedio.toStringAsFixed(0)}% avance',
        ),
      ],
    );
  }

  static pw.Widget _buildTablaCasa({
    required List<DateTime> diasDelMes,
    required PlanillaProgramacionCasaExportData casa,
  }) {
    final headers = <String>[
      'Actividad',
      'Responsable',
      'Inicio',
      'Término',
      'Meta',
      ...diasDelMes.map((dia) => '${_weekdayAbrev(dia)} ${dia.day}'),
    ];

    final rows = casa.filas.map((fila) {
      final valoresCeldas = diasDelMes.map((dia) {
        final celda = fila.celdas.cast<dynamic>().firstWhere(
              (item) =>
                  item != null &&
                  item.fecha.year == dia.year &&
                  item.fecha.month == dia.month &&
                  item.fecha.day == dia.day,
              orElse: () => null,
            );
        return celda?.valor?.toString() ?? '';
      });

      return <String>[
        fila.actividad,
        fila.responsable,
        DateFormat('dd/MM').format(fila.fechaInicio),
        DateFormat('dd/MM').format(fila.fechaTermino),
        fila.meta,
        ...valoresCeldas,
      ];
    }).toList(growable: false);

    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: rows,
      headerStyle: pw.TextStyle(
        fontSize: 8,
        fontWeight: pw.FontWeight.bold,
      ),
      cellStyle: const pw.TextStyle(fontSize: 7),
      headerDecoration: pw.BoxDecoration(
        color: PdfColor.fromHex('#EAF0F5'),
      ),
      cellAlignment: pw.Alignment.centerLeft,
      cellPadding: const pw.EdgeInsets.all(4),
      border: pw.TableBorder.all(color: PdfColor.fromHex('#D7E1EA')),
      columnWidths: {
        0: const pw.FixedColumnWidth(82),
        1: const pw.FixedColumnWidth(78),
        2: const pw.FixedColumnWidth(36),
        3: const pw.FixedColumnWidth(36),
        4: const pw.FixedColumnWidth(48),
      },
    );
  }

  static pw.Widget _chipResumen(String texto) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: pw.BoxDecoration(
        color: PdfColor.fromHex('#D9E9F6'),
        borderRadius: pw.BorderRadius.circular(999),
      ),
      child: pw.Text(
        texto,
        style: const pw.TextStyle(fontSize: 9),
      ),
    );
  }

  static String _weekdayAbrev(DateTime fecha) {
    const mapa = {
      DateTime.monday: 'L',
      DateTime.tuesday: 'MA',
      DateTime.wednesday: 'MI',
      DateTime.thursday: 'J',
      DateTime.friday: 'V',
      DateTime.saturday: 'S',
      DateTime.sunday: 'D',
    };
    return mapa[fecha.weekday] ?? '';
  }

  static String _slug(String value) {
    return value
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ñ', 'n')
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
  }
}
