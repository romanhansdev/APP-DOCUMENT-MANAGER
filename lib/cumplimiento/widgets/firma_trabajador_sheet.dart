import 'package:flutter/material.dart';

import '../cumplimiento_api.dart';
import '../cumplimiento_sesion.dart';

/// Firma del propio trabajador con su clave personal (Dictamen 789/15 y Ord. 654).
///
/// Reemplaza la firma dibujada en el teléfono del supervisor: el supervisor entrega el
/// teléfono, el trabajador escribe su RUT y su clave, y el servidor valida, sella el PDF con
/// SHA-256 y le envía copia a su correo personal. La app no guarda la clave.
Future<ResultadoFirma?> pedirFirmaTrabajador(
  BuildContext context, {
  required String titulo,
  required String detalle,
  String? rutTrabajador,
  required Future<ResultadoFirma> Function(String tokenTrabajador, String clave) firmar,
}) {
  return showModalBottomSheet<ResultadoFirma>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (_) => _FirmaTrabajadorSheet(titulo: titulo, detalle: detalle, rutTrabajador: rutTrabajador, firmar: firmar),
  );
}

class _FirmaTrabajadorSheet extends StatefulWidget {
  const _FirmaTrabajadorSheet({required this.titulo, required this.detalle, this.rutTrabajador, required this.firmar});

  final String titulo;
  final String detalle;
  final String? rutTrabajador;
  final Future<ResultadoFirma> Function(String tokenTrabajador, String clave) firmar;

  @override
  State<_FirmaTrabajadorSheet> createState() => _FirmaTrabajadorSheetState();
}

class _FirmaTrabajadorSheetState extends State<_FirmaTrabajadorSheet> {
  late final TextEditingController _rut = TextEditingController(text: widget.rutTrabajador ?? '');
  final TextEditingController _clave = TextEditingController();
  bool _enviando = false;
  bool _confirmo = false;
  String? _error;

  @override
  void dispose() {
    _rut.dispose();
    _clave.clear();
    _clave.dispose();
    super.dispose();
  }

  Future<void> _firmar() async {
    final sesion = CumplimientoSesion.instance;
    final rutEmpresa = sesion.rutEmpresa;
    if (rutEmpresa == null) {
      setState(() => _error = 'Primero ingresa con la cuenta de la empresa.');
      return;
    }
    if (_rut.text.trim().isEmpty || _clave.text.isEmpty) {
      setState(() => _error = 'Ingresa tu RUT y tu clave.');
      return;
    }
    setState(() {
      _enviando = true;
      _error = null;
    });
    String? tokenTrabajador;
    try {
      final s = await sesion.api.ingresarTrabajador(rutEmpresa: rutEmpresa, rut: _rut.text.trim(), clave: _clave.text);
      tokenTrabajador = s.token;
      final r = await widget.firmar(s.token, _clave.text);
      if (!mounted) return;
      Navigator.pop(context, r);
    } on CumplimientoError catch (e) {
      setState(() => _error = e.mensaje);
    } catch (_) {
      setState(() => _error = 'No hay conexión con el servidor. Intenta de nuevo.');
    } finally {
      _clave.clear();
      if (tokenTrabajador != null) {
        sesion.api.cerrarSesion(tokenTrabajador).catchError((_) {});
      }
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(22, 0, 22, 22 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.titulo, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(widget.detalle, style: TextStyle(color: esquema.onSurfaceVariant, height: 1.4)),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: esquema.primaryContainer.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(14)),
            child: const Text(
              'Entrega el teléfono al trabajador. Solo él conoce su clave: nadie de la empresa puede firmar por él.',
              style: TextStyle(height: 1.35),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _rut,
            enabled: !_enviando,
            decoration: const InputDecoration(labelText: 'RUT del trabajador', prefixIcon: Icon(Icons.badge_outlined)),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _clave,
            enabled: !_enviando,
            obscureText: true,
            enableSuggestions: false,
            autocorrect: false,
            keyboardType: TextInputType.visiblePassword,
            decoration: const InputDecoration(labelText: 'Clave personal', prefixIcon: Icon(Icons.lock_outline)),
            onSubmitted: (_) => _confirmo ? _firmar() : null,
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _confirmo,
            onChanged: _enviando ? null : (v) => setState(() => _confirmo = v ?? false),
            title: const Text('Leí el documento y confirmo con mi clave'),
            controlAffinity: ListTileControlAffinity.leading,
          ),
          if (_error != null) ...[
            Text(_error!, style: TextStyle(color: esquema.error)),
            const SizedBox(height: 8),
          ],
          FilledButton.icon(
            onPressed: _enviando || !_confirmo ? null : _firmar,
            icon: _enviando
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.verified_outlined),
            label: const Text('Firmar con mi clave'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          ),
          const SizedBox(height: 6),
          Text(
            'Se guarda un PDF sellado con huella SHA-256 y te llega una copia a tu correo personal.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: esquema.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
