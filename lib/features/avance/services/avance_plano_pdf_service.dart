import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../data/models/avance_estado.dart';
import '../data/models/avance_partida_model.dart';
import '../data/models/departamento_model.dart';
import '../data/models/partida_model.dart';
import '../data/models/plano_model.dart';

class AvancePlanoPdfExport {
  const AvancePlanoPdfExport({
    required this.bytes,
    required this.filename,
  });

  final Uint8List bytes;
  final String filename;
}

class AvancePlanoPdfService {
  static Future<AvancePlanoPdfExport> build({
    required PlanoModel plano,
    required PartidaModel partida,
    required List<DepartamentoModel> departamentos,
    required Map<int, AvancePartidaModel> avancePorDepartamento,
  }) async {
    final pdf = pw.Document();
    final imageBytes = await rootBundle.load(
      plano.imageUrl.replaceFirst(RegExp('^/'), ''),
    );
    final planoImage = pw.MemoryImage(imageBytes.buffer.asUint8List());
    final fechaFmt = DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now());
    final inicioFmt = DateFormat('dd/MM/yyyy').format(partida.fechaInicio);
    final terminoFmt = DateFormat('dd/MM/yyyy').format(partida.fechaTermino);
    final conteos = _conteos(departamentos, avancePorDepartamento);
    final total = departamentos.length;
    final realizados = conteos[AvanceEstado.realizado] ?? 0;
    final porcentaje = total == 0 ? 0 : (realizados / total * 100);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(22),
        build: (context) {
          return [
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Plan de avance',
                      style: pw.TextStyle(
                        fontSize: 20,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      '${plano.nombre} · ${partida.nombre}',
                      style: const pw.TextStyle(fontSize: 12),
                    ),
                    pw.Text(
                      'Periodo: $inicioFmt - $terminoFmt',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text('Generado: $fechaFmt'),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      '${porcentaje.toStringAsFixed(1)}% realizado',
                      style: pw.TextStyle(
                        fontSize: 14,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColor.fromHex('#2E7D32'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 8),
            _legend(),
            pw.SizedBox(height: 6),
            pw.Container(
              height: 385,
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColor.fromHex('#D7E1EA')),
              ),
              child: pw.CustomPaint(
                foregroundPainter: (canvas, size) {
                  for (final departamento in departamentos) {
                    final estado =
                        avancePorDepartamento[departamento.id]?.estado ??
                            AvanceEstado.sinDatos;
                    _paintDepartamento(canvas, size, departamento, estado);
                  }
                  for (final departamento in departamentos) {
                    _paintEtiquetaDepartamento(canvas, size, departamento);
                  }
                },
                child: pw.Image(
                  planoImage,
                  fit: pw.BoxFit.fill,
                ),
              ),
            ),
            pw.SizedBox(height: 8),
            pw.Row(
              children: [
                _metric('Total unidades', total.toString()),
                pw.SizedBox(width: 8),
                _metric(
                  'Realizadas',
                  (conteos[AvanceEstado.realizado] ?? 0).toString(),
                ),
                pw.SizedBox(width: 8),
                _metric(
                  'En proceso',
                  (conteos[AvanceEstado.enProceso] ?? 0).toString(),
                ),
                pw.SizedBox(width: 8),
                _metric(
                  'Por hacer',
                  (conteos[AvanceEstado.porHacer] ?? 0).toString(),
                ),
                pw.SizedBox(width: 8),
                _metric(
                  'Sin datos',
                  (conteos[AvanceEstado.sinDatos] ?? 0).toString(),
                ),
              ],
            ),
            pw.SizedBox(height: 8),
            _tablaDepartamentos(departamentos, avancePorDepartamento),
          ];
        },
      ),
    );

    final filename =
        'avance_${_slug(plano.nombre)}_${_slug(partida.nombre)}_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.pdf';
    return AvancePlanoPdfExport(
      bytes: await pdf.save(),
      filename: filename,
    );
  }

  static Map<AvanceEstado, int> _conteos(
    List<DepartamentoModel> departamentos,
    Map<int, AvancePartidaModel> avancePorDepartamento,
  ) {
    final conteos = {for (final estado in AvanceEstado.values) estado: 0};
    for (final departamento in departamentos) {
      final estado = avancePorDepartamento[departamento.id]?.estado ??
          AvanceEstado.sinDatos;
      conteos[estado] = (conteos[estado] ?? 0) + 1;
    }
    return conteos;
  }

  static pw.Widget _legend() {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.end,
      children: [
        _legendItem('Realizado', AvanceEstado.realizado),
        _legendItem('En proceso', AvanceEstado.enProceso),
        _legendItem('Por hacer', AvanceEstado.porHacer),
        _legendItem('Sin datos', AvanceEstado.sinDatos),
      ],
    );
  }

  static pw.Widget _legendItem(String label, AvanceEstado estado) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(left: 10),
      child: pw.Row(
        children: [
          pw.Container(
            width: 8,
            height: 8,
            decoration: pw.BoxDecoration(
              color: _strokeColor(estado),
              shape: pw.BoxShape.circle,
            ),
          ),
          pw.SizedBox(width: 4),
          pw.Text(label, style: const pw.TextStyle(fontSize: 9)),
        ],
      ),
    );
  }

  static pw.Widget _metric(String label, String value) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(8),
        decoration: pw.BoxDecoration(
          color: PdfColor.fromHex('#F4F7FB'),
          border: pw.Border.all(color: PdfColor.fromHex('#D7E1EA')),
          borderRadius: pw.BorderRadius.circular(6),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: 16,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.Text(label, style: const pw.TextStyle(fontSize: 9)),
          ],
        ),
      ),
    );
  }

  static pw.Widget _tablaDepartamentos(
    List<DepartamentoModel> departamentos,
    Map<int, AvancePartidaModel> avancePorDepartamento,
  ) {
    final ordenados = [...departamentos]
      ..sort((a, b) => a.numero.compareTo(b.numero));
    return pw.TableHelper.fromTextArray(
      border: pw.TableBorder.all(color: PdfColor.fromHex('#D7E1EA')),
      headerDecoration: pw.BoxDecoration(color: PdfColor.fromHex('#EAF3FA')),
      headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
      cellStyle: const pw.TextStyle(fontSize: 9),
      headers: const [
        'Unidad',
        'Estado',
        '% pago',
        'Observacion',
        'Actualizado'
      ],
      data: ordenados.map((departamento) {
        final avance = avancePorDepartamento[departamento.id];
        final estado = avance?.estado ?? AvanceEstado.sinDatos;
        return [
          departamento.numero,
          estado.label,
          _porcentajePago(estado),
          avance?.observacion ?? '',
          avance == null
              ? ''
              : DateFormat('dd/MM/yyyy HH:mm').format(avance.updatedAt),
        ];
      }).toList(),
    );
  }

  static void _paintDepartamento(
    PdfGraphics canvas,
    PdfPoint size,
    DepartamentoModel departamento,
    AvanceEstado estado,
  ) {
    if (departamento.poligono.length < 3) {
      return;
    }

    final puntos = departamento.poligono
        .map((punto) => PdfPoint(punto.dx * size.x, size.y - punto.dy * size.y))
        .toList();

    _paintHachurado(canvas, puntos, estado);

    canvas
      ..saveContext()
      ..setStrokeColor(_strokeColor(estado))
      ..setLineWidth(_strokeWidth(estado))
      ..setLineJoin(PdfLineJoin.round)
      ..setLineCap(PdfLineCap.round)
      ..moveTo(puntos.first.x, puntos.first.y);

    for (final punto in puntos.skip(1)) {
      canvas.lineTo(punto.x, punto.y);
    }
    canvas.strokePath(close: true);
    canvas.restoreContext();
  }

  static void _paintHachurado(
    PdfGraphics canvas,
    List<PdfPoint> puntos,
    AvanceEstado estado,
  ) {
    final color = _hachuradoColor(estado);
    if (color == null) {
      return;
    }

    final minX = puntos.map((punto) => punto.x).reduce((a, b) => a < b ? a : b);
    final maxX = puntos.map((punto) => punto.x).reduce((a, b) => a > b ? a : b);
    final minY = puntos.map((punto) => punto.y).reduce((a, b) => a < b ? a : b);
    final maxY = puntos.map((punto) => punto.y).reduce((a, b) => a > b ? a : b);
    final diagonal = (maxX - minX) + (maxY - minY);
    final spacing = estado == AvanceEstado.realizado ? 18.0 : 16.0;

    canvas
      ..saveContext()
      ..moveTo(puntos.first.x, puntos.first.y);

    for (final punto in puntos.skip(1)) {
      canvas.lineTo(punto.x, punto.y);
    }

    canvas
      ..closePath()
      ..clipPath()
      ..setStrokeColor(color)
      ..setLineWidth(estado == AvanceEstado.enProceso ? 2.4 : 2.0)
      ..setLineCap(PdfLineCap.round);

    for (var start = minX - diagonal;
        start <= maxX + diagonal;
        start += spacing) {
      canvas
        ..moveTo(start, minY - 4)
        ..lineTo(start + diagonal, maxY + 4)
        ..strokePath();
    }

    canvas.restoreContext();
  }

  static void _paintEtiquetaDepartamento(
    PdfGraphics canvas,
    PdfPoint size,
    DepartamentoModel departamento,
  ) {
    if (departamento.poligono.isEmpty) {
      return;
    }

    final centroX =
        departamento.poligono.map((punto) => punto.dx).reduce((a, b) => a + b) /
            departamento.poligono.length;
    final centroY =
        departamento.poligono.map((punto) => punto.dy).reduce((a, b) => a + b) /
            departamento.poligono.length;
    final x = centroX * size.x;
    final y = size.y - centroY * size.y;
    final font = canvas.defaultFont;
    if (font == null) {
      return;
    }

    final label = departamento.numero;
    final width = 7.0 + label.length * 4.8;
    const height = 13.0;

    canvas
      ..saveContext()
      ..setFillColor(PdfColor.fromHex('#FFFFFFCC'))
      ..drawRect(x - width / 2, y - height / 2, width, height)
      ..fillPath()
      ..setStrokeColor(PdfColor.fromHex('#1C3548'))
      ..setLineWidth(0.5)
      ..drawRect(x - width / 2, y - height / 2, width, height)
      ..strokePath()
      ..setFillColor(PdfColor.fromHex('#1C3548'))
      ..drawString(font, 7.5, label, x - width / 2 + 3.5, y - 2.8)
      ..restoreContext();
  }

  static PdfColor? _hachuradoColor(AvanceEstado estado) {
    switch (estado) {
      case AvanceEstado.realizado:
        return const PdfColor(0.25, 0.60, 0.18, 0.62);
      case AvanceEstado.enProceso:
        return const PdfColor(0.82, 0.90, 0.02, 0.68);
      case AvanceEstado.porHacer:
        return const PdfColor(0.86, 0.12, 0.13, 0.46);
      case AvanceEstado.sinDatos:
        return null;
    }
  }

  static String _porcentajePago(AvanceEstado estado) {
    switch (estado) {
      case AvanceEstado.realizado:
        return '100%';
      case AvanceEstado.enProceso:
        return '50%';
      case AvanceEstado.porHacer:
      case AvanceEstado.sinDatos:
        return '0%';
    }
  }

  static PdfColor _strokeColor(AvanceEstado estado) {
    switch (estado) {
      case AvanceEstado.realizado:
        return PdfColor.fromHex('#2E7D32');
      case AvanceEstado.enProceso:
        return PdfColor.fromHex('#7CB342');
      case AvanceEstado.porHacer:
        return PdfColor.fromHex('#D32F2F');
      case AvanceEstado.sinDatos:
        return PdfColor.fromHex('#757575');
    }
  }

  static double _strokeWidth(AvanceEstado estado) {
    switch (estado) {
      case AvanceEstado.realizado:
      case AvanceEstado.enProceso:
        return 2.2;
      case AvanceEstado.porHacer:
        return 1.8;
      case AvanceEstado.sinDatos:
        return 1.0;
    }
  }

  static String _slug(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp('[^a-z0-9]+'), '_')
        .replaceAll(RegExp('(^_|_\$)'), '');
  }
}
