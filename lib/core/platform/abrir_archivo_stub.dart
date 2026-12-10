import 'package:open_file/open_file.dart';

/// Abre un archivo con la app predeterminada del sistema.
Future<void> abrirArchivo(String ruta) async {
  await OpenFile.open(ruta);
}
