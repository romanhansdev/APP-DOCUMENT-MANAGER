import 'package:document_manager/core/marca/tema.dart';
import 'package:document_manager/data/documentos_trabajador_data.dart';
import 'package:document_manager/data/trabajadores_data.dart';
import 'package:document_manager/rr_hh/cedula/datos_cedula.dart';
import 'package:document_manager/rr_hh/cedula/escaner_cedula_page.dart';
import 'package:document_manager/rr_hh/ingresar_trabajador_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Arma un reverso válido (3 líneas TD1) para las pruebas.
String reverso({
  String numero = '123456789',
  String nacimiento = '850312',
  String sexo = 'M',
  String vencimiento = '310514',
  String pais = 'CHL',
  String run = '12345678<5',
  String nombres = 'PEREZ<SOTO<<JUAN<ANDRES',
}) {
  final l1 = 'INCHL$numero${digitoControlMrz(numero)}'.padRight(30, '<');
  final opcional = run.padRight(11, '<');
  final sinCompuesto =
      '$nacimiento${digitoControlMrz(nacimiento)}$sexo$vencimiento${digitoControlMrz(vencimiento)}$pais$opcional';
  final l2 = '$sinCompuesto${digitoControlMrz(sinCompuesto)}';
  final l3 = nombres.padRight(30, '<');
  return 'REPUBLICA DE CHILE\n$l1\n$l2\n$l3\n';
}

void main() {
  group('RUT', () {
    test('normaliza y valida el dígito verificador', () {
      expect(normalizarRut('12.345.678-5'), '12345678-5');
      expect(normalizarRut('123456785'), '12345678-5');
      expect(normalizarRut('12.345.678-4'), isNull);
      expect(formatearRut('12345678-5'), '12.345.678-5');
      expect(normalizarRut('5.126.663-3'), '5126663-3');
    });
  });

  group('Reverso de la cédula (MRZ)', () {
    test('lee todos los datos y verifica los controles', () {
      final d = leerMrz(reverso())!;
      expect(d.run, '12345678-5');
      expect(d.apellidos, 'Perez Soto');
      expect(d.nombres, 'Juan Andres');
      expect(d.nacionalidad, 'Chilena');
      expect(d.sexo, 'Masculino');
      expect(d.fechaNacimiento, DateTime(1985, 3, 12));
      expect(d.vencimiento, DateTime(2031, 5, 14));
      expect(d.numeroDocumento, '123456789');
      expect(d.mrzVerificada, isTrue);
      expect(d.avisos, isEmpty);
      expect(d.cantidadDatos, 6);
    });

    test('tolera errores típicos del lector: espacios, O por 0 y «', () {
      final t = reverso()
          .replaceFirst('850312', '85O312')
          .replaceFirst('PEREZ<SOTO<<', 'PEREZ<SOTO«')
          .replaceAll('<<<<', '< <<<');
      final d = leerMrz(t)!;
      expect(d.fechaNacimiento, DateTime(1985, 3, 12));
      expect(d.apellidos, 'Perez Soto');
      expect(d.run, '12345678-5');
    });

    test('un control que no cuadra no inventa la fecha y avisa', () {
      final bueno = '850312${digitoControlMrz('850312')}';
      final t = reverso().replaceFirst(
          bueno, '850312${(int.parse(digitoControlMrz('850312')) + 1) % 10}');
      final d = leerMrz(t)!;
      expect(d.fechaNacimiento, isNull);
      expect(d.mrzVerificada, isFalse);
      expect(d.avisos, contains('Revisa la fecha de nacimiento'));
    });

    test('cédula de extranjería: nacionalidad, sexo femenino y RUN con K', () {
      final d = leerMrz(reverso(
          pais: 'VEN',
          sexo: 'F',
          run: '25123456<K',
          nombres: 'RODRIGUEZ<<MARIA<JOSE'))!;
      expect(normalizarRut('25123456-K'), isNull,
          reason: 'K no es el DV de ese cuerpo');
      expect(d.nacionalidad, 'Venezolana');
      expect(d.sexo, 'Femenino');
      expect(d.run, isEmpty, reason: 'un RUN con DV incorrecto no se acepta');
      expect(d.avisos, contains('No se pudo leer el RUT: ingrésalo a mano'));
    });

    test('texto sin reverso no devuelve nada', () {
      expect(leerMrz('CÉDULA DE IDENTIDAD\nAPELLIDOS\nPÉREZ'), isNull);
    });
  });

  group('Frente', () {
    test('devuelve las tildes y respalda el RUN', () {
      final d = completarConFrente(leerMrz(reverso())!,
          'APELLIDOS\nPÉREZ SOTO\nNOMBRES\nJUAN ANDRÉS\nRUN 12.345.678-5');
      expect(d.apellidos, 'Pérez Soto');
      expect(d.nombres, 'Juan Andrés');
      final solo = leerFrente(
          'APELLIDOS\nPÉREZ SOTO\nNOMBRES\nJUAN ANDRÉS\nRUN 12.345.678-5');
      expect(solo.run, '12345678-5');
      expect(solo.nombres, 'Juan Andrés');
      expect(solo.apellidos, 'Pérez Soto');
    });

    test('la ficha usa las mismas claves que RR.HH.', () {
      final f = leerMrz(reverso())!.aFicha();
      expect(f['rut'], '12345678-5');
      expect(f['fecha_nacimiento'], startsWith('1985-03-12'));
      expect(f['sexo'], 'Masculino');
      expect(f['origen_datos'], 'cedula');
    });
  });

  group('Pantallas', () {
    Future<void> pintar(WidgetTester t, Widget w, Size tam,
        {Object? args}) async {
      t.view.physicalSize = tam;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(
        key: UniqueKey(),
        theme: temaDocumentManager(),
        onGenerateRoute: (st) => MaterialPageRoute(
            builder: (_) => w, settings: RouteSettings(arguments: args)),
      ));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
    }

    final leido = ResultadoEscaneoCedula(
      datos: completarConFrente(leerMrz(reverso())!, 'PÉREZ SOTO\nJUAN ANDRÉS'),
      fotoFrentePath: '/tmp/frente.jpg',
      fotoReversoPath: '/tmp/reverso.jpg',
    );

    for (final (nombre, tam) in [
      ('teléfono', const Size(390, 900)),
      ('tablet', const Size(1280, 800))
    ]) {
      testWidgets('escáner y revisión se dibujan en $nombre', (t) async {
        await pintar(t, const EscanerCedulaPage(usarCamara: false), tam);
        expect(find.text('Muestra el REVERSO de la cédula'), findsOneWidget);
        expect(find.text('Datos de la cédula'),
            tam.width > 1000 ? findsOneWidget : findsNothing,
            reason: 'panel lateral solo en tablet');
        expect(t.takeException(), isNull);

        await pintar(
            t,
            EscanerCedulaPage(
                usarCamara: false,
                pasoInicial: PasoEscaneo.revisar,
                inicial: leido),
            tam);
        expect(find.text('12.345.678-5'), findsOneWidget);
        expect(find.text('Pérez Soto'), findsOneWidget);
        expect(find.text('Lectura correcta'), findsOneWidget);
        expect(find.text('Frente y reverso guardados'), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('un RUT mal escrito bloquea "Usar datos"', (t) async {
      await pintar(
          t,
          EscanerCedulaPage(
              usarCamara: false,
              pasoInicial: PasoEscaneo.revisar,
              inicial: leido),
          const Size(390, 900));
      FilledButton boton() =>
          t.widget<FilledButton>(find.byKey(const ValueKey('usar-datos')));
      expect(boton().onPressed, isNotNull);
      await t.enterText(
          find.byKey(const ValueKey('campo-run')), '12.345.678-4');
      await t.pump();
      expect(find.text('RUT inválido: revisa el dígito verificador'),
          findsOneWidget);
      expect(boton().onPressed, isNull);
    });

    testWidgets('la ficha llega prellenada y guarda la cédula en documentos',
        (t) async {
      final antes = DocumentosTrabajadorData.obtenerTodos().length;
      await pintar(t, const IngresarTrabajadorPage(), const Size(430, 3200),
          args: {'cedula': leido});
      expect(find.text('6 datos tomados de la cédula'), findsOneWidget);
      expect(find.text('Juan Andrés'), findsOneWidget);
      expect(find.text('Tomado de la cédula'), findsWidgets);
      expect(find.text('Masculino'), findsOneWidget);
      expect(t.takeException(), isNull);
      // Guardar exige además correo, empresa, obra y fecha: aquí solo se revisa que no se pierda la lectura.
      expect(TrabajadoresData.existeTrabajador('12345678-5'), isFalse);
      expect(DocumentosTrabajadorData.obtenerTodos().length, antes);
    });
  });
}
