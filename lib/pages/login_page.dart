import 'package:flutter/material.dart';

import '../data/app_session.dart';

const Color _loginBg = Color(0xFFF5F1E8);
const Color _loginBgSoft = Color(0xFFEEE7D9);
const Color _loginBgLight = Color(0xFFFBF8F2);
const Color _loginInk = Color(0xFF302419);
const Color _loginMuted = Color(0xFF7B7065);
const Color _loginLine = Color(0xFFD7CDBE);
const Color _loginHeroStart = Color(0xFF2E2218);
const Color _loginHeroMid = Color(0xFF564537);
const Color _loginHeroEnd = Color(0xFF8B7A6A);
const Color _loginAccent = Color(0xFF4D6A7A);
const Color _loginAccentSoft = Color(0xFFE8F0F3);

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _passwordVisible = false;
  String? _error;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _ingresar() {
    final error = AppSession.instance.iniciarSesion(
      email: _usernameController.text,
      password: _passwordController.text,
    );
    if (error != null) {
      setState(() {
        _error = error;
      });
      return;
    }
    Navigator.pushReplacementNamed(context, '/home');
  }

  void _rellenarDemoAdmin() {
    setState(() {
      _usernameController.text = 'camila@lossauces.cl';
      _passwordController.text = 'demo1234';
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _loginBg,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              _loginBgSoft,
              _loginBg,
              _loginBgLight,
            ],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 920;
              final horizontalPadding = compact ? 20.0 : 36.0;

              return SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  20,
                  horizontalPadding,
                  28,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - 48,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1220),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildTopRow(context),
                          const SizedBox(height: 20),
                          if (compact) ...[
                            _buildHeroCard(compact: true),
                            const SizedBox(height: 22),
                            _buildLoginCard(compact: true),
                          ] else
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  flex: 6,
                                  child: _buildHeroCard(compact: false),
                                ),
                                const SizedBox(width: 28),
                                Expanded(
                                  flex: 5,
                                  child: Align(
                                    alignment: Alignment.center,
                                    child: _buildLoginCard(compact: false),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildTopRow(BuildContext context) {
    return Row(
      children: [
        if (Navigator.of(context).canPop())
          Container(
            width: 46,
            height: 46,
            margin: const EdgeInsets.only(right: 14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.68),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _loginLine),
            ),
            child: IconButton(
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_back_rounded),
              color: _loginInk,
              tooltip: 'Volver',
            ),
          ),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Document Manager',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: _loginInk,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Acceso central a recursos humanos, calidad y prevencion.',
                style: TextStyle(
                  fontSize: 13.5,
                  color: _loginMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHeroCard({required bool compact}) {
    return Container(
      constraints: BoxConstraints(
        minHeight: compact ? 0 : 540,
      ),
      padding: EdgeInsets.all(compact ? 24 : 34),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(34),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _loginHeroStart,
            _loginHeroMid,
            _loginHeroEnd,
          ],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 30,
            offset: Offset(0, 20),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: -26,
            right: -18,
            child: Container(
              width: compact ? 110 : 180,
              height: compact ? 110 : 180,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.06),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            bottom: -34,
            right: compact ? 12 : 36,
            child: Container(
              width: compact ? 82 : 120,
              height: compact ? 82 : 120,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'Plataforma documental',
                  style: TextStyle(
                    color: Color(0xFFF6EEE5),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                compact
                    ? 'Inicia sesion y entra a una vista mas clara del proyecto.'
                    : 'Gestiona personas, avances y control documental desde una entrada mas limpia y profesional.',
                style: TextStyle(
                  fontSize: compact ? 30 : 38,
                  height: 1.08,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Una sola puerta para RR.HH, calidad y prevencion, con mejor orden visual y una experiencia preparada para crecer a web y movil.',
                style: TextStyle(
                  fontSize: 14.5,
                  height: 1.55,
                  color: Color(0xFFF0E7DD),
                ),
              ),
              const SizedBox(height: 22),
              const Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _LoginMetric(
                    value: '3',
                    label: 'areas conectadas',
                  ),
                  _LoginMetric(
                    value: '1',
                    label: 'acceso central',
                  ),
                  _LoginMetric(
                    value: '24/7',
                    label: 'disponibilidad',
                  ),
                ],
              ),
              SizedBox(height: compact ? 26 : 92),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                ),
                child: const Row(
                  children: [
                    _HeroPillIcon(icon: Icons.badge_outlined),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Accede a trabajadores, observaciones y seguimiento operativo desde una misma cuenta.',
                        style: TextStyle(
                          color: Color(0xFFF8F2EB),
                          fontSize: 13.5,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLoginCard({required bool compact}) {
    return Container(
      constraints: BoxConstraints(
        maxWidth: compact ? double.infinity : 480,
      ),
      padding: EdgeInsets.all(compact ? 22 : 30),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: _loginLine),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 24,
            offset: Offset(0, 16),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: _loginAccentSoft,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(
              Icons.lock_person_outlined,
              color: _loginAccent,
              size: 30,
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Bienvenido de nuevo',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: _loginInk,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Ingresa con tu usuario para continuar al panel principal.',
            style: TextStyle(
              fontSize: 14,
              height: 1.5,
              color: _loginMuted,
            ),
          ),
          const SizedBox(height: 24),
          _buildFieldLabel('Correo'),
          const SizedBox(height: 10),
          TextField(
            controller: _usernameController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: _buildInputDecoration(
              hint: 'Ej: camila@lossauces.cl',
              icon: Icons.mail_outline_rounded,
            ),
          ),
          const SizedBox(height: 18),
          _buildFieldLabel('Contrasena'),
          const SizedBox(height: 10),
          TextField(
            controller: _passwordController,
            obscureText: !_passwordVisible,
            onSubmitted: (_) => _ingresar(),
            decoration: _buildInputDecoration(
              hint: 'Ingresa tu contrasena',
              icon: Icons.lock_outline_rounded,
              suffix: IconButton(
                onPressed: () {
                  setState(() {
                    _passwordVisible = !_passwordVisible;
                  });
                },
                icon: Icon(
                  _passwordVisible
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: _loginMuted,
                ),
                tooltip: _passwordVisible ? 'Ocultar' : 'Mostrar',
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: const TextStyle(
                color: Color(0xFFB83A3A),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: InkWell(
                    onTap: _rellenarDemoAdmin,
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: _loginAccentSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'Demo: camila@lossauces.cl / demo1234',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _loginAccent,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: () {},
                style: TextButton.styleFrom(
                  foregroundColor: _loginAccent,
                ),
                child: const Text('Necesitas ayuda?'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _ingresar,
              style: ElevatedButton.styleFrom(
                backgroundColor: _loginInk,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 58),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.login_rounded, size: 20),
                  SizedBox(width: 10),
                  Text(
                    'Ingresar',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Center(
            child: Text(
              'Tu informacion de acceso puede quedar ligada despues a una base centralizada.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.5,
                color: _loginMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFieldLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: _loginInk,
      ),
    );
  }

  InputDecoration _buildInputDecoration({
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: _loginMuted),
      prefixIcon: Icon(icon, color: _loginAccent),
      suffixIcon: suffix,
      filled: true,
      fillColor: const Color(0xFFFDFBF7),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 18,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: _loginLine),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: _loginLine),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(
          color: _loginAccent,
          width: 1.3,
        ),
      ),
    );
  }
}

class _LoginMetric extends StatelessWidget {
  const _LoginMetric({
    required this.value,
    required this.label,
  });

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.12),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFFF0E7DD),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroPillIcon extends StatelessWidget {
  const _HeroPillIcon({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(
        icon,
        color: const Color(0xFFF8F2EB),
      ),
    );
  }
}
