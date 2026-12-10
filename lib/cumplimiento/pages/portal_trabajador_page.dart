import 'package:flutter/material.dart';

import '../cumplimiento_api.dart';
import '../widgets/dialogos.dart';

/// Portal del trabajador en su propio teléfono: acepta (o no) el anexo de firma electrónica
/// y firma sus entregas de EPP y charlas con su clave. Cada firma le llega a su correo personal.
class PortalTrabajadorPage extends StatefulWidget {
  const PortalTrabajadorPage({super.key});

  @override
  State<PortalTrabajadorPage> createState() => _PortalTrabajadorPageState();
}

class _PortalTrabajadorPageState extends State<PortalTrabajadorPage> {
  final _api = CumplimientoApi();
  final _rutEmpresa = TextEditingController();
  final _rut = TextEditingController();
  final _clave = TextEditingController();

  String? _token;
  Map<String, dynamic>? _perfil;
  List<Map<String, dynamic>> _entregas = const [];
  List<Map<String, dynamic>> _charlas = const [];
  bool _cargando = false;
  String? _error;

  @override
  void dispose() {
    final t = _token;
    if (t != null) _api.cerrarSesion(t).catchError((_) {});
    _rutEmpresa.dispose();
    _rut.dispose();
    _clave.dispose();
    super.dispose();
  }

  Future<void> _ingresar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final s = await _api.ingresarTrabajador(rutEmpresa: _rutEmpresa.text.trim(), rut: _rut.text.trim(), clave: _clave.text);
      _token = s.token;
      await _cargar();
    } on CumplimientoError catch (e) {
      setState(() => _error = e.mensaje);
    } catch (_) {
      setState(() => _error = 'No hay conexión con el servidor.');
    } finally {
      _clave.clear();
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _cargar() async {
    final t = _token!;
    final perfil = await _api.miPerfil(t);
    final entregas = await _api.entregasEpp(t, estado: 'pendiente');
    final charlas = await _api.charlas(t);
    final miId = perfil['id'];
    if (!mounted) return;
    setState(() {
      _perfil = perfil;
      _entregas = entregas.where((e) => e['anulada_en'] == null).toList();
      _charlas = charlas.where((c) {
        if (c['anulada_en'] != null) return false;
        final detalle = (c['detalle'] as List?) ?? const [];
        return detalle.any((d) => d is Map && d['trabajador_id'] == miId && d['estado'] == 'pendiente');
      }).toList();
    });
  }

  Future<String?> _pedirClave(String titulo, String detalle) {
    final ctrl = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(titulo),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(detalle),
            const SizedBox(height: 12),
            TextField(controller: ctrl, obscureText: true, autofocus: true, decoration: const InputDecoration(labelText: 'Tu clave personal')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, ctrl.text), child: const Text('Firmar')),
        ],
      ),
    ).whenComplete(ctrl.dispose);
  }

  Future<void> _accion(Future<void> Function() f, String ok) async {
    try {
      await f();
      if (mounted) avisar(context, ok);
      await _cargar();
    } on CumplimientoError catch (e) {
      if (mounted) avisar(context, e.mensaje);
    } catch (_) {
      if (mounted) avisar(context, 'No hay conexión con el servidor.');
    }
  }

  Future<void> _consentir() async {
    final t = _token!;
    final texto = await _api.textoConsentimiento(t);
    if (!mounted) return;
    final clave = await _pedirClave('Anexo de firma electrónica', (texto['texto'] ?? '').toString());
    if (clave == null || clave.isEmpty) return;
    await _accion(() => _api.aceptarConsentimiento(t, clave), 'Aceptaste firmar con tu clave. Te enviamos copia a tu correo.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mis documentos')),
      body: _token == null ? _login() : _panel(),
    );
  }

  Widget _login() => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text('Ingresa con tu RUT y tu clave', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          const Text('Tu clave la creaste con el enlace que te llegó a tu correo personal. Nadie de la empresa la conoce.'),
          const SizedBox(height: 16),
          TextField(controller: _rutEmpresa, decoration: const InputDecoration(labelText: 'RUT de la empresa')),
          const SizedBox(height: 10),
          TextField(controller: _rut, decoration: const InputDecoration(labelText: 'Tu RUT')),
          const SizedBox(height: 10),
          TextField(controller: _clave, obscureText: true, decoration: const InputDecoration(labelText: 'Clave'), onSubmitted: (_) => _ingresar()),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
          const SizedBox(height: 16),
          FilledButton(onPressed: _cargando ? null : _ingresar, style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)), child: const Text('Ingresar')),
        ],
      );

  Widget _panel() {
    final p = _perfil ?? const {};
    final electronica = p['consentimiento'] == 'electronica';
    final t = _token!;
    return RefreshIndicator(
      onRefresh: _cargar,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Hola, ${p['nombre'] ?? ''}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: Icon(electronica ? Icons.verified_user_outlined : Icons.description_outlined),
              title: Text(electronica ? 'Firmas con tu clave' : 'Firmas en papel'),
              subtitle: Text(electronica
                  ? 'Aceptaste el anexo de firma electrónica. Puedes revocarlo cuando quieras.'
                  : 'Si quieres firmar desde tu teléfono, acepta el anexo. Si no, sigues firmando en papel.'),
              trailing: electronica ? null : FilledButton(onPressed: _consentir, child: const Text('Aceptar')),
            ),
          ),
          const SizedBox(height: 12),
          const Text('Por firmar', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          if (_entregas.isEmpty && _charlas.isEmpty) const Padding(padding: EdgeInsets.all(16), child: Text('No tienes documentos pendientes.')),
          for (final e in _entregas)
            Card(
              child: ListTile(
                leading: const Icon(Icons.inventory_2_outlined),
                title: Text('Entrega de EPP ${e['folio']}'),
                subtitle: Text(((e['items'] as List?) ?? const []).map((i) => '${(i as Map)['descripcion']} × ${i['cantidad']}').join(', ')),
                trailing: FilledButton(
                  onPressed: () async {
                    final clave = await _pedirClave('Firmar ${e['folio']}', 'Confirmo que recibí estos elementos de protección personal.');
                    if (clave == null || clave.isEmpty) return;
                    await _accion(() => _api.firmarEntregaEpp(t, e['id'].toString(), clave), 'Firmado. Te llegó copia al correo.');
                  },
                  child: const Text('Firmar'),
                ),
              ),
            ),
          for (final c in _charlas)
            Card(
              child: ListTile(
                leading: const Icon(Icons.groups_outlined),
                title: Text('Charla ${c['folio']}: ${c['tema']}'),
                subtitle: Text('${c['obra']} · ${c['fecha']}'),
                trailing: FilledButton(
                  onPressed: () async {
                    final clave = await _pedirClave('Firmar asistencia', 'Confirmo que asistí a la charla "${c['tema']}".');
                    if (clave == null || clave.isEmpty) return;
                    await _accion(() => _api.firmarCharla(t, c['id'].toString(), clave), 'Asistencia firmada. Te llegó copia al correo.');
                  },
                  child: const Text('Firmar'),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
