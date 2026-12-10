import 'package:document_manager/core/platform/escritorio.dart';
import 'package:document_manager/pages/login_page.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

void main() {
  for (final plataforma in [TargetPlatform.windows, TargetPlatform.macOS]) {
    testWidgets('escritorio ${plataforma.name}: cámara pasa a archivo y el login se ve en ventana ancha', (tester) async {
      debugDefaultTargetPlatformOverride = plataforma;
      expect(esEscritorio, isTrue);
      expect(fuenteImagenSegura(ImageSource.camera), ImageSource.gallery);
      expect(fuenteImagenSegura(ImageSource.gallery), ImageSource.gallery);

      tester.view.physicalSize = const Size(1280, 820);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(home: LoginPage()));
      expect(find.text('DOCUMENT MANAGER'), findsOneWidget);
      expect(tester.takeException(), isNull);
      debugDefaultTargetPlatformOverride = null;
    });
  }

  test('en teléfono la cámara se mantiene', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(esEscritorio, isFalse);
    expect(fuenteImagenSegura(ImageSource.camera), ImageSource.camera);
    debugDefaultTargetPlatformOverride = null;
  });
}
