import 'dart:convert';
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/platform/file_bytes_reader.dart';
import '../data/periodo_produccion.dart';
import '../models/cuadrilla_model.dart';
import '../models/produccion_model.dart';
import '../widgets/ui_calidad.dart' show clp;

final _navy = PdfColor.fromHex('#1F2E4D');
final _naranja = PdfColor.fromHex('#F07A1A');
final _gris = PdfColor.fromHex('#8A8FA3');
final _linea = PdfColor.fromHex('#E1E4EE');
final _fondo = PdfColor.fromHex('#F7F8FB');

enum AgrupacionPago { cuadrilla, trabajador }

/// PDFs de producción: comprobante de una entrega y liquidación de pago por cuadrilla o trabajador.
class PdfProduccionService {
  // ---------------------------------------------------------------------------------------
  // Comprobante de entrega de una partida
  // ---------------------------------------------------------------------------------------

  static Future<Uint8List> comprobanteEntrega(RegistroProduccion r,
      {String? cuadrilla, String? emitidoPor}) async {
    final doc = pw.Document(
        title: 'Comprobante de entrega ${r.unidad}', author: 'DocumentManager');
    final fotos = <(String, pw.MemoryImage)>[];
    for (final (t, a) in [
      ('Trabajo terminado', r.fotoEntrega),
      ('Manifiesto firmado', r.manifiesto),
      ('Respaldo del extra', r.evidenciaExtra)
    ]) {
      final img = await _imagen(a);
      if (img != null) fotos.add((t, img));
    }

    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(32, 30, 32, 36),
      footer: _pie,
      build: (_) => [
        _encabezado('COMPROBANTE DE ENTREGA DE PARTIDA',
            '${r.proyectoNombre} · Folio ${r.id}',
            emitidoPor: emitidoPor),
        pw.SizedBox(height: 16),
        _caja(
            'Datos de la partida',
            pw.Column(children: [
              _dato(
                  'Ubicación',
                  [
                    if (r.torre.isNotEmpty) 'Torre ${r.torre}',
                    if (r.piso.isNotEmpty) 'Piso ${r.piso}',
                    r.unidad
                  ].join(' · ')),
              _dato('Partida', r.partida),
              _dato('Tipo', r.esExtra ? 'Trabajo extra' : 'Contrato'),
              if (cuadrilla != null) _dato('Cuadrilla', cuadrilla),
              _dato('Monto', clp(r.montoClp)),
              _dato('Registrado', fechaDma(r.fechaRegistro)),
              _dato(
                  'Entregado',
                  r.fechaEntrega == null
                      ? 'Pendiente'
                      : fechaDma(r.fechaEntrega!)),
              _dato(
                'Aprobación',
                switch (r.aprobacion) {
                  AprobacionProduccion.aprobado =>
                    'Aprobado${r.fechaAprobacion == null ? '' : ' el ${fechaDma(r.fechaAprobacion!)}'}${r.aprobadoPor == null ? '' : ' por ${r.aprobadoPor}'}',
                  AprobacionProduccion.rechazado =>
                    'Rechazado: ${r.motivoRechazo ?? ''}',
                  AprobacionProduccion.sinRevisar =>
                    r.entregado ? 'Pendiente de aprobación' : 'Sin revisar',
                },
              ),
            ])),
        pw.SizedBox(height: 12),
        _caja(
          'Reparto del monto',
          pw.Table(
            columnWidths: const {
              0: pw.FlexColumnWidth(3),
              1: pw.FlexColumnWidth(1),
              2: pw.FlexColumnWidth(1.4)
            },
            children: [
              _filaTabla(['Trabajador', '%', 'Monto'],
                  enc: true, derecha: {1, 2}),
              for (final m in r.montosPorTrabajador)
                _filaTabla([m.nombre, '${m.porcentaje}%', clp(m.monto)],
                    derecha: {1, 2}),
            ],
          ),
        ),
        if (fotos.isNotEmpty) ...[
          pw.SizedBox(height: 12),
          _caja(
            'Evidencias',
            pw.Wrap(spacing: 10, runSpacing: 10, children: [
              for (final (t, img) in fotos)
                pw.SizedBox(
                  width: 160,
                  child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.ClipRRect(
                            horizontalRadius: 4,
                            verticalRadius: 4,
                            child: pw.Image(img,
                                height: 120, width: 160, fit: pw.BoxFit.cover)),
                        pw.SizedBox(height: 3),
                        pw.Text(t,
                            style: pw.TextStyle(fontSize: 8.5, color: _gris)),
                      ]),
                ),
            ]),
          ),
        ],
        if ((r.descripcion ?? '').isNotEmpty) ...[
          pw.SizedBox(height: 12),
          _caja(
              'Observaciones',
              pw.Text(r.descripcion!,
                  style: const pw.TextStyle(fontSize: 9.5))),
        ],
        pw.SizedBox(height: 12),
        _caja(
            'Historial',
            pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  for (final e in r.historial)
                    pw.Padding(
                      padding: const pw.EdgeInsets.only(bottom: 3),
                      child: pw.Text(
                          '${fechaDma(e.fecha)} ${_hora(e.fecha)} · ${e.texto}${e.autor == null ? '' : ' · ${e.autor}'}',
                          style: const pw.TextStyle(fontSize: 8.5)),
                    ),
                ])),
        pw.SizedBox(height: 34),
        _firmas(['Entrega (trabajador)', 'Recibe conforme (supervisor)']),
      ],
    ));
    return doc.save();
  }

  // ---------------------------------------------------------------------------------------
  // Liquidación de pago: por cuadrilla o por trabajador, por edificio y piso
  // ---------------------------------------------------------------------------------------

  static Future<Uint8List> liquidacion({
    required List<RegistroProduccion> registros,
    required AgrupacionPago agrupacion,
    required List<Cuadrilla> cuadrillas,
    required String obra,
    required String periodo,
    String? emitidoPor,
    bool fotosExtras = true,
    bool manifiestos = false,
  }) async {
    final doc = pw.Document(
        title: 'Liquidación de producción', author: 'DocumentManager');
    final grupos = agruparPago(registros, agrupacion, cuadrillas);
    final total = grupos.fold<int>(0, (s, g) => s + g.total);

    final anexos = <(RegistroProduccion, String, pw.MemoryImage)>[];
    for (final r in registros) {
      if (fotosExtras && r.esExtra) {
        final img =
            await _imagen(r.evidenciaExtra) ?? await _imagen(r.fotoEntrega);
        if (img != null) anexos.add((r, 'Respaldo del extra', img));
      }
      if (manifiestos) {
        final img = await _imagen(r.manifiesto);
        if (img != null) anexos.add((r, 'Manifiesto firmado', img));
      }
    }

    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(32, 30, 32, 36),
      footer: _pie,
      build: (_) => [
        _encabezado(
          agrupacion == AgrupacionPago.cuadrilla
              ? 'LIQUIDACIÓN DE PRODUCCIÓN POR CUADRILLA'
              : 'LIQUIDACIÓN DE PRODUCCIÓN POR TRABAJADOR',
          'Obra: $obra · Período: $periodo',
          emitidoPor: emitidoPor,
        ),
        pw.SizedBox(height: 14),
        pw.Row(children: [
          _kpi('Partidas', '${registros.length}'),
          pw.SizedBox(width: 8),
          _kpi(
              agrupacion == AgrupacionPago.cuadrilla
                  ? 'Cuadrillas'
                  : 'Trabajadores',
              '${grupos.length}'),
          pw.SizedBox(width: 8),
          _kpi(
              'Extras',
              clp(registros
                  .where((r) => r.esExtra)
                  .fold(0, (s, r) => s + r.montoClp))),
          pw.SizedBox(width: 8),
          _kpi('Total a pagar', clp(total), fuerte: true),
        ]),
        pw.SizedBox(height: 16),
        for (final g in grupos) ...[
          _grupo(g, agrupacion),
          pw.SizedBox(height: 14),
        ],
        _caja(
          'Resumen',
          pw.Table(
            columnWidths: const {
              0: pw.FlexColumnWidth(4),
              1: pw.FlexColumnWidth(1),
              2: pw.FlexColumnWidth(1.6)
            },
            children: [
              _filaTabla(
                  [
                    agrupacion == AgrupacionPago.cuadrilla
                        ? 'Cuadrilla'
                        : 'Trabajador',
                    'Partidas',
                    'Total'
                  ],
                  enc: true,
                  derecha: {1, 2}),
              for (final g in grupos)
                _filaTabla([g.titulo, '${g.lineas.length}', clp(g.total)],
                    derecha: {1, 2}),
              _filaTabla(['Total', '${registros.length}', clp(total)],
                  total: true, derecha: {1, 2}),
            ],
          ),
        ),
        pw.SizedBox(height: 40),
        _firmas([
          'Supervisor de obra',
          'Administrador de Calidad',
          'Recibe conforme'
        ]),
        if (anexos.isNotEmpty) ...[
          pw.NewPage(),
          pw.Text('ANEXO · FOTOS DE RESPALDO',
              style: pw.TextStyle(
                  fontSize: 13, fontWeight: pw.FontWeight.bold, color: _navy)),
          pw.SizedBox(height: 10),
          pw.Wrap(spacing: 12, runSpacing: 12, children: [
            for (final (r, t, img) in anexos)
              pw.Container(
                width: 252,
                padding: const pw.EdgeInsets.all(6),
                decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: _linea),
                    borderRadius: pw.BorderRadius.circular(4)),
                child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Image(img,
                          height: 170, width: 240, fit: pw.BoxFit.cover),
                      pw.SizedBox(height: 4),
                      pw.Text('${r.unidad} · ${r.partida}',
                          style: pw.TextStyle(
                              fontSize: 9, fontWeight: pw.FontWeight.bold)),
                      pw.Text('$t · ${r.trabajadorNombre} · ${clp(r.montoClp)}',
                          style: pw.TextStyle(fontSize: 8, color: _gris)),
                    ]),
              ),
          ]),
        ],
      ],
    ));
    return doc.save();
  }

  // ---------------------------------------------------------------------------------------
  // Resumen general de obra
  // ---------------------------------------------------------------------------------------

  static Future<Uint8List> resumenObra({
    required List<RegistroProduccion> registros,
    required List<Cuadrilla> cuadrillas,
    required String obra,
    required String periodo,
    String? emitidoPor,
  }) async {
    final doc = pw.Document(
        title: 'Informe de avance y producción', author: 'DocumentManager');
    final r = ResumenObra.de(registros, cuadrillas);
    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(32, 30, 32, 36),
      footer: _pie,
      build: (_) => [
        _encabezado(
            'INFORME DE AVANCE Y PRODUCCIÓN', 'Obra: $obra · Período: $periodo',
            emitidoPor: emitidoPor),
        pw.SizedBox(height: 14),
        pw.Row(children: [
          _kpi('Unidades', '${r.unidades}'),
          pw.SizedBox(width: 8),
          _kpi('Partidas', '${registros.length}'),
          pw.SizedBox(width: 8),
          _kpi('Trabajadores', '${r.trabajadores}'),
          pw.SizedBox(width: 8),
          _kpi('Avance', '${(r.avance * 100).round()}%'),
          pw.SizedBox(width: 8),
          _kpi('Producción', clp(r.total), fuerte: true),
        ]),
        pw.SizedBox(height: 14),
        _caja(
          'Avance por torre',
          pw.Table(
            columnWidths: const {
              0: pw.FlexColumnWidth(2),
              1: pw.FlexColumnWidth(1),
              2: pw.FlexColumnWidth(1),
              3: pw.FlexColumnWidth(1),
              4: pw.FlexColumnWidth(1.6)
            },
            children: [
              _filaTabla(['Torre', 'Unidades', 'Partidas', 'Avance', 'Monto'],
                  enc: true, derecha: {1, 2, 3, 4}),
              for (final t in r.torres)
                _filaTabla([
                  t.nombre,
                  '${t.unidades}',
                  '${t.partidas}',
                  '${(t.avance * 100).round()}%',
                  clp(t.monto)
                ], derecha: {
                  1,
                  2,
                  3,
                  4
                }),
              _filaTabla(
                  [
                    'Total',
                    '${r.unidades}',
                    '${registros.length}',
                    '${(r.avance * 100).round()}%',
                    clp(r.total)
                  ],
                  total: true,
                  derecha: {1, 2, 3, 4}),
            ],
          ),
        ),
        pw.SizedBox(height: 12),
        _caja(
          'Producción por partida',
          pw.Table(
            columnWidths: const {
              0: pw.FlexColumnWidth(4),
              1: pw.FlexColumnWidth(1),
              2: pw.FlexColumnWidth(1.6)
            },
            children: [
              _filaTabla(['Partida', '%', 'Monto'], enc: true, derecha: {1, 2}),
              for (final p in r.partidas)
                _filaTabla(
                    [p.nombre, '${(p.fraccion * 100).round()}%', clp(p.monto)],
                    derecha: {1, 2}),
            ],
          ),
        ),
        pw.SizedBox(height: 12),
        _caja(
          'Producción por cuadrilla',
          pw.Table(
            columnWidths: const {
              0: pw.FlexColumnWidth(4),
              1: pw.FlexColumnWidth(1),
              2: pw.FlexColumnWidth(1.6)
            },
            children: [
              _filaTabla(['Cuadrilla', 'Partidas', 'Monto'],
                  enc: true, derecha: {1, 2}),
              for (final c in r.cuadrillas)
                _filaTabla([c.nombre, '${c.partidas}', clp(c.monto)],
                    derecha: {1, 2}),
            ],
          ),
        ),
        pw.SizedBox(height: 40),
        _firmas(['Supervisor de obra', 'Administrador de Calidad']),
      ],
    ));
    return doc.save();
  }

  /// Agrupa para pagar: grupo (cuadrilla o trabajador) → torre → piso → líneas.
  static List<GrupoPago> agruparPago(List<RegistroProduccion> registros,
      AgrupacionPago agrupacion, List<Cuadrilla> cuadrillas) {
    final porId = {for (final c in cuadrillas) c.id: c};
    final grupos = <String, GrupoPago>{};
    for (final r in registros) {
      if (agrupacion == AgrupacionPago.cuadrilla) {
        final c = porId[r.cuadrillaId];
        final g = grupos.putIfAbsent(
          c?.id ?? '_sin',
          () => GrupoPago(c?.nombre ?? 'Sin cuadrilla',
              c == null ? '' : c.miembros.map((m) => m.nombre).join(' / ')),
        );
        g.lineas.add(LineaPago(r, r.montoClp,
            r.montosPorTrabajador.map((m) => m.nombre).join(' / '), 100));
      } else {
        for (final m in r.montosPorTrabajador) {
          final g =
              grupos.putIfAbsent(m.trabajadorId, () => GrupoPago(m.nombre, ''));
          g.lineas.add(LineaPago(r, m.monto, m.nombre, m.porcentaje));
        }
      }
    }
    final l = grupos.values.toList()
      ..sort((a, b) => a.titulo.compareTo(b.titulo));
    for (final g in l) {
      g.lineas.sort((a, b) {
        final t = a.r.torre.compareTo(b.r.torre);
        if (t != 0) return t;
        final p = a.r.piso.compareTo(b.r.piso);
        if (p != 0) return p;
        return a.r.unidad.compareTo(b.r.unidad);
      });
    }
    return l;
  }

  static pw.Widget _grupo(GrupoPago g, AgrupacionPago agrupacion) {
    final bloques = <String, List<LineaPago>>{};
    for (final l in g.lineas) {
      final clave = [
        if (l.r.esRecintoComun)
          'Recintos comunes'
        else
          (l.r.torre.isEmpty ? 'Sin torre' : 'Edificio ${l.r.torre}'),
        if (l.r.piso.isNotEmpty)
          'Piso ${l.r.piso.toUpperCase().startsWith('P') ? l.r.piso.substring(1) : l.r.piso}',
      ].join(' · ');
      bloques.putIfAbsent(clave, () => []).add(l);
    }
    final conTrabajador = agrupacion == AgrupacionPago.cuadrilla;
    return pw.Container(
      decoration: pw.BoxDecoration(
          border: pw.Border.all(color: _linea),
          borderRadius: pw.BorderRadius.circular(6)),
      child: pw
          .Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: pw.BoxDecoration(
              color: _navy,
              borderRadius:
                  const pw.BorderRadius.vertical(top: pw.Radius.circular(5))),
          child: pw.Row(children: [
            pw.Expanded(
              child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(g.titulo,
                        style: pw.TextStyle(
                            fontSize: 12,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.white)),
                    if (g.subtitulo.isNotEmpty)
                      pw.Text(g.subtitulo,
                          style: const pw.TextStyle(
                              fontSize: 8.5, color: PdfColors.grey300)),
                  ]),
            ),
            pw.Text(clp(g.total),
                style: pw.TextStyle(
                    fontSize: 13,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white)),
          ]),
        ),
        pw.Padding(
          padding: const pw.EdgeInsets.fromLTRB(10, 6, 10, 8),
          child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                for (final e in bloques.entries) ...[
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(top: 6, bottom: 3),
                    child: pw.Text(e.key,
                        style: pw.TextStyle(
                            fontSize: 9.5,
                            fontWeight: pw.FontWeight.bold,
                            color: _naranja)),
                  ),
                  pw.Table(
                    columnWidths: conTrabajador
                        ? const {
                            0: pw.FlexColumnWidth(1.1),
                            1: pw.FlexColumnWidth(3),
                            2: pw.FlexColumnWidth(.9),
                            3: pw.FlexColumnWidth(2.4),
                            4: pw.FlexColumnWidth(1.4)
                          }
                        : const {
                            0: pw.FlexColumnWidth(1.1),
                            1: pw.FlexColumnWidth(3.4),
                            2: pw.FlexColumnWidth(.9),
                            3: pw.FlexColumnWidth(.8),
                            4: pw.FlexColumnWidth(1.4)
                          },
                    children: [
                      _filaTabla([
                        'Depto.',
                        'Partida',
                        'Tipo',
                        conTrabajador ? 'Trabajadores' : '%',
                        'Monto'
                      ], enc: true, derecha: conTrabajador ? {4} : {3, 4}),
                      for (final l in e.value)
                        _filaTabla(
                          [
                            l.r.unidad,
                            '${l.r.partida}${l.r.aprobacion == AprobacionProduccion.aprobado ? '' : ' (${l.r.porAprobar ? 'por aprobar' : l.r.estadoEntrega.etiqueta.toLowerCase()})'}',
                            l.r.esExtra ? 'Extra' : 'Contrato',
                            conTrabajador ? l.trabajadores : '${l.porcentaje}%',
                            clp(l.monto),
                          ],
                          derecha: conTrabajador ? {4} : {3, 4},
                          resaltar: l.r.esExtra,
                        ),
                      _filaTabla(
                          [
                            '',
                            'Subtotal',
                            '',
                            '',
                            clp(e.value.fold(0, (s, l) => s + l.monto))
                          ],
                          total: true,
                          derecha: {4}),
                    ],
                  ),
                ],
              ]),
        ),
      ]),
    );
  }

  // Piezas comunes ---------------------------------------------------------------------------

  static Future<pw.MemoryImage?> _imagen(AdjuntoProduccion? a) async {
    if (a == null) return null;
    try {
      Uint8List? bytes;
      if ((a.base64 ?? '').isNotEmpty) {
        bytes = base64Decode(a.base64!);
      } else if ((a.path ?? '').isNotEmpty) {
        bytes = await readFileBytesFromPath(a.path!);
      }
      if (bytes == null || bytes.isEmpty) return null;
      return pw.MemoryImage(bytes);
    } catch (_) {
      return null; // Una foto que falta no impide el documento.
    }
  }

  static String _hora(DateTime f) =>
      '${f.hour.toString().padLeft(2, '0')}:${f.minute.toString().padLeft(2, '0')}';

  static pw.Widget _encabezado(String titulo, String subtitulo,
          {String? emitidoPor}) =>
      pw.Column(children: [
        pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Expanded(
            child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(titulo,
                      style: pw.TextStyle(
                          fontSize: 15,
                          fontWeight: pw.FontWeight.bold,
                          color: _navy)),
                  pw.SizedBox(height: 3),
                  pw.Text(subtitulo,
                      style: pw.TextStyle(fontSize: 9.5, color: _gris)),
                ]),
          ),
          pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
            pw.Text('Emitido ${fechaDma(DateTime.now())}',
                style: const pw.TextStyle(fontSize: 9)),
            if (emitidoPor != null)
              pw.Text(emitidoPor,
                  style: pw.TextStyle(fontSize: 9, color: _gris)),
          ]),
        ]),
        pw.SizedBox(height: 8),
        pw.Container(height: 2.5, color: _naranja),
      ]);

  static pw.Widget _pie(pw.Context c) => pw.Row(children: [
        pw.Text('DocumentManager · Calidad',
            style: pw.TextStyle(fontSize: 8, color: _gris)),
        pw.Spacer(),
        pw.Text('Página ${c.pageNumber} de ${c.pagesCount}',
            style: pw.TextStyle(fontSize: 8, color: _gris)),
      ]);

  static pw.Widget _caja(String titulo, pw.Widget hijo) => pw.Container(
        decoration: pw.BoxDecoration(
            border: pw.Border.all(color: _linea),
            borderRadius: pw.BorderRadius.circular(6)),
        child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Container(
                padding:
                    const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: pw.BoxDecoration(
                    color: _navy,
                    borderRadius: const pw.BorderRadius.vertical(
                        top: pw.Radius.circular(5))),
                child: pw.Text(titulo.toUpperCase(),
                    style: pw.TextStyle(
                        fontSize: 8.5,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.white,
                        letterSpacing: .5)),
              ),
              pw.Padding(padding: const pw.EdgeInsets.all(10), child: hijo),
            ]),
      );

  static pw.Widget _dato(String k, String v) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 2.5),
        child:
            pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.SizedBox(
              width: 90,
              child:
                  pw.Text(k, style: pw.TextStyle(fontSize: 9.5, color: _gris))),
          pw.Expanded(
              child: pw.Text(v,
                  style: pw.TextStyle(
                      fontSize: 9.5, fontWeight: pw.FontWeight.bold))),
        ]),
      );

  static pw.Widget _kpi(String k, String v, {bool fuerte = false}) =>
      pw.Expanded(
        child: pw.Container(
          padding: const pw.EdgeInsets.all(8),
          decoration: pw.BoxDecoration(
              color: fuerte ? _navy : _fondo,
              borderRadius: pw.BorderRadius.circular(4)),
          child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(k,
                    style: pw.TextStyle(
                        fontSize: 8,
                        color: fuerte ? PdfColors.grey300 : _gris)),
                pw.SizedBox(height: 2),
                pw.Text(v,
                    style: pw.TextStyle(
                        fontSize: 13,
                        fontWeight: pw.FontWeight.bold,
                        color: fuerte ? PdfColors.white : _navy)),
              ]),
        ),
      );

  static pw.TableRow _filaTabla(List<String> celdas,
          {bool enc = false,
          bool total = false,
          Set<int> derecha = const {},
          bool resaltar = false}) =>
      pw.TableRow(
        decoration: pw.BoxDecoration(
          color: enc
              ? _fondo
              : (total
                  ? PdfColor.fromHex('#EEF0F6')
                  : (resaltar ? PdfColor.fromHex('#FFF6EE') : null)),
          border: pw.Border(bottom: pw.BorderSide(color: _linea, width: .6)),
        ),
        children: [
          for (final (i, c) in celdas.indexed)
            pw.Padding(
              padding:
                  const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3.5),
              child: pw.Text(
                c,
                textAlign: derecha.contains(i)
                    ? pw.TextAlign.right
                    : pw.TextAlign.left,
                style: pw.TextStyle(
                  fontSize: enc ? 8 : 9,
                  fontWeight:
                      enc || total ? pw.FontWeight.bold : pw.FontWeight.normal,
                  color: enc ? _gris : (total ? _navy : PdfColors.black),
                ),
              ),
            ),
        ],
      );

  static pw.Widget _firmas(List<String> quienes) => pw.Row(children: [
        for (final (i, q) in quienes.indexed) ...[
          if (i > 0) pw.SizedBox(width: 24),
          pw.Expanded(
            child: pw.Column(children: [
              pw.Container(height: .8, color: PdfColors.black),
              pw.SizedBox(height: 4),
              pw.Text(q, style: const pw.TextStyle(fontSize: 8.5)),
            ]),
          ),
        ],
      ]);
}

class LineaPago {
  LineaPago(this.r, this.monto, this.trabajadores, this.porcentaje);
  final RegistroProduccion r;
  final int monto;
  final String trabajadores;
  final int porcentaje;
}

class GrupoPago {
  GrupoPago(this.titulo, this.subtitulo);
  final String titulo;
  final String subtitulo;
  final List<LineaPago> lineas = [];
  int get total => lineas.fold(0, (s, l) => s + l.monto);
}

/// Cifras del resumen general de obra (las usan el PDF y la vista previa).
class ResumenObra {
  ResumenObra._(this.total, this.unidades, this.trabajadores, this.avance,
      this.torres, this.partidas, this.cuadrillas);

  final int total, unidades, trabajadores;
  final double avance;
  final List<
      ({
        String nombre,
        int unidades,
        int partidas,
        double avance,
        int monto
      })> torres;
  final List<({String nombre, int monto, double fraccion})> partidas;
  final List<({String nombre, int partidas, int monto})> cuadrillas;

  static ResumenObra de(
      List<RegistroProduccion> l, List<Cuadrilla> cuadrillas) {
    final total = l.fold<int>(0, (s, r) => s + r.montoClp);
    double av(Iterable<RegistroProduccion> x) =>
        x.isEmpty ? 0 : x.where((r) => r.entregado).length / x.length;
    final porTorre = <String, List<RegistroProduccion>>{};
    for (final r in l) {
      porTorre
          .putIfAbsent(
              r.esRecintoComun
                  ? 'Recintos comunes'
                  : (r.torre.isEmpty ? 'Sin torre' : 'Torre ${r.torre}'),
              () => [])
          .add(r);
    }
    final porPartida = <String, int>{};
    for (final r in l) {
      final k = r.esExtra ? 'Trabajos extras' : r.partida;
      porPartida[k] = (porPartida[k] ?? 0) + r.montoClp;
    }
    final nombres = {for (final c in cuadrillas) c.id: c.nombre};
    final porCuadrilla = <String, List<RegistroProduccion>>{};
    for (final r in l) {
      porCuadrilla
          .putIfAbsent(nombres[r.cuadrillaId] ?? 'Sin cuadrilla', () => [])
          .add(r);
    }
    final trab = <String>{
      for (final r in l) ...r.montosPorTrabajador.map((m) => m.trabajadorId)
    };
    return ResumenObra._(
      total,
      {for (final r in l) '${r.torre}|${r.unidad}'}.length,
      trab.length,
      av(l),
      [
        for (final e
            in porTorre.entries.toList()
              ..sort((a, b) => a.key.compareTo(b.key)))
          (
            nombre: e.key,
            unidades: {for (final r in e.value) r.unidad}.length,
            partidas: e.value.length,
            avance: av(e.value),
            monto: e.value.fold(0, (s, r) => s + r.montoClp),
          ),
      ],
      [
        for (final e
            in porPartida.entries.toList()
              ..sort((a, b) => b.value.compareTo(a.value)))
          (
            nombre: e.key,
            monto: e.value,
            fraccion: total == 0 ? 0.0 : e.value / total
          ),
      ],
      [
        for (final e
            in porCuadrilla.entries.toList()
              ..sort((a, b) => a.key.compareTo(b.key)))
          (
            nombre: e.key,
            partidas: e.value.length,
            monto: e.value.fold(0, (s, r) => s + r.montoClp)
          ),
      ],
    );
  }
}
