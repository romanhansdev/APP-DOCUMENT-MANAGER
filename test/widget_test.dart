import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Importamos el widget principal desde app.dart (que reexporta main.dart)
import 'package:document_manager/app.dart';

void main() {
  testWidgets('Verifica que se muestre la pantalla de login',
      (WidgetTester tester) async {
    // Renderiza la app
    await tester.pumpWidget(DocumentManagerApp()); // 👈 sin const

    // Verifica que el título "Document Manager" esté visible
    expect(find.text('Document Manager'), findsOneWidget);
  });
}
