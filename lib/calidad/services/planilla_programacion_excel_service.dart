import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:intl/intl.dart';

import '../models/planilla_programacion_model.dart';

class PlanillaProgramacionExcelExport {
  const PlanillaProgramacionExcelExport({
    required this.filename,
    required this.bytes,
  });

  final String filename;
  final Uint8List bytes;
}

class PlanillaProgramacionCasaExportData {
  const PlanillaProgramacionCasaExportData({
    required this.casaId,
    required this.casaNombre,
    required this.cumplimientoPromedio,
    required this.filas,
  });

  final String casaId;
  final String casaNombre;
  final double cumplimientoPromedio;
  final List<PlanillaProgramacionFilaExportData> filas;
}

class PlanillaProgramacionFilaExportData {
  const PlanillaProgramacionFilaExportData({
    required this.actividad,
    required this.responsable,
    required this.casaNombre,
    required this.fechaInicio,
    required this.fechaTermino,
    required this.meta,
    required this.estado,
    required this.porcentajeCumplimiento,
    required this.datoExtra,
    required this.celdas,
  });

  final String actividad;
  final String responsable;
  final String casaNombre;
  final DateTime fechaInicio;
  final DateTime fechaTermino;
  final String meta;
  final String estado;
  final double porcentajeCumplimiento;
  final String datoExtra;
  final List<CeldaPlanillaProgramacionModel> celdas;
}

class PlanillaProgramacionAlertaExportData {
  const PlanillaProgramacionAlertaExportData({
    required this.casaNombre,
    required this.actividad,
    required this.responsable,
    required this.estado,
    required this.fechaTermino,
  });

  final String casaNombre;
  final String actividad;
  final String responsable;
  final String estado;
  final DateTime fechaTermino;
}

class PlanillaProgramacionExcelService {
  static PlanillaProgramacionExcelExport build({
    required String proyectoNombre,
    required DateTime mesVisible,
    required List<DateTime> diasDelMes,
    required List<PlanillaProgramacionCasaExportData> casas,
    required List<PlanillaProgramacionAlertaExportData> alertas,
  }) {
    final excel = Excel.createExcel();
    final defaultSheet = excel.getDefaultSheet() ?? 'Sheet1';
    excel.rename(defaultSheet, 'Resumen');

    _appendResumen(
      excel['Resumen'],
      proyectoNombre: proyectoNombre,
      mesVisible: mesVisible,
      casas: casas,
    );
    _appendAlertas(
      excel['Alertas'],
      proyectoNombre: proyectoNombre,
      mesVisible: mesVisible,
      alertas: alertas,
    );

    for (final casa in casas) {
      final nombreHoja = _sanitizarNombreHoja(casa.casaNombre);
      _appendCasa(
        excel[nombreHoja],
        diasDelMes: diasDelMes,
        casa: casa,
      );
    }

    final bytes = excel.encode();
    if (bytes == null) {
      throw StateError('No se pudo generar el archivo Excel.');
    }

    final mesToken = DateFormat('yyyy_MM', 'es_CL').format(mesVisible);
    return PlanillaProgramacionExcelExport(
      filename: 'programacion_${_slug(proyectoNombre)}_$mesToken.xlsx',
      bytes: Uint8List.fromList(bytes),
    );
  }

  static void _appendResumen(
    Sheet sheet, {
    required String proyectoNombre,
    required DateTime mesVisible,
    required List<PlanillaProgramacionCasaExportData> casas,
  }) {
    sheet.appendRow([
      TextCellValue('Planilla de programación'),
      TextCellValue(DateFormat('MMMM yyyy', 'es_CL').format(mesVisible)),
    ]);
    sheet.appendRow([
      TextCellValue('Proyecto'),
      TextCellValue(proyectoNombre),
    ]);
    sheet.appendRow([
      TextCellValue('Casas visibles'),
      IntCellValue(casas.length),
    ]);
    sheet.appendRow([]);
    sheet.appendRow([
      TextCellValue('Casa'),
      TextCellValue('Filas'),
      TextCellValue('Cumplimiento'),
    ]);

    for (final casa in casas) {
      sheet.appendRow([
        TextCellValue(casa.casaNombre),
        IntCellValue(casa.filas.length),
        DoubleCellValue(casa.cumplimientoPromedio),
      ]);
    }
  }

  static void _appendAlertas(
    Sheet sheet, {
    required String proyectoNombre,
    required DateTime mesVisible,
    required List<PlanillaProgramacionAlertaExportData> alertas,
  }) {
    sheet.appendRow([
      TextCellValue('Alertas de plazo'),
      TextCellValue(DateFormat('MMMM yyyy', 'es_CL').format(mesVisible)),
    ]);
    sheet.appendRow([
      TextCellValue('Proyecto'),
      TextCellValue(proyectoNombre),
    ]);
    sheet.appendRow([]);
    sheet.appendRow([
      TextCellValue('Casa'),
      TextCellValue('Actividad'),
      TextCellValue('Responsable'),
      TextCellValue('Estado'),
      TextCellValue('Fecha término'),
    ]);

    for (final alerta in alertas) {
      sheet.appendRow([
        TextCellValue(alerta.casaNombre),
        TextCellValue(alerta.actividad),
        TextCellValue(alerta.responsable),
        TextCellValue(alerta.estado),
        TextCellValue(DateFormat('dd-MM-yyyy').format(alerta.fechaTermino)),
      ]);
    }
  }

  static void _appendCasa(
    Sheet sheet, {
    required List<DateTime> diasDelMes,
    required PlanillaProgramacionCasaExportData casa,
  }) {
    var row = 0;
    _writeCell(
      sheet,
      row: row,
      column: 0,
      value: TextCellValue('Casa'),
      style: _headerMetaStyle(),
    );
    _writeCell(
      sheet,
      row: row,
      column: 1,
      value: TextCellValue(casa.casaNombre),
    );
    row++;
    _writeCell(
      sheet,
      row: row,
      column: 0,
      value: TextCellValue('Cumplimiento'),
      style: _headerMetaStyle(),
    );
    _writeCell(
      sheet,
      row: row,
      column: 1,
      value: DoubleCellValue(casa.cumplimientoPromedio),
    );
    row += 2;

    final header = <CellValue>[
      TextCellValue('Actividad'),
      TextCellValue('Responsable'),
      TextCellValue('Casa'),
      TextCellValue('Inicio'),
      TextCellValue('Término'),
      TextCellValue('Dato extra'),
      TextCellValue('Meta'),
      TextCellValue('Estado'),
      TextCellValue('% cumplimiento'),
      ...diasDelMes.map(
        (dia) => TextCellValue('${_weekdayAbrev(dia)} ${dia.day}'),
      ),
    ];

    for (var column = 0; column < header.length; column++) {
      final esDia = column >= 9;
      final fecha = esDia ? diasDelMes[column - 9] : null;
      _writeCell(
        sheet,
        row: row,
        column: column,
        value: header[column],
        style: esDia && fecha != null
            ? _dayHeaderStyle(fecha)
            : _tableHeaderStyle(),
      );
    }
    row++;

    for (final fila in casa.filas) {
      final baseValues = <CellValue>[
        TextCellValue(fila.actividad),
        TextCellValue(fila.responsable),
        TextCellValue(fila.casaNombre),
        TextCellValue(DateFormat('dd-MM-yyyy').format(fila.fechaInicio)),
        TextCellValue(DateFormat('dd-MM-yyyy').format(fila.fechaTermino)),
        TextCellValue(fila.datoExtra),
        TextCellValue(fila.meta),
        TextCellValue(fila.estado),
        DoubleCellValue(fila.porcentajeCumplimiento),
      ];

      for (var column = 0; column < baseValues.length; column++) {
        _writeCell(
          sheet,
          row: row,
          column: column,
          value: baseValues[column],
          style: _bodyCellStyle(),
        );
      }

      for (var i = 0; i < diasDelMes.length; i++) {
        final dia = diasDelMes[i];
        final celda =
            fila.celdas.cast<CeldaPlanillaProgramacionModel?>().firstWhere(
                  (item) =>
                      item != null &&
                      item.fecha.year == dia.year &&
                      item.fecha.month == dia.month &&
                      item.fecha.day == dia.day,
                  orElse: () => null,
                );
        _writeCell(
          sheet,
          row: row,
          column: 9 + i,
          value: TextCellValue(celda?.valor ?? ''),
          style: _dayCellStyle(
            estado: celda?.estado,
            fecha: dia,
          ),
        );
      }

      row++;
    }
  }

  static void _writeCell(
    Sheet sheet, {
    required int row,
    required int column,
    required CellValue value,
    CellStyle? style,
  }) {
    sheet.updateCell(
      CellIndex.indexByColumnRow(columnIndex: column, rowIndex: row),
      value,
      cellStyle: style,
    );
  }

  static CellStyle _headerMetaStyle() {
    return CellStyle(
      bold: true,
      backgroundColorHex: ExcelColor.blueGrey50,
      fontColorHex: ExcelColor.black87,
    );
  }

  static CellStyle _tableHeaderStyle() {
    return CellStyle(
      bold: true,
      backgroundColorHex: ExcelColor.grey200,
      fontColorHex: ExcelColor.black87,
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
      textWrapping: TextWrapping.WrapText,
    );
  }

  static CellStyle _dayHeaderStyle(DateTime fecha) {
    return CellStyle(
      bold: true,
      backgroundColorHex:
          _esFinDeSemana(fecha) ? ExcelColor.red100 : ExcelColor.lightGreen100,
      fontColorHex: ExcelColor.black87,
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
    );
  }

  static CellStyle _bodyCellStyle() {
    return CellStyle(
      backgroundColorHex: ExcelColor.white,
      fontColorHex: ExcelColor.black87,
      verticalAlign: VerticalAlign.Center,
      textWrapping: TextWrapping.WrapText,
    );
  }

  static CellStyle _dayCellStyle({
    required EstadoCeldaProgramacion? estado,
    required DateTime fecha,
  }) {
    final color = switch (estado) {
      EstadoCeldaProgramacion.completada => ExcelColor.green100,
      EstadoCeldaProgramacion.enProceso => ExcelColor.lightBlue100,
      EstadoCeldaProgramacion.observada => ExcelColor.red100,
      EstadoCeldaProgramacion.programada =>
        _esFinDeSemana(fecha) ? ExcelColor.red50 : ExcelColor.grey50,
      null => _esFinDeSemana(fecha) ? ExcelColor.red50 : ExcelColor.white,
    };

    return CellStyle(
      backgroundColorHex: color,
      fontColorHex: ExcelColor.black87,
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
      textWrapping: TextWrapping.WrapText,
    );
  }

  static bool _esFinDeSemana(DateTime fecha) {
    return fecha.weekday == DateTime.saturday ||
        fecha.weekday == DateTime.sunday;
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

  static String _sanitizarNombreHoja(String value) {
    final limpio = value.replaceAll(RegExp(r'[\[\]\*\?/\\:]'), ' ').trim();
    if (limpio.isEmpty) {
      return 'Casa';
    }
    return limpio.length > 31 ? limpio.substring(0, 31) : limpio;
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
