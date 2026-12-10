import 'package:flutter/material.dart';

import '../../core/config/demo_credenciales.dart';
import '../../core/marca/marca.dart';
import '../../core/marca/ui_marca.dart';
import '../data/calidad_session.dart';
import '../models/calidad_usuario_model.dart';
import 'calidad_page.dart';

class CalidadAccesoPage extends StatefulWidget {
  const CalidadAccesoPage({super.key});

  @override
  State<CalidadAccesoPage> createState() => _CalidadAccesoPageState();
}

class _CalidadAccesoPageState extends State<CalidadAccesoPage> {
  final CalidadSession _session = CalidadSession.instance;
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _pinController = TextEditingController();

  bool _pinVisible = false;

  @override
  void dispose() {
    _usernameController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  void _ingresar() {
    final error = _session.iniciarSesion(
      username: _usernameController.text,
      pin: _pinController.text,
    );

    if (error == null) {
      setState(() {});
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error)),
    );
  }

  void _rellenarDemo(UsuarioCalidad usuario) {
    setState(() {
      _usernameController.text = usuario.email;
      _pinController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _session,
      builder: (context, _) {
        if (_session.tieneSesion) {
          return const CalidadPage();
        }

        return AccesoModuloMarca(
          titulo: 'Calidad',
          subtitulo: 'Entra con tu correo o usuario interno y tu PIN.',
          icono: Icons.verified_outlined,
          textoBoton: 'Entrar a Calidad',
          alIngresar: _ingresar,
          campos: [
            TextField(
              controller: _usernameController,
              autocorrect: false,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: decoracionCampoMarca(
                hint: 'Correo o usuario',
                icono: Icons.person_outline_rounded,
              ),
            ),
            TextField(
              controller: _pinController,
              obscureText: !_pinVisible,
              keyboardType: TextInputType.number,
              onSubmitted: (_) => _ingresar(),
              decoration: decoracionCampoMarca(
                hint: 'PIN',
                icono: Icons.lock_outline_rounded,
                sufijo: IconButton(
                  onPressed: () => setState(() => _pinVisible = !_pinVisible),
                  icon: Icon(
                    _pinVisible
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: Marca.gris,
                  ),
                ),
              ),
            ),
          ],
          demo: [
            if (kDemoHabilitado)
              for (final usuario in _session.usuariosDemo)
                UsuarioDemoMarca(
                  nombre: usuario.nombre,
                  detalle: '${usuario.rol.etiqueta} · ${usuario.email}',
                  onTap: () => _rellenarDemo(usuario),
                ),
          ],
        );
      },
    );
  }
}
