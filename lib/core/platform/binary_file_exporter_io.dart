import 'dart:io';
import 'dart:typed_data';

import 'package:document_manager/core/platform/abrir_archivo.dart';
import 'package:path_provider/path_provider.dart';

Future<void> exportBinaryFile({
  required Uint8List bytes,
  required String filename,
  String mimeType = 'application/octet-stream',
}) async {
  final dir = await getApplicationDocumentsDirectory();
  final file = File('${dir.path}/$filename');
  await file.writeAsBytes(bytes, flush: true);
  await abrirArchivo(file.path);
}
