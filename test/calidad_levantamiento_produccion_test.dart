import 'package:document_manager/calidad/data/calidad_session.dart';
import 'package:document_manager/calidad/models/observacion_model.dart';
import 'package:document_manager/calidad/models/produccion_model.dart';
import 'package:document_manager/calidad/models/calidad_usuario_model.dart';
import 'package:document_manager/calidad/pages/hoja_levantamiento_page.dart';
import 'package:document_manager/calidad/pages/cuadrillas_page.dart';
import 'package:document_manager/calidad/pages/panel_produccion_page.dart';
import 'package:document_manager/calidad/repositories/observaciones_repository.dart';
import 'package:document_manager/calidad/repositories/equipos_produccion_repository.dart';
import 'package:document_manager/calidad/repositories/produccion_repository.dart';
import 'package:document_manager/calidad/sync/calidad_json.dart';
import 'package:document_manager/core/marca/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

ObservacionCalidad _obs(String id) => ObservacionCalidad(
      id: id,
      casaId: 'casa-1',
      casaNombre: 'Depto C-201',
      partidaId: 'p-1',
      partidaNombre: 'Yeso',
      elementoPlanoId: 'e-1',
      elementoCodigo: 'M1',
      sector: 'Estar',
      cara: 'Norte',
      nivelEtiqueta: 'Piso 2',
      descripcion: 'Agujero en muro',
      fechaCreacion: DateTime(2026, 1, 12, 9, 10),
      fotoPath: '/no/existe/original.jpg',
      senalizacionX: 0.3,
      senalizacionY: 0.4,
      creadaPor: 'C. Torres',
    );

Future<void> _pintar(WidgetTester tester, Widget pagina,
    {Size tamano = const Size(390, 844)}) async {
  tester.view.physicalSize = tamano * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester
      .pumpWidget(MaterialApp(theme: temaDocumentManager(), home: pagina));
  await tester.pump();
}

void main() {
  final obs = ObservacionesRepository.instance..guardarFotos = false;
  final prod = ProduccionRepository.instance;

  group('01 · Hoja de levantamiento', () {
    test(
        'asignar, levantar con foto, rechazar y aprobar conserva fotos e historial',
        () {
      obs.agregarObservacion(_obs('OB-T1'));
      obs.asignarResponsable('OB-T1',
          trabajadorId: '1-9', nombre: 'Juan Pérez', autor: 'Admin');
      var o = obs.porId('OB-T1')!;
      expect(o.estado, EstadoObservacion.enProceso);
      expect(o.responsableNombre, 'Juan Pérez');

      obs.registrarLevantamiento('OB-T1',
          path: '/fotos/corregido.jpg', archivoId: 'arch-2', autor: 'Juan');
      o = obs.porId('OB-T1')!;
      expect(o.estado, EstadoObservacion.levantada);
      expect(o.porAprobar, isTrue);
      expect(o.fotoPath, '/no/existe/original.jpg',
          reason: 'la foto original no se toca');
      expect(o.evidenciaLevantamientoPath, '/fotos/corregido.jpg');

      obs.rechazarLevantamiento('OB-T1',
          motivo: 'Falta terminación', autor: 'Admin');
      o = obs.porId('OB-T1')!;
      expect(o.estado, EstadoObservacion.enProceso);
      expect(o.evidenciaLevantamientoPath, '/fotos/corregido.jpg',
          reason: 'la foto rechazada queda');

      obs.registrarLevantamiento('OB-T1',
          path: '/fotos/corregido2.jpg', autor: 'Juan');
      obs.aprobarLevantamiento('OB-T1', autor: 'Admin');
      o = obs.porId('OB-T1')!;
      expect(o.aprobada, isTrue);
      expect(o.historial.map((e) => e.texto), [
        'Asignada a Juan Pérez',
        'Marcada levantada con foto',
        'Levantamiento rechazado: Falta terminación',
        'Marcada levantada con foto',
        'Levantamiento aprobado',
      ]);
    });

    test(
        'las dos fotos, el responsable y la aprobación viajan al servidor y vuelven',
        () {
      obs.agregarObservacion(_obs('OB-T2'));
      obs.registrarLevantamiento('OB-T2', path: '/f/l.jpg', archivoId: 'a-l');
      obs.vincularArchivo('OB-T2', fotoArchivoId: 'a-o');
      obs.aprobarLevantamiento('OB-T2', autor: 'Admin');
      final ida = observacionAJson(obs.porId('OB-T2')!);
      final vuelta = observacionDesdeJson(Map<String, dynamic>.from(ida));
      expect(vuelta.fotoArchivoId, 'a-o');
      expect(vuelta.evidenciaArchivoId, 'a-l');
      expect(vuelta.aprobada, isTrue);
      expect(vuelta.historial.length, 2);
    });

    testWidgets('la hoja se ve en teléfono y en tablet sin desbordes',
        (tester) async {
      obs.agregarObservacion(_obs('OB-T3'));
      final s = CalidadSession.instance;
      s.seleccionarUsuario(
          s.usuariosDemo.firstWhere((u) => u.rol == RolCalidad.administrador));
      await _pintar(
          tester, const HojaLevantamientoPage(observacionId: 'OB-T3'));
      expect(find.text('Hoja de levantamiento'), findsOneWidget);
      expect(find.text('Observación original'), findsOneWidget);
      expect(find.text('Detalle levantado (corregido)'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _pintar(tester, const HojaLevantamientoPage(observacionId: 'OB-T3'),
          tamano: const Size(1280, 900));
      expect(tester.takeException(), isNull);
    });
  });

  group('02 · Avance y producción', () {
    setUp(prod.reiniciarConEjemplos);

    RegistroProduccion nuevo(String id, {bool extra = false}) =>
        RegistroProduccion(
          id: id,
          proyectoId: 'p',
          proyectoNombre: 'Obra',
          unidad: 'D-301',
          partida: 'Tapado',
          trabajadorId: '1-9',
          trabajadorNombre: 'Luis Díaz',
          montoClp: 40000,
          esExtra: extra,
          fechaRegistro: DateTime.now(),
        );

    test(
        'entregar exige foto; aprobar exige entrega; rechazar vuelve a en proceso',
        () {
      prod.agregar(nuevo('PR-T1', extra: true));
      expect(() => prod.aprobar('PR-T1'), throwsA(isA<ReglaProduccion>()));
      expect(() => prod.entregar('PR-T1', const AdjuntoProduccion()),
          throwsA(isA<ReglaProduccion>()));

      prod.adjuntarEvidenciaExtra(
          'PR-T1', const AdjuntoProduccion(path: '/extra.jpg'));
      prod.entregar('PR-T1', const AdjuntoProduccion(path: '/fin.jpg'),
          manifiesto: const AdjuntoProduccion(path: '/man.jpg'));
      var r = prod.porId('PR-T1')!;
      expect(r.entregado, isTrue);
      expect(r.porAprobar, isTrue);

      prod.rechazar('PR-T1', motivo: 'Mancha');
      r = prod.porId('PR-T1')!;
      expect(r.estadoEntrega, EstadoEntregaProduccion.enProceso);
      expect(r.fotoEntrega?.path, '/fin.jpg');

      prod.entregar('PR-T1', const AdjuntoProduccion(path: '/fin2.jpg'));
      prod.aprobar('PR-T1', autor: 'Admin');
      r = prod.porId('PR-T1')!;
      expect(r.aprobacion, AprobacionProduccion.aprobado);
      expect(() => prod.actualizarDatos('PR-T1', montoClp: 1),
          throwsA(isA<ReglaProduccion>()),
          reason: 'aprobado no se edita');
    });

    test(
        'la foto de respaldo es solo para extras y el monto no puede ser negativo',
        () {
      prod.agregar(nuevo('PR-T2'));
      expect(
          () => prod.adjuntarEvidenciaExtra(
              'PR-T2', const AdjuntoProduccion(path: '/x.jpg')),
          throwsA(isA<ReglaProduccion>()));
      expect(() => prod.actualizarDatos('PR-T2', montoClp: -5),
          throwsA(isA<ReglaProduccion>()));
    });

    test('el registro viaja al servidor y vuelve igual (sin incrustar fotos)',
        () {
      prod.agregar(nuevo('PR-T3', extra: true));
      prod.entregar(
          'PR-T3',
          const AdjuntoProduccion(
              path: '/fin.jpg', base64: 'AAAA', archivoId: 'a1'));
      final j = produccionAJson(prod.porId('PR-T3')!);
      expect((j['fotoEntrega'] as Map).containsKey('base64'), isFalse);
      final v = produccionDesdeJson(Map<String, dynamic>.from(j));
      expect(v.fotoEntrega?.archivoId, 'a1');
      expect(v.esExtra, isTrue);
      expect(v.montoClp, 40000);
      expect(v.estadoEntrega, EstadoEntregaProduccion.entregado);
    });

    testWidgets(
        'el panel muestra totales y abre la entrega, en escritorio y en teléfono',
        (tester) async {
      await _pintar(tester, const PanelProduccionPage(),
          tamano: const Size(1600, 1400));
      expect(find.text('Avance y producción'), findsWidgets);
      expect(find.text(clp(195000)), findsWidgets);
      expect(find.text('Cuadrillas'), findsWidgets,
          reason: 'menú lateral en pantalla ancha');
      await tester.tap(find.text('D-301').first);
      await tester.pumpAndSettle();
      expect(find.text('Entrega de partida D-301'), findsOneWidget);
      expect(find.text('Respaldo del extra'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('en teléfono el panel ofrece el botón flotante',
        (tester) async {
      await _pintar(tester, const PanelProduccionPage(),
          tamano: const Size(390, 2600));
      expect(find.text('Nuevo registro'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    test('un equipo agrupa varios trabajadores para filtrar producción', () {
      final equipos = EquiposProduccionRepository.instance..reiniciar();
      final equipo = equipos.crear(
        nombre: 'Terminaciones Torre C',
        trabajadorIds: ['ejemplo-1', 'ejemplo-2'],
        obra: 'Obra de ejemplo',
      );

      expect(equipo.trabajadorIds, hasLength(2));
      expect(equipos.porId(equipo.id)?.nombre, 'Terminaciones Torre C');
    });

    testWidgets('cuadrillas permite agrupar múltiples trabajadores',
        (tester) async {
      await _pintar(tester, const CuadrillasPage(),
          tamano: const Size(1280, 1600));
      expect(find.text('Control de cuadrillas'), findsOneWidget);
      expect(find.text('Nueva cuadrilla'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Nueva cuadrilla'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AlertDialog, 'Nueva cuadrilla'), findsWidgets);
      expect(find.byType(CheckboxListTile), findsWidgets);
      expect(tester.takeException(), isNull);

      await tester.tap(find.widgetWithText(TextButton, 'Cancelar'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(tester.takeException(), isNull,
          reason:
              'cerrar el diálogo no debe reutilizar controladores eliminados');
    });
  });
}
