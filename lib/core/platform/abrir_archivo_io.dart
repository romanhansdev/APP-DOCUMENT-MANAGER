import 'dart:io';

import 'package:open_file/open_file.dart';

/// Abre un archivo con la app predeterminada del sistema.
///
/// En Mac se usa el comando `open`, porque el paquete open_file no trae
/// implementación para macOS.
Future<void> abrirArchivo(String ruta) async {
  if (Platform.isMacOS) {
    await Process.run('open', [ruta]);
    return;
  }
  await OpenFile.open(ruta);
}
