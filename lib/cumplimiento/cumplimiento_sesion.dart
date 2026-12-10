import 'package:flutter/foundation.dart';

import 'dart:async';

import '../core/remoto/sincronizador.dart';
import 'cumplimiento_api.dart';

/// Sesión del usuario de la empresa contra la API de cumplimiento.
/// El token vive solo en memoria: al cerrar la app hay que volver a ingresar.
class CumplimientoSesion extends ChangeNotifier {
  CumplimientoSesion._();

  static final CumplimientoSesion instance = CumplimientoSesion._();

  final CumplimientoApi api = CumplimientoApi();

  String? _token;
  Map<String, dynamic>? _actor;
  String? _rutEmpresa;

  String? get token => _token;
  bool get activa => _token != null;
  String get rol => (_actor?['rol'] ?? '').toString();

  /// RUT del empleador: el trabajador lo necesita para ingresar con su clave.
  String? get rutEmpresa => _rutEmpresa;

  bool get puedeAnular => rol == 'admin' || rol == 'prevencionista';

  String get nombre => (_actor?['nombre'] ?? '').toString();
  String get email => (_actor?['email'] ?? '').toString();

  /// Roles por módulo que asignó el administrador: modulo -> (rol, alcance).
  Map<String, ({String rol, List<String> alcance})> _modulos = {};
  Map<String, ({String rol, List<String> alcance})> get modulos => _modulos;

  ({String rol, List<String> alcance})? accesoModulo(String modulo) => _modulos[modulo];

  Future<void> cargarModulos() async {
    final t = _token;
    if (t == null) return;
    final r = await api.get('sync/modulos', token: t) as Map<String, dynamic>;
    _modulos = {
      for (final m in (r['modulos'] as List).cast<Map>())
        m['modulo'].toString(): (
          rol: m['rol'].toString(),
          alcance: ((m['alcance'] as List?) ?? const []).map((e) => e.toString()).toList(),
        ),
    };
    notifyListeners();
  }

  Future<void> ingresar({required String email, required String password, required String rutEmpresa}) async {
    final r = await api.ingresarEmpresa(email.trim(), password);
    final cambioEmpresa = _rutEmpresa != null && _rutEmpresa != rutEmpresa.trim();
    _token = r.token;
    _actor = r.actor;
    _rutEmpresa = rutEmpresa.trim();
    notifyListeners();
    // Cambios pendientes de otra empresa no se mezclan con esta.
    if (cambioEmpresa) await Sincronizador.instance.reiniciar();
    await cargarModulos();
    unawaited(Sincronizador.instance.sincronizar());
  }

  Future<void> salir() async {
    final t = _token;
    _token = null;
    _actor = null;
    _modulos = {};
    notifyListeners();
    if (t != null) {
      try {
        await api.cerrarSesion(t);
      } catch (_) {
        // El token expira solo en el servidor; no bloquea la salida.
      }
    }
  }

  /// Si la API responde 401, la sesión venció.
  void manejarError(Object e) {
    if (e is CumplimientoError && e.sinSesion) {
      _token = null;
      _actor = null;
      notifyListeners();
    }
  }
}
