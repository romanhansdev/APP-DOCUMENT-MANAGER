import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../../cumplimiento/cumplimiento_api.dart';
import '../../cumplimiento/cumplimiento_sesion.dart';

/// Anulación de un registro: no se borra, queda visible con su motivo.
class AnulacionRemota {
  const AnulacionRemota({required this.en, required this.motivo});

  final DateTime en;
  final String motivo;
}

/// Puente entre un repositorio en memoria de la app y una entidad del servidor.
class AdaptadorEntidad {
  const AdaptadorEntidad({
    required this.modulo,
    required this.entidad,
    required this.aplicar,
    this.limpiarLocal,
  });

  final String modulo;
  final String entidad;

  /// Llamado al llegar un cambio del servidor. El repositorio actualiza su lista
  /// sin volver a publicar el cambio.
  final void Function(
          String id, Map<String, dynamic> datos, AnulacionRemota? anulacion)
      aplicar;

  /// Borra de la memoria los datos de ejemplo antes de la primera descarga, para
  /// que con sesión la app muestre solo lo que hay en el servidor.
  final void Function()? limpiarLocal;

  String get clave => '$modulo/$entidad';
}

/// Resultado visible de la última sincronización.
class EstadoSincronizacion {
  const EstadoSincronizacion({
    required this.pendientes,
    required this.ultimaSincronizacion,
    required this.errores,
    required this.conflictos,
  });

  final int pendientes;
  final DateTime? ultimaSincronizacion;
  final List<String> errores;
  final int conflictos;
}

/// Guarda primero en el teléfono y sincroniza con el servidor cuando hay sesión.
///
/// * Cada cambio local entra a una cola persistida en disco (funciona sin señal).
/// * `sincronizar()` envía la cola (`sync/push`) y trae lo nuevo (`sync/pull`).
/// * Si otro usuario cambió el mismo registro, gana la copia del servidor y se avisa.
/// * Nada se borra: las bajas viajan como anulaciones con motivo.
class Sincronizador extends ChangeNotifier {
  Sincronizador._();

  static final Sincronizador instance = Sincronizador._();

  final Map<String, AdaptadorEntidad> _adaptadores = {};
  final Map<String, int> _versiones = {};
  final List<Map<String, dynamic>> _cola = [];

  /// Última copia conocida de cada registro (del servidor o hecha en el teléfono).
  /// Se guarda en disco para que, al abrir la app sin señal, las pantallas
  /// muestren lo mismo que antes de cerrarla.
  final Map<String, Map<String, dynamic>> _espejo = {};
  // Los repositorios viven en memoria: en cada arranque se descarga todo desde 0.
  String _cursor = '0';

  /// El teléfono ya trabajó con una empresa: no se muestran datos de ejemplo y
  /// los cambios hechos sin señal se encolan desde el arranque.
  bool _vinculado = false;
  bool get vinculado => _vinculado;
  DateTime? _ultima;
  final List<String> _errores = [];
  int _conflictos = 0;
  bool _cargado = false;
  bool _enCurso = false;
  Timer? _programado;

  /// Para tests: evita tocar el disco.
  @visibleForTesting
  bool persistir = true;

  /// Para tests: carpeta donde se guarda el estado en vez de la del sistema.
  @visibleForTesting
  Directory? carpetaPrueba;

  /// Para tests: simula que la app se cerró (olvida todo lo que está en memoria).
  @visibleForTesting
  void simularCierre() {
    _programado?.cancel();
    _adaptadores.clear();
    _versiones.clear();
    _cola.clear();
    _espejo.clear();
    _cursor = '0';
    _vinculado = false;
    _cargado = false;
    _errores.clear();
    _conflictos = 0;
  }

  /// Para tests: deja el teléfono como vinculado a una empresa sin pasar por el servidor.
  @visibleForTesting
  Future<void> vincularParaPrueba() async {
    await _cargar();
    _vinculado = true;
    await _guardarEstado();
  }

  /// Para tests: aplica un cambio como si viniera del servidor.
  @visibleForTesting
  Future<void> aplicarRemotoParaPrueba(Map<String, dynamic> cambio) async {
    _aplicarRemoto(cambio);
    await _guardarEstado();
  }

  EstadoSincronizacion get estado => EstadoSincronizacion(
        pendientes: _cola.length,
        ultimaSincronizacion: _ultima,
        errores: List.unmodifiable(_errores),
        conflictos: _conflictos,
      );

  /// Llamar en `main()` antes de `runApp`: carga la cola guardada en el teléfono.
  Future<void> iniciar() => _cargar();

  void registrar(AdaptadorEntidad a) {
    _adaptadores[a.clave] = a;
    if (!_vinculado) return;
    a.limpiarLocal?.call();
    // Restaura lo guardado en el teléfono antes de la primera descarga.
    for (final r in _espejo.values
        .where((r) => '${r['modulo']}/${r['entidad']}' == a.clave)
        .toList()) {
      _aplicarEnAdaptador(a, r);
    }
  }

  /// Cantidad de registros guardados en el teléfono (para la franja de estado y tests).
  int get registrosLocales => _espejo.length;

  String _claveRegistro(String modulo, String entidad, String id) =>
      '$modulo/$entidad/$id';

  /// Publica un alta o edición hecha en la app.
  Future<void> guardar(String modulo, String entidad, String id,
      Map<String, dynamic> datos) async {
    await _cargar();
    if (!_vinculado) return; // Modo demostración: nada sale del teléfono.
    final clave = _claveRegistro(modulo, entidad, id);
    // Si ya hay una edición pendiente del mismo registro, basta con la última.
    _cola.removeWhere((c) =>
        c['operacion'] == 'guardar' &&
        _claveRegistro(c['modulo'], c['entidad'], c['id']) == clave);
    _cola.add({
      'operacion': 'guardar',
      'modulo': modulo,
      'entidad': entidad,
      'id': id,
      'datos': _normalizar(datos),
    });
    final previo = _espejo[clave];
    _espejo[clave] = {
      'modulo': modulo,
      'entidad': entidad,
      'id': id,
      'datos': _normalizar(datos),
      if (previo?['anulacion'] != null) 'anulacion': previo!['anulacion'],
    };
    await _guardarEstado();
    _programar();
  }

  /// Publica una anulación con motivo (los registros no se borran).
  Future<void> anular(
      String modulo, String entidad, String id, String motivo) async {
    await _cargar();
    if (!_vinculado) return;
    final clave = _claveRegistro(modulo, entidad, id);
    final enEspejo = _espejo[clave];
    if (enEspejo != null) {
      _espejo[clave] = {
        ...enEspejo,
        'anulacion': {
          'en': DateTime.now().toUtc().toIso8601String(),
          'motivo': motivo
        }
      };
    }
    if (!_versiones.containsKey(clave)) {
      // Nunca llegó al servidor: basta con no enviarlo.
      _espejo.remove(clave);
      _cola.removeWhere(
          (c) => _claveRegistro(c['modulo'], c['entidad'], c['id']) == clave);
      await _guardarEstado();
      notifyListeners();
      return;
    }
    _cola.add({
      'operacion': 'anular',
      'modulo': modulo,
      'entidad': entidad,
      'id': id,
      'motivo': motivo,
    });
    await _guardarEstado();
    _programar();
  }

  void _programar() {
    notifyListeners();
    _programado?.cancel();
    _programado =
        Timer(const Duration(seconds: 2), () => unawaited(sincronizar()));
  }

  /// Envía la cola y trae los cambios del resto. Sin sesión de empresa no hace nada:
  /// los cambios quedan guardados en el teléfono hasta que haya sesión.
  Future<void> sincronizar() async {
    final sesion = CumplimientoSesion.instance;
    final token = sesion.token;
    if (token == null || _enCurso) return;
    _enCurso = true;
    try {
      await _cargar();
      await _enviar(sesion.api, token);
      await _traer(sesion.api, token);
      _ultima = DateTime.now();
    } on CumplimientoError catch (e) {
      sesion.manejarError(e);
      _anotarError(e.mensaje);
    } on SocketException {
      _anotarError(
          'Sin conexión: los cambios quedan guardados en el teléfono.');
    } catch (e) {
      _anotarError('No se pudo sincronizar: $e');
    } finally {
      _enCurso = false;
      await _guardarEstado();
      notifyListeners();
    }
  }

  Future<void> _enviar(CumplimientoApi api, String token) async {
    while (_cola.isNotEmpty) {
      // Un mismo registro va una sola vez por lote: su versión depende del envío anterior.
      final vistos = <String>{};
      final lote = <Map<String, dynamic>>[];
      for (final c in _cola) {
        if (lote.length == 200 ||
            !vistos.add(_claveRegistro(c['modulo'], c['entidad'], c['id']))) {
          break;
        }
        lote.add(c);
      }
      final cambios = lote.map((c) {
        final v =
            _versiones[_claveRegistro(c['modulo'], c['entidad'], c['id'])] ?? 0;
        return {...c, 'version': v};
      }).toList();
      final r = await api.post('sync/push', {'cambios': cambios}, token: token)
          as Map<String, dynamic>;
      final resultados = (r['resultados'] as List).cast<Map<String, dynamic>>();
      for (var i = 0; i < resultados.length; i++) {
        final res = resultados[i];
        final c = lote[i];
        final clave = _claveRegistro(c['modulo'], c['entidad'], c['id']);
        switch (res['estado']) {
          case 'aceptado':
            _versiones[clave] = (res['version'] as num).toInt();
            break;
          case 'conflicto':
            // Gana el servidor: se aplica su copia y se avisa.
            _conflictos++;
            _aplicarRemoto(Map<String, dynamic>.from(res['servidor'] as Map));
            break;
          default:
            _anotarError(
                '${c['modulo']}/${c['entidad']} ${c['id']}: ${res['mensaje']}');
        }
      }
      _cola.removeRange(0, lote.length);
      await _guardarEstado();
    }
  }

  Future<void> _traer(CumplimientoApi api, String token) async {
    if (!_vinculado) {
      // Primera vez con la empresa: fuera los datos de ejemplo.
      for (final a in _adaptadores.values) {
        a.limpiarLocal?.call();
      }
      _vinculado = true;
      await _guardarEstado();
    }
    var hayMas = true;
    while (hayMas) {
      final r = await api.get('sync/pull',
          token: token,
          query: {'cursor': _cursor, 'limite': '500'}) as Map<String, dynamic>;
      for (final c in (r['cambios'] as List).cast<Map>()) {
        _aplicarRemoto(Map<String, dynamic>.from(c));
      }
      _cursor = r['cursor'].toString();
      hayMas = r['hayMas'] == true;
    }
  }

  void _aplicarRemoto(Map<String, dynamic> r) {
    final modulo = r['modulo'] as String,
        entidad = r['entidad'] as String,
        id = r['id'].toString();
    final clave = _claveRegistro(modulo, entidad, id);
    _versiones[clave] = (r['version'] as num).toInt();
    _espejo[clave] = {
      'modulo': modulo,
      'entidad': entidad,
      'id': id,
      'datos': Map<String, dynamic>.from(r['datos'] as Map),
      if (r['anulacion'] != null)
        'anulacion': Map<String, dynamic>.from(r['anulacion'] as Map),
    };
    final a = _adaptadores['$modulo/$entidad'];
    if (a == null) return;
    _aplicarEnAdaptador(a, _espejo[clave]!);
  }

  void _aplicarEnAdaptador(AdaptadorEntidad a, Map<String, dynamic> r) {
    final id = r['id'].toString();
    final an = r['anulacion'] as Map?;
    try {
      a.aplicar(
        id,
        Map<String, dynamic>.from(r['datos'] as Map),
        an == null
            ? null
            : AnulacionRemota(
                en: DateTime.parse(an['en'] as String).toLocal(),
                motivo: an['motivo'].toString()),
      );
    } catch (e) {
      _anotarError('No se pudo aplicar ${a.clave} $id: $e');
    }
  }

  void _anotarError(String m) {
    _errores.add(m);
    if (_errores.length > 20) _errores.removeAt(0);
  }

  /// Al cerrar sesión de empresa, se olvida el cursor para no mezclar empresas.
  Future<void> reiniciar() async {
    _cola.clear();
    _versiones.clear();
    _espejo.clear();
    _cursor = '0';
    _vinculado = false;
    _errores.clear();
    _conflictos = 0;
    await _guardarEstado();
    notifyListeners();
  }

  static dynamic _normalizar(dynamic v) {
    if (v is DateTime) return v.toIso8601String();
    if (v is Enum) return v.name;
    if (v is Map) {
      return v.map((k, x) => MapEntry(k.toString(), _normalizar(x)));
    }
    if (v is Iterable) return v.map(_normalizar).toList();
    if (v is double && (v.isNaN || v.isInfinite)) return null;
    return v;
  }

  // Persistencia local --------------------------------------------------------

  Future<File?> _archivo() async {
    if (!persistir) return null;
    try {
      final dir = carpetaPrueba ?? await getApplicationSupportDirectory();
      return File('${dir.path}/sincronizacion.json');
    } catch (_) {
      return null;
    }
  }

  Future<void> _cargar() async {
    if (_cargado) return;
    _cargado = true;
    final f = await _archivo();
    if (f == null || !await f.exists()) return;
    try {
      final j = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
      _versiones
          .addAll(Map<String, int>.from((j['versiones'] as Map?) ?? const {}));
      _vinculado = j['vinculado'] == true;
      final espejo = (j['espejo'] as Map?) ?? const {};
      espejo.forEach((k, v) =>
          _espejo[k.toString()] = Map<String, dynamic>.from(v as Map));
      _cola.insertAll(
          0,
          ((j['cola'] as List?) ?? const [])
              .cast<Map>()
              .map((m) => Map<String, dynamic>.from(m)));
    } catch (_) {
      // Archivo dañado: se parte de cero y el próximo pull trae todo.
    }
  }

  Future<void> _guardarEstado() async {
    final f = await _archivo();
    if (f == null) return;
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(jsonEncode({
      'vinculado': _vinculado,
      'versiones': _versiones,
      'cola': _cola,
      'espejo': _espejo
    }));
    await tmp.rename(f.path);
  }
}
