import 'package:flutter/material.dart';

import '../cumplimiento_api.dart';
import '../cumplimiento_sesion.dart';

/// Muestra el ingreso con la cuenta de la empresa (servidor) antes de un contenido que lo necesita.
class RequiereSesionEmpresa extends StatelessWidget {
  const RequiereSesionEmpresa({super.key, required this.builder});

  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    final sesion = CumplimientoSesion.instance;
    return ListenableBuilder(
      listenable: sesion,
      builder: (context, _) => sesion.activa ? builder(context) : const _IngresoEmpresa(),
    );
  }
}

class _IngresoEmpresa extends StatefulWidget {
  const _IngresoEmpresa();

  @override
  State<_IngresoEmpresa> createState() => _IngresoEmpresaState();
}

class _IngresoEmpresaState extends State<_IngresoEmpresa> {
  final _rutEmpresa = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _enviando = false;
  String? _error;

  @override
  void dispose() {
    _rutEmpresa.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _ingresar() async {
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      await CumplimientoSesion.instance.ingresar(email: _email.text, password: _password.text, rutEmpresa: _rutEmpresa.text);
    } on CumplimientoError catch (e) {
      setState(() => _error = e.mensaje);
    } catch (_) {
      setState(() => _error = 'No hay conexión con el servidor.');
    } finally {
      _password.clear();
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(24),
          children: [
            const Text('Ingresa con la cuenta de la empresa', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            const Text('Las entregas de EPP y las charlas firmadas quedan en el servidor, selladas y auditadas.'),
            const SizedBox(height: 16),
            TextField(controller: _rutEmpresa, decoration: const InputDecoration(labelText: 'RUT de la empresa')),
            const SizedBox(height: 10),
            TextField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Correo')),
            const SizedBox(height: 10),
            TextField(controller: _password, obscureText: true, decoration: const InputDecoration(labelText: 'Contraseña'), onSubmitted: (_) => _ingresar()),
            if (_error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _enviando ? null : _ingresar,
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
              child: _enviando ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Ingresar'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Abre el ingreso de la empresa si hace falta. Devuelve true cuando hay sesión.
Future<bool> asegurarSesionEmpresa(BuildContext context) async {
  final sesion = CumplimientoSesion.instance;
  if (sesion.activa) return true;
  await Navigator.push<void>(
    context,
    MaterialPageRoute(
      builder: (context) => Scaffold(
        appBar: AppBar(title: const Text('Cuenta de la empresa')),
        body: RequiereSesionEmpresa(
          builder: (context) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (Navigator.of(context).canPop()) Navigator.of(context).pop();
            });
            return const Center(child: CircularProgressIndicator());
          },
        ),
      ),
    ),
  );
  return sesion.activa;
}
