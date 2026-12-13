// Lectura de la cédula de identidad (chilena o de extranjería) a partir del texto que
// reconoce la cámara. La fuente principal es la zona de lectura del reverso (MRZ, 3 líneas
// de 30 caracteres, norma OACI 9303 TD1): trae dígitos de control, así que lo leído se
// puede verificar. El frente solo se usa para recuperar tildes y como respaldo del RUN.
//
// La misma lógica existe en el servidor: backend/src/cumplimiento/registros/cedula.ts.

/// Datos de una cédula, listos para revisar y pasar a la ficha del trabajador.
class DatosCedula {
  const DatosCedula({
    this.run = '',
    this.nombres = '',
    this.apellidos = '',
    this.nacionalidad = '',
    this.codigoNacionalidad = '',
    this.sexo = '',
    this.fechaNacimiento,
    this.vencimiento,
    this.numeroDocumento = '',
    this.mrzVerificada = false,
    this.avisos = const [],
  });

  /// RUN normalizado "12345678-5" (sin puntos) o vacío.
  final String run;
  final String nombres, apellidos;
  final String nacionalidad, codigoNacionalidad;

  /// "Masculino", "Femenino" o vacío.
  final String sexo;
  final DateTime? fechaNacimiento, vencimiento;
  final String numeroDocumento;

  /// true cuando las 3 líneas del reverso se leyeron y sus dígitos de control cuadran.
  final bool mrzVerificada;
  final List<String> avisos;

  bool get runValido => run.isNotEmpty && normalizarRut(run) != null;
  bool get vigente => vencimiento == null || !vencimiento!.isBefore(_hoy());
  bool get completa => runValido && nombres.isNotEmpty && apellidos.isNotEmpty;

  /// Cantidad de datos útiles leídos (para mostrar "6 datos tomados de la cédula").
  int get cantidadDatos => [
        run.isNotEmpty,
        nombres.isNotEmpty,
        apellidos.isNotEmpty,
        nacionalidad.isNotEmpty,
        fechaNacimiento != null,
        sexo.isNotEmpty,
      ].where((x) => x).length;

  int? edadAl(DateTime dia) {
    final n = fechaNacimiento;
    if (n == null) return null;
    var e = dia.year - n.year;
    if (dia.month < n.month || (dia.month == n.month && dia.day < n.day)) e--;
    return e;
  }

  DatosCedula copyWith({
    String? run,
    String? nombres,
    String? apellidos,
    String? nacionalidad,
    String? codigoNacionalidad,
    String? sexo,
    DateTime? fechaNacimiento,
    DateTime? vencimiento,
    String? numeroDocumento,
    bool? mrzVerificada,
    List<String>? avisos,
  }) =>
      DatosCedula(
        run: run ?? this.run,
        nombres: nombres ?? this.nombres,
        apellidos: apellidos ?? this.apellidos,
        nacionalidad: nacionalidad ?? this.nacionalidad,
        codigoNacionalidad: codigoNacionalidad ?? this.codigoNacionalidad,
        sexo: sexo ?? this.sexo,
        fechaNacimiento: fechaNacimiento ?? this.fechaNacimiento,
        vencimiento: vencimiento ?? this.vencimiento,
        numeroDocumento: numeroDocumento ?? this.numeroDocumento,
        mrzVerificada: mrzVerificada ?? this.mrzVerificada,
        avisos: avisos ?? this.avisos,
      );

  /// Campos que se guardan en la ficha del trabajador (mismas claves que TrabajadoresData).
  Map<String, dynamic> aFicha() => {
        'rut': run,
        'nombres': nombres,
        'apellidos': apellidos,
        'nacionalidad': nacionalidad,
        'sexo': sexo,
        'fecha_nacimiento': fechaNacimiento?.toIso8601String(),
        'cedula_numero': numeroDocumento,
        'cedula_vencimiento': vencimiento?.toIso8601String(),
        'origen_datos': 'cedula',
      };
}

/// Lo que devuelve el escáner: los datos y las dos fotos de la cédula.
class ResultadoEscaneoCedula {
  const ResultadoEscaneoCedula(
      {required this.datos, this.fotoFrentePath, this.fotoReversoPath});
  final DatosCedula datos;
  final String? fotoFrentePath, fotoReversoPath;

  ResultadoEscaneoCedula conDatos(DatosCedula d) => ResultadoEscaneoCedula(
      datos: d,
      fotoFrentePath: fotoFrentePath,
      fotoReversoPath: fotoReversoPath);
}

DateTime _hoy() {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day);
}

// ---------------------------------------------------------------- RUT

String dvRut(String cuerpo) {
  var suma = 0, mult = 2;
  for (var i = cuerpo.length - 1; i >= 0; i--) {
    suma += int.parse(cuerpo[i]) * mult;
    mult = mult == 7 ? 2 : mult + 1;
  }
  final r = 11 - suma % 11;
  return r == 11 ? '0' : (r == 10 ? 'K' : '$r');
}

/// "12.345.678-5" o "123456785" → "12345678-5"; null si el dígito verificador no cuadra.
String? normalizarRut(String entrada) {
  final limpio = entrada.replaceAll(RegExp(r'[.\s]'), '').toUpperCase();
  final m = RegExp(r'^(\d{1,8})-?([\dK])$').firstMatch(limpio);
  if (m == null) return null;
  final cuerpo = int.parse(m.group(1)!).toString();
  return dvRut(cuerpo) == m.group(2) ? '$cuerpo-${m.group(2)}' : null;
}

/// "12345678-5" → "12.345.678-5".
String formatearRut(String rut) {
  final p = rut.split('-');
  if (p.length != 2) return rut;
  final cuerpo =
      p[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');
  return '$cuerpo-${p[1]}';
}

// ---------------------------------------------------------------- MRZ

int _valor(String c) {
  final u = c.codeUnitAt(0);
  if (u >= 48 && u <= 57) return u - 48;
  if (u >= 65 && u <= 90) return u - 55;
  return 0; // '<'
}

/// Dígito de control OACI 9303 (pesos 7, 3, 1).
String digitoControlMrz(String campo) {
  const pesos = [7, 3, 1];
  var s = 0;
  for (var i = 0; i < campo.length; i++) {
    s += _valor(campo[i]) * pesos[i % 3];
  }
  return '${s % 10}';
}

/// Corrige confusiones típicas del lector en posiciones que solo pueden ser números.
String _numerico(String s) => s
    .replaceAll('O', '0')
    .replaceAll('Q', '0')
    .replaceAll('D', '0')
    .replaceAll('I', '1')
    .replaceAll('L', '1')
    .replaceAll('Z', '2')
    .replaceAll('S', '5')
    .replaceAll('B', '8')
    .replaceAll('G', '6');

/// Deja una línea de texto como posible línea MRZ: mayúsculas, sin espacios y con '<'.
String _limpiarLinea(String l) {
  var s = l
      .toUpperCase()
      .replaceAll('«', '<<')
      .replaceAll('‹', '<')
      .replaceAll(' ', '');
  s = s.replaceAll(RegExp(r'[^A-Z0-9<]'), '');
  return s;
}

const _nacionalidades = {
  'CHL': 'Chilena',
  'PER': 'Peruana',
  'VEN': 'Venezolana',
  'COL': 'Colombiana',
  'BOL': 'Boliviana',
  'HTI': 'Haitiana',
  'ARG': 'Argentina',
  'ECU': 'Ecuatoriana',
  'DOM': 'Dominicana',
  'CUB': 'Cubana',
  'PRY': 'Paraguaya',
  'BRA': 'Brasileña',
  'URY': 'Uruguaya',
  'CHN': 'China',
  'ESP': 'Española',
  'USA': 'Estadounidense',
  'MEX': 'Mexicana',
};

String nacionalidadDesdeCodigo(String codigo) =>
    _nacionalidades[codigo] ?? codigo;

DateTime? _fechaMrz(String yymmdd, {required bool nacimiento}) {
  if (!RegExp(r'^\d{6}$').hasMatch(yymmdd)) return null;
  final yy = int.parse(yymmdd.substring(0, 2));
  final mm = int.parse(yymmdd.substring(2, 4));
  final dd = int.parse(yymmdd.substring(4, 6));
  if (mm < 1 || mm > 12 || dd < 1 || dd > 31) return null;
  final actual = DateTime.now().year % 100;
  final siglo = nacimiento ? (yy > actual ? 1900 : 2000) : 2000;
  return DateTime(siglo + yy, mm, dd);
}

String _titulo(String s) => s
    .split(RegExp(r'\s+'))
    .where((p) => p.isNotEmpty)
    .map((p) => p[0].toUpperCase() + p.substring(1).toLowerCase())
    .join(' ');

final _linea2 =
    RegExp(r'^(\d{6})(\d)([MF<])(\d{6})(\d)([A-Z<]{3})([0-9A-Z<]{11})(\d)$');

/// Busca las líneas del reverso en el texto reconocido y devuelve los datos, o null si no
/// hay una línea 2 reconocible (fecha, sexo, vencimiento y nacionalidad).
DatosCedula? leerMrz(String texto) {
  final lineas = texto
      .split(RegExp(r'[\r\n]+'))
      .map(_limpiarLinea)
      .where((l) => l.length >= 25)
      .toList();
  for (var i = 0; i < lineas.length; i++) {
    final l = lineas[i];
    if (l.length < 28 || l.length > 32) continue;
    // Las posiciones numéricas se corrigen antes de validar.
    final cand = l.length >= 30 ? l.substring(0, 30) : l.padRight(30, '<');
    final fija = _numerico(cand.substring(0, 15)) +
        cand.substring(15, 18) +
        cand.substring(18, 29) +
        _numerico(cand.substring(29));
    final m = _linea2.firstMatch(fija);
    if (m == null) continue;
    final avisos = <String>[];
    final nac = m.group(1)!, venc = m.group(4)!;
    final okNac = digitoControlMrz(nac) == m.group(2);
    final okVenc = digitoControlMrz(venc) == m.group(5);
    if (!okNac) avisos.add('Revisa la fecha de nacimiento');
    if (!okVenc) avisos.add('Revisa la fecha de vencimiento');

    final l1 = i > 0 ? lineas[i - 1] : '';
    final l3 = i + 1 < lineas.length ? lineas[i + 1] : '';

    // Número de documento (línea 1, posiciones 6 a 14) y su control.
    var numero = '';
    var okNumero = false;
    if (l1.length >= 15 && l1.startsWith('I')) {
      numero = _numerico(l1.substring(5, 14)).replaceAll('<', '');
      okNumero = digitoControlMrz(_numerico(l1.substring(5, 14))) ==
          _numerico(l1.substring(14, 15));
    }

    // RUN: en el dato opcional de la línea 2 ("12345678<5"), o en el de la línea 1.
    String run = '';
    for (final zona in [m.group(7)!, if (l1.length > 15) l1.substring(15)]) {
      final r = RegExp(r'(\d{7,8})<?([0-9K])').firstMatch(_numericoRun(zona));
      if (r != null) {
        final n = normalizarRut('${r.group(1)}-${r.group(2)}');
        if (n != null) {
          run = n;
          break;
        }
      }
    }
    if (run.isEmpty) avisos.add('No se pudo leer el RUT: ingrésalo a mano');

    // Nombres: APELLIDO1<APELLIDO2<<NOMBRE1<NOMBRE2
    var apellidos = '', nombres = '';
    final l3n = l3.replaceAll(RegExp(r'[0-9]'), '');
    if (l3n.contains('<<')) {
      final partes = l3n.split('<<');
      apellidos = _titulo(partes.first.replaceAll('<', ' '));
      nombres = _titulo(partes.skip(1).join(' ').replaceAll('<', ' '));
    } else {
      avisos.add('No se pudieron leer los nombres');
    }

    final codigo = m.group(6)!.replaceAll('<', '');
    final sexo =
        switch (m.group(3)) { 'M' => 'Masculino', 'F' => 'Femenino', _ => '' };
    return DatosCedula(
      run: run,
      nombres: nombres,
      apellidos: apellidos,
      codigoNacionalidad: codigo,
      nacionalidad: nacionalidadDesdeCodigo(codigo),
      sexo: sexo,
      fechaNacimiento: okNac ? _fechaMrz(nac, nacimiento: true) : null,
      vencimiento: okVenc ? _fechaMrz(venc, nacimiento: false) : null,
      numeroDocumento: numero,
      mrzVerificada:
          okNac && okVenc && (numero.isEmpty || okNumero) && run.isNotEmpty,
      avisos: avisos,
    );
  }
  return null;
}

String _numericoRun(String s) {
  // En la zona del RUN la K del dígito verificador es válida; el resto debe ser número.
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    final c = s[i];
    b.write(c == 'K' || c == '<' ? c : _numerico(c));
  }
  return b.toString();
}

String _sinTildes(String s) => s
    .toUpperCase()
    .replaceAll('Á', 'A')
    .replaceAll('É', 'E')
    .replaceAll('Í', 'I')
    .replaceAll('Ó', 'O')
    .replaceAll('Ú', 'U')
    .replaceAll('Ü', 'U')
    .replaceAll('Ñ', 'N');

/// Usa el texto del frente para devolver tildes y eñes que la zona del reverso no trae
/// ("PEREZ" → "Pérez") y como respaldo del RUN si el reverso no lo dio.
DatosCedula completarConFrente(DatosCedula d, String textoFrente) {
  final palabras = textoFrente
      .split(RegExp(r'[^A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+'))
      .where((p) => p.length > 1)
      .toList();
  final porClave = <String, String>{for (final p in palabras) _sinTildes(p): p};
  String mejorar(String nombre) => nombre.split(' ').map((p) {
        final f = porClave[_sinTildes(p)];
        return f == null ? p : _titulo(f);
      }).join(' ');
  var run = d.run;
  if (run.isEmpty) {
    final m = RegExp(r'(\d{1,2}\.?\d{3}\.?\d{3})\s*-\s*([\dkK])')
        .firstMatch(textoFrente);
    if (m != null) run = normalizarRut('${m.group(1)}-${m.group(2)}') ?? '';
  }
  return d.copyWith(
    nombres: mejorar(d.nombres),
    apellidos: mejorar(d.apellidos),
    run: run,
    avisos: run.isNotEmpty
        ? d.avisos.where((a) => !a.contains('RUT')).toList()
        : d.avisos,
  );
}

/// Respaldo cuando no hay reverso legible: lee lo que se pueda del frente.
DatosCedula leerFrente(String texto) {
  final base = completarConFrente(const DatosCedula(), texto);
  var nombres = '', apellidos = '';
  final lineas = texto.split(RegExp(r'[\r\n]+')).map((l) => l.trim()).toList();
  for (var i = 0; i < lineas.length; i++) {
    final u = _sinTildes(lineas[i]);
    if (u.startsWith('APELLIDOS') && i + 1 < lineas.length) {
      apellidos = _titulo(lineas[i + 1]);
    } else if (u.startsWith('NOMBRES') && i + 1 < lineas.length) {
      nombres = _titulo(lineas[i + 1]);
    }
  }
  return base.copyWith(
    nombres: nombres,
    apellidos: apellidos,
    avisos: ['Datos tomados del frente: revísalos con cuidado'],
  );
}
