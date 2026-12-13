/// Edición de la app que se compila.
///
/// `--dart-define=EDICION=mvp` deja solo lo que entra a la obra piloto
/// (Prevención con charlas y EPP, y RR.HH. con fichas y documentos).
/// Calidad y Avance siguen en el código, pero no se pueden abrir.
/// Sin el valor, la app trae todos los módulos, como hasta ahora.
const String kEdicion = String.fromEnvironment('EDICION');

const bool kEdicionMvp = kEdicion == 'mvp';

/// Rutas que no entran al piloto. En la edición MVP muestran el aviso de módulo apagado.
bool rutaFueraDelMvp(String? ruta) {
  if (!kEdicionMvp || ruta == null) return false;
  return ruta.startsWith('/calidad') || ruta.startsWith('/avance');
}
