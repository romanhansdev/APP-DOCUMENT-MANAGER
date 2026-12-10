import 'package:flutter/material.dart';

import '../core/config/demo_credenciales.dart';
import '../core/marca/marca.dart';
import '../data/app_session.dart';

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
      _passwordController.text = kDemoPin;
      _error = null;
    });
  }

  void _olvideClave() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Pide a tu administrador que restablezca tu clave.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Marca.navy,
      body: Stack(
        children: [
          const Positioned.fill(child: _FondoObra()),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - 28,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            if (Navigator.of(context).canPop())
                              Align(
                                alignment: Alignment.centerLeft,
                                child: IconButton(
                                  onPressed: () =>
                                      Navigator.of(context).maybePop(),
                                  icon: const Icon(Icons.arrow_back_ios_new),
                                  color: Colors.white,
                                  tooltip: 'Volver',
                                ),
                              )
                            else
                              const SizedBox(height: 24),
                            _buildEncabezado(),
                            Column(
                              children: [
                                _buildTarjeta(),
                                const SizedBox(height: 14),
                                TextButton.icon(
                                  onPressed: () => Navigator.of(context)
                                      .pushNamed('/mis_documentos'),
                                  style: TextButton.styleFrom(
                                    foregroundColor:
                                        Colors.white.withValues(alpha: 0.85),
                                  ),
                                  icon:
                                      const Icon(Icons.badge_outlined, size: 18),
                                  label: const Text(
                                    'Soy trabajador: firmar mis documentos',
                                    style: TextStyle(fontSize: 14),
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
        ],
      ),
    );
  }

  Widget _buildEncabezado() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 36),
      child: Column(
        children: [
          IconoMarca(size: 104),
          SizedBox(height: 20),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: NombreMarca(tamano: 26),
          ),
        ],
      ),
    );
  }

  Widget _buildTarjeta() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.97),
        borderRadius: BorderRadius.circular(34),
        boxShadow: const [
          BoxShadow(
            color: Color(0x4D0F182A),
            blurRadius: 50,
            offset: Offset(0, 20),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _usernameController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autocorrect: false,
            style: const TextStyle(fontSize: 17, color: Marca.tinta),
            decoration: _decoracion(
              hint: 'Correo',
              icon: Icons.person_outline_rounded,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _passwordController,
            obscureText: !_passwordVisible,
            onSubmitted: (_) => _ingresar(),
            style: const TextStyle(fontSize: 17, color: Marca.tinta),
            decoration: _decoracion(
              hint: 'Clave',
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
                  color: Marca.gris,
                ),
                tooltip: _passwordVisible ? 'Ocultar' : 'Mostrar',
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Marca.error,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            height: 54,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(17),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x4D1F2E4D),
                    blurRadius: 24,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: _ingresar,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Marca.navy,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(17),
                  ),
                ),
                child: const Text(
                  'Ingresar',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          TextButton(
            onPressed: _olvideClave,
            style: TextButton.styleFrom(foregroundColor: Marca.navy),
            child: const Text(
              '¿Olvidaste tu clave?',
              style: TextStyle(fontSize: 15),
            ),
          ),
          if (kDemoHabilitado)
            TextButton(
              onPressed: _rellenarDemoAdmin,
              style: TextButton.styleFrom(foregroundColor: Marca.naranja),
              child: const Text(
                'Usar cuenta demo',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
        ],
      ),
    );
  }

  InputDecoration _decoracion({
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    final borde = OutlineInputBorder(
      borderRadius: BorderRadius.circular(17),
      borderSide: BorderSide.none,
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Marca.gris, fontSize: 17),
      prefixIcon: Icon(icon, color: Marca.gris),
      suffixIcon: suffix,
      filled: true,
      fillColor: Marca.campo,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
      border: borde,
      enabledBorder: borde,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: const BorderSide(color: Marca.naranja, width: 1.5),
      ),
    );
  }
}

/// Fondo navy con brillo y siluetas finas de edificios y grúa.
class _FondoObra extends StatelessWidget {
  const _FondoObra();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment(-0.3, -1),
          end: Alignment(0.3, 1),
          colors: [Marca.navyClaro, Marca.navy, Marca.navyProfundo],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.75, -1),
                  radius: 0.9,
                  colors: [
                    Colors.white.withValues(alpha: 0.18),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-1, 1),
                  radius: 0.8,
                  colors: [
                    Marca.naranja.withValues(alpha: 0.22),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          const Positioned(
            left: 0,
            right: 0,
            top: 70,
            height: 300,
            child: CustomPaint(painter: _SiluetaPainter()),
          ),
        ],
      ),
    );
  }
}

class _SiluetaPainter extends CustomPainter {
  const _SiluetaPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // Dibujado en 390x300 y escalado al ancho disponible.
    // En pantallas anchas (computador) la silueta no crece más de 1,4 veces
    // y queda centrada.
    final escala = (size.width / 390).clamp(0.5, 1.4);
    canvas.save();
    canvas.translate(
      (size.width - 390 * escala) / 2,
      size.height - 300 * escala,
    );
    canvas.scale(escala);
    final p = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2 / escala;

    final edificios = Path()
      ..moveTo(-10, 300)
      ..lineTo(-10, 210)
      ..lineTo(60, 210)
      ..lineTo(60, 300)
      ..moveTo(60, 210)
      ..lineTo(60, 150)
      ..lineTo(140, 150)
      ..lineTo(140, 300)
      ..moveTo(140, 300)
      ..lineTo(140, 120)
      ..lineTo(200, 120)
      ..lineTo(200, 300)
      ..moveTo(200, 300)
      ..lineTo(200, 190)
      ..lineTo(290, 190)
      ..lineTo(290, 300)
      ..moveTo(290, 300)
      ..lineTo(290, 140)
      ..lineTo(360, 140)
      ..lineTo(360, 300)
      ..moveTo(360, 300)
      ..lineTo(360, 200)
      ..lineTo(400, 200);
    canvas.drawPath(edificios, p);

    final grua = Path()
      ..moveTo(170, 120)
      ..lineTo(170, 20)
      ..moveTo(60, 34)
      ..lineTo(230, 34)
      ..moveTo(170, 20)
      ..lineTo(70, 34)
      ..moveTo(170, 20)
      ..lineTo(230, 34)
      ..moveTo(84, 34)
      ..lineTo(84, 74);
    canvas.drawPath(grua, p);

    final ventanas = Path();
    for (final y in [160.0, 190.0, 220.0, 250.0]) {
      ventanas
        ..moveTo(150, y)
        ..lineTo(180, y);
    }
    for (final y in [180.0, 210.0, 240.0]) {
      ventanas
        ..moveTo(80, y)
        ..lineTo(120, y);
    }
    for (final y in [170.0, 200.0, 230.0]) {
      ventanas
        ..moveTo(310, y)
        ..lineTo(340, y);
    }
    canvas.drawPath(ventanas, p);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
