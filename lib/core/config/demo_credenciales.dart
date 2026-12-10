/// Credencial de los usuarios de demostración.
///
/// No hay claves en el repositorio: los usuarios demo solo pueden ingresar
/// si la app se compila con `--dart-define=DEMO_PIN=<pin>`. Sin ese valor,
/// las cuentas demo existen pero ninguna clave las abre.
const String kDemoPin = String.fromEnvironment('DEMO_PIN');

const bool kDemoHabilitado = kDemoPin != '';

/// Compara una clave guardada con la ingresada. Una clave vacía nunca coincide.
bool claveCoincide(String guardada, String ingresada) =>
    guardada.isNotEmpty && guardada == ingresada;
