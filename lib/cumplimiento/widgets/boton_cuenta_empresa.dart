import 'package:flutter/material.dart';

import '../cumplimiento_sesion.dart';
import 'requiere_sesion_empresa.dart';

/// Ingreso a un módulo con la cuenta de la empresa (servidor). Pide correo y
/// contraseña si no hay sesión, y luego entra con el rol que asignó el administrador.
class BotonCuentaEmpresa extends StatefulWidget {
  const BotonCuentaEmpresa({
    super.key,
    required this.modulo,
    required this.ingresar,
  });

  final String modulo;

  /// Devuelve un mensaje de error, o null si entró.
  final String? Function() ingresar;

  @override
  State<BotonCuentaEmpresa> createState() => _BotonCuentaEmpresaState();
}

class _BotonCuentaEmpresaState extends State<BotonCuentaEmpresa> {
  bool _cargando = false;

  Future<void> _entrar() async {
    setState(() => _cargando = true);
    try {
      if (!await asegurarSesionEmpresa(context)) return;
      await CumplimientoSesion.instance.cargarModulos();
      final error = widget.ingresar();
      if (error != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('No se pudo ingresar: $e')));
      }
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: _cargando ? null : _entrar,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(double.infinity, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      icon: _cargando
          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
          : const Icon(Icons.apartment_outlined),
      label: const Text('Ingresar con la cuenta de la empresa'),
    );
  }
}
