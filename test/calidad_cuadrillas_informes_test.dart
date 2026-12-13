import 'dart:io';
import 'package:document_manager/calidad/models/cuadrilla_model.dart';
import 'package:document_manager/calidad/models/produccion_model.dart';
import 'package:document_manager/calidad/pages/cuadrillas_page.dart';
import 'package:document_manager/calidad/pages/entrega_partida_page.dart';
import 'package:document_manager/calidad/pages/entregas_page.dart';
import 'package:document_manager/calidad/pages/informes_calidad_page.dart';
import 'package:document_manager/calidad/repositories/cuadrillas_repository.dart';
import 'package:document_manager/calidad/repositories/produccion_repository.dart';
import 'package:document_manager/calidad/services/pdf_produccion_service.dart';
import 'package:document_manager/calidad/services/produccion_excel_service.dart';
import 'package:document_manager/calidad/sync/calidad_json.dart';
import 'package:document_manager/core/marca/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pintar(WidgetTester tester, Widget pagina, Size tamano) async {
  tester.view.physicalSize = tamano * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester
      .pumpWidget(MaterialApp(theme: temaDocumentManager(), home: pagina));
  await tester.pump();
}

void main() {
  final prod = ProduccionRepository.instance;
  final cuadrillas = CuadrillasRepository.instance;

  setUp(() {
    prod.reiniciarConEjemplos();
    cuadrillas.reiniciarConEjemplos();
  });

  RegistroProduccion partida(String id, int monto,
          {bool extra = false,
          String torre = 'C',
          String piso = '2',
          String unidad = 'C-203'}) =>
      RegistroProduccion(
        id: id,
        proyectoId: 'proyecto-general',
        proyectoNombre: 'Obra de ejemplo',
        torre: torre,
        piso: piso,
        unidad: unidad,
        partida: 'Terminación completa',
        trabajadorId: 'ejemplo-1',
        trabajadorNombre: 'Juan Pérez',
        montoClp: monto,
        esExtra: extra,
        fechaRegistro: DateTime.now(),
        cuadrillaId: 'CU-norte-ejem',
      );

  group('Reparto del monto', () {
    test(
        'sin reparto todo es del responsable; con reparto suma exacta y valida 100%',
        () {
      prod.agregar(partida('PR-R1', 100001));
      expect(prod.porId('PR-R1')!.montosPorTrabajador.single.monto, 100001);

      expect(
        () => prod.repartir('PR-R1', const [
          RepartoMonto(
              trabajadorId: 'ejemplo-1',
              trabajadorNombre: 'Juan Pérez',
              porcentaje: 50),
          RepartoMonto(
              trabajadorId: 'ejemplo-2',
              trabajadorNombre: 'Pedro Soto',
              porcentaje: 40),
        ]),
        throwsA(isA<ReglaProduccion>()),
      );
      prod.repartir('PR-R1', const [
        RepartoMonto(
            trabajadorId: 'ejemplo-1',
            trabajadorNombre: 'Juan Pérez',
            porcentaje: 50),
        RepartoMonto(
            trabajadorId: 'ejemplo-2',
            trabajadorNombre: 'Pedro Soto',
            porcentaje: 50),
      ]);
      final m = prod.porId('PR-R1')!.montosPorTrabajador;
      expect(m.map((x) => x.monto).fold(0, (a, b) => a + b), 100001,
          reason: 'el último absorbe el redondeo');
      final totales =
          ProduccionRepository.totalPorTrabajador([prod.porId('PR-R1')!]);
      expect(totales['ejemplo-1']!.monto, 50001);
      expect(totales['ejemplo-2']!.monto, 50000);
    });

    test('reparto y cuadrilla viajan al servidor y vuelven iguales', () {
      prod.agregar(partida('PR-R2', 60000));
      prod.repartir('PR-R2', const [
        RepartoMonto(
            trabajadorId: 'ejemplo-1',
            trabajadorNombre: 'Juan Pérez',
            porcentaje: 70),
        RepartoMonto(
            trabajadorId: 'ejemplo-2',
            trabajadorNombre: 'Pedro Soto',
            porcentaje: 30),
      ]);
      final v = produccionDesdeJson(
          Map<String, dynamic>.from(produccionAJson(prod.porId('PR-R2')!)));
      expect(v.cuadrillaId, 'CU-norte-ejem');
      expect(v.reparto.map((r) => r.porcentaje), [70, 30]);

      final c = cuadrillas.porId('CU-norte-ejem')!;
      final c2 =
          cuadrillaDesdeJson(Map<String, dynamic>.from(cuadrillaAJson(c)));
      expect(c2.miembros.map((m) => m.nombre), ['Juan Pérez', 'Pedro Soto']);
    });

    test(
        'una cuadrilla necesita nombre y trabajadores, y no se repite el nombre',
        () {
      expect(
          () => cuadrillas.crear(proyectoId: 'p', nombre: '', miembros: const [
                MiembroCuadrilla(trabajadorId: '1', nombre: 'A')
              ]),
          throwsA(isA<ReglaProduccion>()));
      expect(
          () => cuadrillas
              .crear(proyectoId: 'p', nombre: 'Nueva', miembros: const []),
          throwsA(isA<ReglaProduccion>()));
      expect(
          () => cuadrillas.crear(
                  proyectoId: 'p',
                  nombre: 'equipo norte',
                  miembros: const [
                    MiembroCuadrilla(trabajadorId: '1', nombre: 'A')
                  ]),
          throwsA(isA<ReglaProduccion>()));
      final n = cuadrillas.crear(
          proyectoId: 'p',
          nombre: 'Equipo 03',
          miembros: const [MiembroCuadrilla(trabajadorId: '1', nombre: 'A')]);
      cuadrillas.desactivar(n.id);
      expect(cuadrillas.todas.any((c) => c.id == n.id), isFalse);
    });
  });

  group('Pago y reportes', () {
    test(
        'la liquidación agrupa por cuadrilla o trabajador, por edificio y piso, y los totales cuadran',
        () async {
      prod.agregar(partida('PR-L1', 120000, unidad: 'C-203'));
      prod.repartir('PR-L1', const [
        RepartoMonto(
            trabajadorId: 'ejemplo-1',
            trabajadorNombre: 'Juan Pérez',
            porcentaje: 50),
        RepartoMonto(
            trabajadorId: 'ejemplo-2',
            trabajadorNombre: 'Pedro Soto',
            porcentaje: 50),
      ]);
      final l = prod.todos;
      final total = l.fold<int>(0, (s, r) => s + r.montoClp);

      final porCuadrilla = PdfProduccionService.agruparPago(
          l, AgrupacionPago.cuadrilla, cuadrillas.todas);
      expect(porCuadrilla.fold<int>(0, (s, g) => s + g.total), total);
      final porTrabajador = PdfProduccionService.agruparPago(
          l, AgrupacionPago.trabajador, cuadrillas.todas);
      expect(porTrabajador.fold<int>(0, (s, g) => s + g.total), total);
      expect(porTrabajador.firstWhere((g) => g.titulo == 'Pedro Soto').total,
          120000 + 60000);

      for (final a in AgrupacionPago.values) {
        final pdf = await PdfProduccionService.liquidacion(
            registros: l,
            agrupacion: a,
            cuadrillas: cuadrillas.todas,
            obra: 'Obra',
            periodo: 'Diciembre');
        expect(String.fromCharCodes(pdf.take(4)), '%PDF');
        const salida = String.fromEnvironment('MUESTRA_PDF');
        if (salida.isNotEmpty) {
          File('$salida/liquidacion-${a.name}.pdf').writeAsBytesSync(pdf);
        }
      }
      final resumen = await PdfProduccionService.resumenObra(
          registros: l,
          cuadrillas: cuadrillas.todas,
          obra: 'Obra',
          periodo: 'Diciembre');
      expect(String.fromCharCodes(resumen.take(4)), '%PDF');
      final comprobante = await PdfProduccionService.comprobanteEntrega(
          prod.porId('PR-L1')!,
          cuadrilla: 'Equipo Norte');
      expect(String.fromCharCodes(comprobante.take(4)), '%PDF');
      final xlsx = ProduccionExcelService.construir(l, titulo: 'Obra');
      expect(xlsx.take(2), [0x50, 0x4B], reason: 'un .xlsx es un zip');
    });
  });

  group('Pantallas', () {
    for (final (nombre, tamano) in const [
      ('escritorio', Size(1600, 1300)),
      ('teléfono', Size(390, 2600))
    ]) {
      testWidgets('se dibujan sin errores en $nombre', (tester) async {
        await _pintar(tester, const CuadrillasPage(), tamano);
        expect(find.text('Control de cuadrillas'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await _pintar(tester,
            EntregaPartidaPage(registroId: prod.todos.first.id), tamano);
        expect(find.text('Progreso y aprobación'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await _pintar(tester, const EntregasPage(), tamano);
        expect(find.text('Entregas y manifiestos'), findsWidgets);
        expect(tester.takeException(), isNull);

        await _pintar(tester, const InformesCalidadPage(), tamano);
        expect(find.text('LIQUIDACIÓN DE PRODUCCIÓN POR CUADRILLA'),
            findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('tipo-pagoTrabajador')));
        await tester.pump();
        expect(find.text('LIQUIDACIÓN DE PRODUCCIÓN POR TRABAJADOR'),
            findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
