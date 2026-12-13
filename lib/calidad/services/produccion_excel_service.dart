import 'dart:typed_data';

import 'package:excel/excel.dart';

import '../../core/platform/binary_file_exporter.dart';
import '../data/periodo_produccion.dart';
import '../models/produccion_model.dart';
import '../repositories/cuadrillas_repository.dart';
import '../repositories/produccion_repository.dart';

/// Excel de producción: detalle por trabajador (con reparto), total por trabajador y por cuadrilla.
class ProduccionExcelService {
  static Uint8List construir(List<RegistroProduccion> registros,
      {required String titulo}) {
    final cuadrillas = CuadrillasRepository.instance;
    final excel = Excel.createExcel();
    excel.rename(excel.getDefaultSheet() ?? 'Sheet1', 'Detalle');
    final detalle = excel['Detalle'];
    detalle.appendRow([
      TextCellValue('Producción · $titulo'),
      TextCellValue('Emitido ${fechaDma(DateTime.now())}')
    ]);
    detalle.appendRow([]);
    detalle.appendRow([
      for (final t in [
        'Fecha',
        'Obra',
        'Torre',
        'Piso',
        'Unidad',
        'Partida',
        'Tipo',
        'Trabajador',
        '%',
        'Monto trabajador (CLP)',
        'Monto partida (CLP)',
        'Cuadrilla',
        'Entrega',
        'Aprobación'
      ])
        TextCellValue(t),
    ]);
    for (final r in registros) {
      for (final m in r.montosPorTrabajador) {
        detalle.appendRow([
          TextCellValue(fechaDma(r.fechaRegistro)),
          TextCellValue(r.proyectoNombre),
          TextCellValue(r.torre),
          TextCellValue(r.piso),
          TextCellValue(r.unidad),
          TextCellValue(r.partida),
          TextCellValue(r.esExtra ? 'Extra' : 'Contrato'),
          TextCellValue(m.nombre),
          IntCellValue(m.porcentaje),
          IntCellValue(m.monto),
          IntCellValue(r.montoClp),
          TextCellValue(cuadrillas.porId(r.cuadrillaId)?.nombre ?? ''),
          TextCellValue(r.estadoEntrega.etiqueta),
          TextCellValue(r.aprobacion.etiqueta),
        ]);
      }
    }

    final porTrabajador = excel['Por trabajador'];
    porTrabajador
        .appendRow([TextCellValue('Trabajador'), TextCellValue('Total (CLP)')]);
    final totales = ProduccionRepository.totalPorTrabajador(registros)
        .values
        .toList()
      ..sort((a, b) => b.monto.compareTo(a.monto));
    for (final t in totales) {
      porTrabajador.appendRow([TextCellValue(t.nombre), IntCellValue(t.monto)]);
    }
    porTrabajador.appendRow([
      TextCellValue('Total'),
      IntCellValue(registros.fold(0, (s, r) => s + r.montoClp))
    ]);

    final porCuadrilla = excel['Por cuadrilla'];
    porCuadrilla.appendRow([
      TextCellValue('Cuadrilla'),
      TextCellValue('Partidas'),
      TextCellValue('Total (CLP)')
    ]);
    final grupos = <String, List<RegistroProduccion>>{};
    for (final r in registros) {
      grupos
          .putIfAbsent(
              cuadrillas.porId(r.cuadrillaId)?.nombre ?? 'Sin cuadrilla',
              () => [])
          .add(r);
    }
    for (final e in grupos.entries) {
      porCuadrilla.appendRow([
        TextCellValue(e.key),
        IntCellValue(e.value.length),
        IntCellValue(e.value.fold(0, (s, r) => s + r.montoClp))
      ]);
    }

    final bytes = excel.encode();
    if (bytes == null) throw StateError('No se pudo generar el archivo Excel.');
    return Uint8List.fromList(bytes);
  }

  static Future<void> exportar(List<RegistroProduccion> registros,
      {required String titulo}) async {
    final bytes = construir(registros, titulo: titulo);
    final f = DateTime.now();
    await exportBinaryFile(
      bytes: bytes,
      filename:
          'produccion_${f.year}${f.month.toString().padLeft(2, '0')}${f.day.toString().padLeft(2, '0')}.xlsx',
      mimeType:
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    );
  }
}
