import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../core/config/app_environment.dart';

/// Error devuelto por la API de cumplimiento, con el mensaje listo para mostrar.
class CumplimientoError implements Exception {
  CumplimientoError(this.status, this.codigo, this.mensaje);

  final int status;
  final String codigo;
  final String mensaje;

  bool get sinSesion => status == 401;

  @override
  String toString() => mensaje;
}

/// Resultado de una firma: el PDF sellado queda en el servidor con su huella SHA-256
/// y el trabajador recibe una copia en su correo personal.
class ResultadoFirma {
  const ResultadoFirma({required this.documentoId, required this.sha256});

  final String documentoId;
  final String sha256;
}

/// Cliente de `/api/cumplimiento`: EPP, charlas, consentimiento, documentos y firma del trabajador.
/// El token va como `Authorization: Bearer`. Nunca guarda la clave del trabajador.
class CumplimientoApi {
  CumplimientoApi({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        _base = '${baseUrl ?? AppEnvironment.development.apiBaseUrl}/cumplimiento';

  final http.Client _client;
  final String _base;

  Map<String, String> _cabeceras(String? token) => {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  Future<dynamic> _json(http.Response r) async {
    final cuerpo = r.body.isEmpty ? null : jsonDecode(utf8.decode(r.bodyBytes));
    if (r.statusCode >= 200 && r.statusCode < 300) return cuerpo;
    final m = cuerpo is Map ? cuerpo : const {};
    throw CumplimientoError(
      r.statusCode,
      (m['error'] ?? 'error').toString(),
      (m['mensaje'] ?? 'No se pudo completar la operación (${r.statusCode}).').toString(),
    );
  }

  Future<dynamic> get(String ruta, {String? token, Map<String, String>? query}) async {
    final uri = Uri.parse('$_base/$ruta').replace(queryParameters: query);
    return _json(await _client.get(uri, headers: _cabeceras(token)));
  }

  Future<dynamic> post(String ruta, Object? cuerpo, {String? token}) async {
    return _json(await _client.post(Uri.parse('$_base/$ruta'), headers: _cabeceras(token), body: jsonEncode(cuerpo ?? {})));
  }

  Future<Uint8List> pdf(String ruta, {required String token}) async {
    final r = await _client.get(Uri.parse('$_base/$ruta'), headers: _cabeceras(token));
    if (r.statusCode != 200) await _json(r);
    return r.bodyBytes;
  }

  // Sesiones ------------------------------------------------------------------

  /// Usuario de la empresa (prevencionista, supervisor, RR.HH., administrador).
  Future<({String token, Map<String, dynamic> actor})> ingresarEmpresa(String email, String password) async {
    final r = await post('auth/login', {'email': email, 'password': password}) as Map<String, dynamic>;
    return (token: r['token'] as String, actor: Map<String, dynamic>.from(r['actor'] as Map));
  }

  /// El propio trabajador, con su RUT y la clave que solo él conoce.
  Future<({String token, Map<String, dynamic> actor})> ingresarTrabajador({
    required String rutEmpresa,
    required String rut,
    required String clave,
  }) async {
    final r = await post('trabajador/login', {'rutEmpresa': rutEmpresa, 'rut': rut, 'clave': clave}) as Map<String, dynamic>;
    return (token: r['token'] as String, actor: Map<String, dynamic>.from(r['actor'] as Map));
  }

  Future<void> cerrarSesion(String token) async {
    await post('auth/logout', null, token: token);
  }

  // Trabajadores y consentimiento ----------------------------------------------

  Future<List<Map<String, dynamic>>> trabajadores(String token, {String? q}) async =>
      _lista(await get('trabajadores', token: token, query: q == null || q.isEmpty ? null : {'q': q}));

  Future<Map<String, dynamic>> miPerfil(String token) async =>
      Map<String, dynamic>.from(await get('trabajador/perfil', token: token) as Map);

  Future<Map<String, dynamic>> textoConsentimiento(String token) async =>
      Map<String, dynamic>.from(await get('consentimiento', token: token) as Map);

  Future<void> aceptarConsentimiento(String token, String clave) async {
    await post('consentimiento', {'clave': clave}, token: token);
  }

  // EPP -----------------------------------------------------------------------

  Future<List<Map<String, dynamic>>> catalogoEpp(String token) async => _lista(await get('epp/catalogo', token: token));

  Future<List<Map<String, dynamic>>> entregasEpp(String token, {String? trabajadorId, String? estado}) async => _lista(
        await get('epp/entregas', token: token, query: {
          if (trabajadorId != null) 'trabajadorId': trabajadorId,
          if (estado != null) 'estado': estado,
        }),
      );

  Future<Map<String, dynamic>> crearEntregaEpp(
    String token, {
    required String trabajadorId,
    required String obra,
    required DateTime fecha,
    required List<Map<String, dynamic>> items,
  }) async =>
      Map<String, dynamic>.from(await post('epp/entregas', {
        'trabajadorId': trabajadorId,
        'obra': obra,
        'fecha': fechaIso(fecha),
        'items': items,
      }, token: token) as Map);

  Future<ResultadoFirma> firmarEntregaEpp(String tokenTrabajador, String entregaId, String clave, {String? rechazoMotivo}) async =>
      _firma(await post('epp/entregas/$entregaId/responder', _respuesta(clave, rechazoMotivo), token: tokenTrabajador));

  Future<void> anularEntregaEpp(String token, String entregaId, String motivo) async {
    await post('epp/entregas/$entregaId/anular', {'motivo': motivo}, token: token);
  }

  Future<void> registrarDevolucionEpp(String token, String itemId, DateTime fecha, {String? observacion}) async {
    await post('epp/items/$itemId/devolucion', {'fecha': fechaIso(fecha), if (observacion != null && observacion.isNotEmpty) 'observacion': observacion}, token: token);
  }

  Future<Map<String, dynamic>> fichaEpp(String token, String trabajadorId) async =>
      Map<String, dynamic>.from(await get('epp/ficha/$trabajadorId', token: token) as Map);

  Future<Uint8List> fichaEppPdf(String token, String trabajadorId) => pdf('epp/ficha/$trabajadorId/pdf', token: token);

  // Charlas -------------------------------------------------------------------

  Future<List<Map<String, dynamic>>> charlas(String token) async => _lista(await get('charlas', token: token));

  Future<Map<String, dynamic>> crearCharla(
    String token, {
    required String tema,
    String? contenido,
    required String relator,
    required String lugar,
    required String obra,
    required DateTime fecha,
    required List<String> trabajadorIds,
  }) async =>
      Map<String, dynamic>.from(await post('charlas', {
        'tema': tema,
        if (contenido != null && contenido.isNotEmpty) 'contenido': contenido,
        'relator': relator,
        'modalidad': 'presencial',
        'lugar': lugar,
        'obra': obra,
        'fecha': fechaIso(fecha),
        'trabajadorIds': trabajadorIds,
      }, token: token) as Map);

  Future<ResultadoFirma> firmarCharla(String tokenTrabajador, String charlaId, String clave, {String? rechazoMotivo}) async =>
      _firma(await post('charlas/$charlaId/responder', _respuesta(clave, rechazoMotivo), token: tokenTrabajador));

  Future<void> anularCharla(String token, String charlaId, String motivo) async {
    await post('charlas/$charlaId/anular', {'motivo': motivo}, token: token);
  }

  // Documentos ----------------------------------------------------------------

  Future<Uint8List> documentoPdf(String token, String documentoId) => pdf('documentos/$documentoId', token: token);

  // Utilidades ----------------------------------------------------------------

  static String fechaIso(DateTime f) =>
      '${f.year.toString().padLeft(4, '0')}-${f.month.toString().padLeft(2, '0')}-${f.day.toString().padLeft(2, '0')}';

  Map<String, dynamic> _respuesta(String clave, String? rechazoMotivo) => {
        'clave': clave,
        'decision': rechazoMotivo == null ? 'firma' : 'rechazo',
        if (rechazoMotivo != null) 'motivo': rechazoMotivo,
      };

  ResultadoFirma _firma(dynamic r) {
    final m = r as Map;
    return ResultadoFirma(documentoId: m['documentoId'] as String, sha256: m['sha256'] as String);
  }

  List<Map<String, dynamic>> _lista(dynamic r) =>
      (r as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
}
