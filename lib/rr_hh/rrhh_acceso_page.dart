import 'package:flutter/material.dart';

import '../core/config/demo_credenciales.dart';
import '../core/marca/marca.dart';
import '../core/marca/ui_marca.dart';
import 'data/rrhh_session.dart';
import 'rrhh_menu_page.dart';

class RrhhAccesoPage extends StatefulWidget {
  const RrhhAccesoPage({super.key});

  @override
  State<RrhhAccesoPage> createState() => _RrhhAccesoPageState();
}

class _RrhhAccesoPageState extends State<RrhhAccesoPage> {
  final RrhhSession _session = RrhhSession.instance;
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

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _session,
      builder: (context, _) {
        if (_session.tieneSesion) {
          return const RRHHMenuPage();
        }

        return AccesoModuloMarca(
          titulo: 'Recursos Humanos',
          subtitulo:
              'Administradores y supervisores de obra, cada uno con sus permisos.',
          icono: Icons.groups_rounded,
          textoBoton: 'Entrar a RR.HH.',
          alIngresar: _ingresar,
          campos: [
            TextField(
              controller: _usernameController,
              autocorrect: false,
              textInputAction: TextInputAction.next,
              decoration: decoracionCampoMarca(
                hint: 'Usuario',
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
                  detalle: '${usuario.rol.etiqueta} · ${usuario.username}',
                  onTap: () => _session.seleccionarUsuario(usuario),
                ),
          ],
        );
      },
    );
  }
}
