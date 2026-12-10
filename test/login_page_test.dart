import 'package:document_manager/pages/login_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('el login muestra la marca y el acceso', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MaterialApp(home: LoginPage()));

    expect(find.text('DOCUMENT MANAGER'), findsOneWidget);
    expect(find.text('SITE & COMPLIANCE'), findsOneWidget);
    expect(find.text('Ingresar'), findsOneWidget);
    expect(find.text('Soy trabajador: firmar mis documentos'), findsOneWidget);
    // Sin DEMO_PIN no se ofrece la cuenta demo.
    expect(find.text('Usar cuenta demo'), findsNothing);
  });
}
