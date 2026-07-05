import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:intl/intl.dart';

import '../../data/planilla_sueldos_data.dart';

class PlanillaExcelExport {
  const PlanillaExcelExport({
    required this.filename,
    required this.bytes,
  });

  final String filename;
  final Uint8List bytes;
}

class PlanillaExcelService {
  static PlanillaExcelExport build({
    required DateTime mes,
    required List<RegistroPlanillaTrabajador> planilla,
    required List<TarjaAsistenciaDiaria> tarjas,
    String? obra,
  }) {
    final excel = Excel.createExcel();
    final defaultSheet = excel.getDefaultSheet() ?? 'Sheet1';
    excel.rename(defaultSheet, 'Resumen mensual');
    final resumen = excel['Resumen mensual'];
    final asistencia = excel['Asistencia diaria'];
    final respaldos = excel['Tarjas y respaldos'];

    _appendResumen(resumen, mes, planilla, obra);
    _appendAsistencia(asistencia, mes, planilla);
    _appendTarjas(respaldos, tarjas, obra);

    final bytes = excel.encode();
    if (bytes == null) {
      throw StateError('No se pudo generar el archivo Excel.');
    }

    final slugObra = _slug(obra ?? 'todas_las_obras');
    final mesToken = DateFormat('yyyy_MM', 'es_CL').format(mes);

    return PlanillaExcelExport(
      filename: 'planilla_${slugObra}_$mesToken.xlsx',
      bytes: Uint8List.fromList(bytes),
    );
  }

  static void _appendResumen(
    Sheet sheet,
    DateTime mes,
    List<RegistroPlanillaTrabajador> planilla,
    String? obra,
  ) {
    final mesEtiqueta = DateFormat('MMMM yyyy', 'es_CL').format(mes);

    sheet.appendRow([
      TextCellValue('Planilla de sueldos y jornales'),
      TextCellValue(mesEtiqueta),
    ]);
    sheet.appendRow([
      TextCellValue('Obra'),
      TextCellValue(obra ?? 'Todas las obras'),
    ]);
    sheet.appendRow([
      TextCellValue('Trabajadores exportados'),
      IntCellValue(planilla.length),
    ]);
    sheet.appendRow([]);
    sheet.appendRow([
      TextCellValue('Obra'),
      TextCellValue('RUT'),
      TextCellValue('Trabajador'),
      TextCellValue('Cargo'),
      TextCellValue('Valor hora'),
      TextCellValue('Valor dia'),
      TextCellValue('Dias trabajados'),
      TextCellValue('Horas extras'),
      TextCellValue('Dias extraordinarios'),
      TextCellValue('Anticipo'),
      TextCellValue('Bruto'),
      TextCellValue('Descuento'),
      TextCellValue('Liquido'),
      TextCellValue('Saldo anticipo'),
    ]);

    for (final item in planilla) {
      sheet.appendRow([
        TextCellValue(item.obra),
        TextCellValue(item.rut),
        TextCellValue(item.nombreCompleto),
        TextCellValue(item.cargo),
        DoubleCellValue(item.valorHora),
        DoubleCellValue(item.valorDia),
        DoubleCellValue(item.totalDias),
        DoubleCellValue(item.totalHorasExtras),
        IntCellValue(item.totalDiasExtraordinarios),
        DoubleCellValue(item.anticipo),
        DoubleCellValue(item.totalBruto),
        DoubleCellValue(item.descuentoAplicado),
        DoubleCellValue(item.totalPagar),
        DoubleCellValue(item.saldoAnticipoPendiente),
      ]);
    }
  }

  static void _appendAsistencia(
    Sheet sheet,
    DateTime mes,
    List<RegistroPlanillaTrabajador> planilla,
  ) {
    sheet.appendRow([
      TextCellValue('Obra'),
      TextCellValue('RUT'),
      TextCellValue('Trabajador'),
      TextCellValue('Dia'),
      TextCellValue('Fecha'),
      TextCellValue('Estado'),
      TextCellValue('Horario'),
      TextCellValue('Horas extras'),
      TextCellValue('Extraordinario'),
      TextCellValue('Pago base dia'),
      TextCellValue('Pago horas extra'),
    ]);

    final diasMes = DateTime(mes.year, mes.month + 1, 0).day;
    for (final item in planilla) {
      for (var dia = 1; dia <= diasMes; dia++) {
        final fecha = DateTime(mes.year, mes.month, dia);
        final estado = item.estadoDia(dia);
        final detalle = item.detalleDia(dia);
        final tieneRegistro = estado != EstadoAsistenciaPlanilla.pendiente ||
            detalle.horario.trim().isNotEmpty ||
            detalle.horasExtras > 0;

        if (!tieneRegistro) {
          continue;
        }

        sheet.appendRow([
          TextCellValue(item.obra),
          TextCellValue(item.rut),
          TextCellValue(item.nombreCompleto),
          IntCellValue(dia),
          TextCellValue(DateFormat('dd-MM-yyyy').format(fecha)),
          TextCellValue(estado.etiqueta),
          TextCellValue(
            detalle.horario.trim().isEmpty ? '-' : detalle.horario.trim(),
          ),
          DoubleCellValue(detalle.horasExtras),
          TextCellValue(item.esDiaExtraordinario(dia) ? 'Si' : 'No'),
          DoubleCellValue(item.pagoBaseDia(dia)),
          DoubleCellValue(item.pagoHorasExtrasDia(dia)),
        ]);
      }
    }
  }

  static void _appendTarjas(
    Sheet sheet,
    List<TarjaAsistenciaDiaria> tarjas,
    String? obra,
  ) {
    sheet.appendRow([
      TextCellValue('Tarjas y respaldos'),
      TextCellValue(obra ?? 'Todas las obras'),
    ]);
    sheet.appendRow([]);
    sheet.appendRow([
      TextCellValue('Obra'),
      TextCellValue('Fecha asistencia'),
      TextCellValue('Fecha carga'),
      TextCellValue('Observacion'),
      TextCellValue('Archivo'),
    ]);

    for (final tarja in tarjas) {
      sheet.appendRow([
        TextCellValue(tarja.obra),
        TextCellValue(DateFormat('dd-MM-yyyy').format(tarja.fechaAsistencia)),
        TextCellValue(
          DateFormat('dd-MM-yyyy HH:mm').format(tarja.fechaRegistro),
        ),
        TextCellValue(
          tarja.observacion?.trim().isNotEmpty == true
              ? tarja.observacion!.trim()
              : '-',
        ),
        TextCellValue(tarja.fotoNombre?.trim().isNotEmpty == true
            ? tarja.fotoNombre!.trim()
            : 'Sin foto'),
      ]);
    }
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
