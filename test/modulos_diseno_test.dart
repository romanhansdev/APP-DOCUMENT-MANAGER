import 'package:document_manager/calidad/data/calidad_session.dart';
import 'package:document_manager/calidad/models/calidad_usuario_model.dart';
import 'package:document_manager/calidad/pages/calidad_page.dart';
import 'package:document_manager/calidad/pages/casas_page.dart';
import 'package:document_manager/prevencion/data/prevencion_session.dart';
import 'package:document_manager/prevencion/models/usuario_prevencion_model.dart';
import 'package:document_manager/prevencion/pages/prevencion_menu_page.dart';
import 'package:document_manager/prevencion/pages/prevencion_obra_page.dart';
import 'package:document_manager/rr_hh/data/rrhh_session.dart';
import 'package:document_manager/rr_hh/rrhh_acceso_page.dart';
import 'package:document_manager/rr_hh/rrhh_menu_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pintar(WidgetTester tester, Widget pagina) async {
  tester.view.physicalSize = const Size(390 * 3, 844 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: pagina));
  await tester.pump();
}

void main() {
  test('cada módulo expone un administrador y un supervisor demo', () {
    final prevencion = PrevencionSession.instance.usuariosDemoAcceso;
    expect(prevencion, hasLength(2));
    expect(
      prevencion.map((usuario) => usuario.rol).toSet(),
      {RolPrevencion.jefePrevencion, RolPrevencion.supervisor},
    );

    final rrhh = RrhhSession.instance.usuariosDemo;
    expect(rrhh, hasLength(2));
    expect(
      rrhh.map((usuario) => usuario.rol).toSet(),
      {RolRrhh.administrador, RolRrhh.supervisorObra},
    );

    final calidad = CalidadSession.instance.usuariosDemo;
    expect(calidad, hasLength(2));
    expect(
      calidad.map((usuario) => usuario.rol).toSet(),
      {RolCalidad.administrador, RolCalidad.supervisor},
    );
  });

  testWidgets('Prevención: acceso con el diseño nuevo', (tester) async {
    PrevencionSession.instance.cerrarSesionPrevencion();
    await _pintar(tester, const PrevencionMenuPage());
    expect(find.text('Prevención'), findsOneWidget);
    expect(find.text('Ingresar a Prevención'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final rol in RolPrevencion.values) {
    testWidgets('Prevención: panel de ${rol.name} sin desbordes',
        (tester) async {
      final session = PrevencionSession.instance;
      final usuario = session.usuarios.firstWhere((u) => u.rol == rol);
      session.seleccionarUsuario(usuario);
      await _pintar(tester, const PrevencionMenuPage());
      expect(find.text('Prevención'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _pintar(tester, const PrevencionObraPage());
      expect(find.text('Panel de obra'), findsOneWidget);
      expect(tester.takeException(), isNull);
      session.cerrarSesionPrevencion();
    });
  }

  testWidgets('RR.HH.: acceso y menú sin desbordes', (tester) async {
    final session = RrhhSession.instance;
    session.cerrarSesion();
    await _pintar(tester, const RrhhAccesoPage());
    expect(find.text('Entrar a RR.HH.'), findsOneWidget);
    for (final usuario in session.usuariosDemo) {
      session.seleccionarUsuario(usuario);
      await _pintar(tester, const RRHHMenuPage());
      expect(find.text('Recursos Humanos'), findsOneWidget);
      expect(find.text('Entrega de EPP'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
    session.cerrarSesion();
  });

  testWidgets('Calidad: panel sin desbordes', (tester) async {
    final session = CalidadSession.instance;
    for (final usuario in session.usuariosDemo) {
      session.seleccionarUsuario(usuario);
      await _pintar(tester, const CalidadPage());
      expect(find.text('Proyectos'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('Calidad: supervisor puede abrir creación de proyecto',
      (tester) async {
    final session = CalidadSession.instance;
    final supervisor = session.usuariosDemo.firstWhere(
      (usuario) => usuario.rol == RolCalidad.supervisor,
    );
    session.seleccionarUsuario(supervisor);

    await _pintar(tester, const CasasPage());
    expect(find.text('Crear proyecto'), findsOneWidget);

    await tester.tap(find.text('Crear proyecto'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    session.cerrarSesion();
  });
}
