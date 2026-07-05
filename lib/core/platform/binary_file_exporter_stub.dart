import 'dart:typed_data';

Future<void> exportBinaryFile({
  required Uint8List bytes,
  required String filename,
  String mimeType = 'application/octet-stream',
}) async {
  throw UnsupportedError(
      'Exportacion de archivos no soportada en esta plataforma.');
}
