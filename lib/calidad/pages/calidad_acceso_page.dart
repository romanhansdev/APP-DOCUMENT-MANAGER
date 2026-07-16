import 'package:flutter/material.dart';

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
      _pinController.text = usuario.pin;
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

        return Scaffold(
          backgroundColor: const Color(0xFFF4F7FB),
          appBar: AppBar(
            title: const Text('Acceso Calidad'),
            backgroundColor: Colors.white,
            foregroundColor: const Color(0xFF274055),
            elevation: 0,
          ),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFFEEF5FB),
                      Color(0xFFD9E9F6),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ingreso por rol de calidad',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF22313F),
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Si entras directo al módulo, usa correo o usuario interno más PIN. Desde el login principal se entra con correo y clave global.',
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.45,
                        color: Color(0xFF66788A),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFE1EAF2)),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF274055).withValues(alpha: 0.05),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Panel de login',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF22313F),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _usernameController,
                      decoration: _inputDecoration(
                        label: 'Correo o usuario',
                        icon: Icons.mail_outline_rounded,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _pinController,
                      obscureText: !_pinVisible,
                      keyboardType: TextInputType.number,
                      decoration: _inputDecoration(
                        label: 'PIN',
                        icon: Icons.lock_outline_rounded,
                        suffix: IconButton(
                          onPressed: () {
                            setState(() {
                              _pinVisible = !_pinVisible;
                            });
                          },
                          icon: Icon(
                            _pinVisible
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    ElevatedButton.icon(
                      onPressed: _ingresar,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2B5876),
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      icon: const Icon(Icons.login_rounded),
                      label: const Text('Entrar a Calidad'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFE1EAF2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Usuarios demo',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF22313F),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Toca un perfil para autocompletar el login de demo.',
                      style: TextStyle(
                        color: Color(0xFF66788A),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 14),
                    ..._session.usuariosDemo.map(
                      (usuario) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _UsuarioDemoCard(
                          usuario: usuario,
                          onTap: () => _rellenarDemo(usuario),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: const Color(0xFF2B5876)),
      suffixIcon: suffix,
      filled: true,
      fillColor: const Color(0xFFF9FBFD),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xFFD9E6F0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xFFD9E6F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xFF2B5876), width: 1.4),
      ),
    );
  }
}

class _UsuarioDemoCard extends StatelessWidget {
  const _UsuarioDemoCard({
    required this.usuario,
    required this.onTap,
  });

  final UsuarioCalidad usuario;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFF7FAFD),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE1EAF2)),
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: const Color(0xFFEAF3FA),
              foregroundColor: const Color(0xFF2B5876),
              child: Text(usuario.nombre.isEmpty ? '?' : usuario.nombre[0]),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    usuario.nombre,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF22313F),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${usuario.rol.etiqueta} · ${usuario.email} / PIN ${usuario.pin}',
                    style: const TextStyle(
                      color: Color(0xFF66788A),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 16,
              color: Color(0xFF90A5B7),
            ),
          ],
        ),
      ),
    );
  }
}
