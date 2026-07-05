import 'dart:typed_data';

Future<void> exportPdfBytes({
  required Uint8List bytes,
  required String filename,
}) {
  throw UnsupportedError('Exportación de PDF no soportada en esta plataforma.');
}
