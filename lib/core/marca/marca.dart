import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Colores de marca (logo 04: navy + naranja).
class Marca {
  Marca._();

  static const Color navy = Color(0xFF1F2E4D);
  static const Color navyClaro = Color(0xFF3A4D78);
  static const Color navyProfundo = Color(0xFF15203A);
  static const Color naranja = Color(0xFFF07A1A);
  static const Color fondo = Color(0xFFF3F4F9);
  static const Color tinta = Color(0xFF1B1D2E);
  static const Color gris = Color(0xFF8A8FA3);
  static const Color linea = Color(0xFFE1E4EE);
  static const Color campo = Color(0x1A767680);
  static const Color error = Color(0xFFD64545);
}

/// Símbolo del logo oficial: hojas-edificio, bloque naranja y pluma.
/// [size] es el alto; el ancho sigue la proporción del logo.
class SimboloMarca extends StatelessWidget {
  const SimboloMarca({
    super.key,
    this.size = 64,
    this.tinta = Marca.navy,
    this.acento = Marca.naranja,
    this.relleno = Colors.white,
  });

  final double size;
  final Color tinta;
  final Color acento;
  final Color relleno;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size * _SimboloPainter.ancho / _SimboloPainter.alto,
      height: size,
      child: CustomPaint(
        painter: _SimboloPainter(tinta: tinta, acento: acento, relleno: relleno),
      ),
    );
  }
}

/// Ícono de app: cuadrado redondeado blanco con el símbolo.
class IconoMarca extends StatelessWidget {
  const IconoMarca({super.key, this.size = 96, this.sombra = true});

  final double size;
  final bool sombra;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(size * 0.25),
        boxShadow: sombra
            ? const [
                BoxShadow(
                  color: Color(0x5A0F182A),
                  blurRadius: 40,
                  offset: Offset(0, 18),
                ),
              ]
            : null,
      ),
      alignment: Alignment.center,
      child: SimboloMarca(size: size * 0.78),
    );
  }
}

/// Nombre de la marca: DOCUMENT MANAGER + SITE & COMPLIANCE.
class NombreMarca extends StatelessWidget {
  const NombreMarca({
    super.key,
    this.color = Colors.white,
    this.acento = Marca.naranja,
    this.tamano = 26,
    this.alineacion = CrossAxisAlignment.center,
  });

  final Color color;
  final Color acento;
  final double tamano;
  final CrossAxisAlignment alineacion;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: alineacion,
      children: [
        Text(
          'DOCUMENT MANAGER',
          style: TextStyle(
            color: color,
            fontSize: tamano,
            fontWeight: FontWeight.w800,
            letterSpacing: tamano * 0.01,
            height: 1.05,
          ),
        ),
        SizedBox(height: tamano * 0.22),
        Text(
          'SITE & COMPLIANCE',
          style: TextStyle(
            color: acento,
            fontSize: tamano * 0.56,
            fontWeight: FontWeight.w500,
            letterSpacing: tamano * 0.03,
          ),
        ),
      ],
    );
  }
}

/// Logo horizontal: símbolo + nombre.
class LogoMarca extends StatelessWidget {
  const LogoMarca({
    super.key,
    this.alto = 48,
    this.claro = false,
  });

  final double alto;

  /// true para fondos oscuros (texto blanco, símbolo blanco).
  final bool claro;

  @override
  Widget build(BuildContext context) {
    final tinta = claro ? Colors.white : Marca.navy;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SimboloMarca(
          size: alto,
          tinta: tinta,
          relleno: claro ? Marca.navy : Colors.white,
        ),
        SizedBox(width: alto * 0.25),
        NombreMarca(
          color: tinta,
          tamano: alto * 0.36,
          alineacion: CrossAxisAlignment.start,
        ),
      ],
    );
  }
}

class _SimboloPainter extends CustomPainter {
  _SimboloPainter({
    required this.tinta,
    required this.acento,
    required this.relleno,
  });

  final Color tinta;
  final Color acento;
  final Color relleno;

  // Trazado en la grilla del logo oficial (caja 290,196 de 440x464).
  static const double ancho = 440;
  static const double alto = 464;

  static Path _poli(List<double> xy, {bool cerrar = true}) {
    final path = Path()..moveTo(xy[0], xy[1]);
    for (var i = 2; i < xy.length; i += 2) {
      path.lineTo(xy[i], xy[i + 1]);
    }
    if (cerrar) path.close();
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final escala = math.min(size.width / ancho, size.height / alto);
    canvas.save();
    canvas.translate(
      (size.width - ancho * escala) / 2,
      (size.height - alto * escala) / 2,
    );
    canvas.scale(escala);
    canvas.translate(-290, -196);

    final trazo = Paint()
      ..color = tinta
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final fondo = Paint()..color = relleno;
    final naranja = Paint()..color = acento;

    void figura(Path path, Paint relleno) {
      canvas.drawPath(path, relleno);
      canvas.drawPath(path, trazo);
    }

    // Torre trasera.
    figura(_poli([471, 647, 471, 244, 620, 316, 620, 647]), fondo);
    // Bloque naranja.
    figura(_poli([574, 436, 668, 481, 668, 647, 574, 647]), naranja);
    // Hoja del medio: relleno, esquina naranja, borde y doblez.
    final media = _poli([404, 647, 404, 383, 525, 336, 574, 386, 574, 647]);
    canvas.drawPath(media, fondo);
    canvas.drawPath(_poli([528, 335, 528, 392, 578, 392]), naranja);
    canvas.drawPath(media, trazo);
    canvas.drawPath(_poli([525, 336, 525, 395, 574, 395], cerrar: false), trazo);
    // Hoja delantera.
    final delantera = _poli([355, 647, 355, 476, 477, 426, 527, 478, 527, 647]);
    canvas.drawPath(delantera, fondo);
    canvas.drawPath(_poli([480, 425, 480, 481, 531, 481]), naranja);
    canvas.drawPath(delantera, trazo);
    canvas.drawPath(_poli([477, 426, 477, 484, 527, 484], cerrar: false), trazo);

    // Renglones naranjos.
    final renglon = Paint()
      ..color = acento
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9;
    canvas.drawLine(const Offset(387, 546), const Offset(496, 515), renglon);
    canvas.drawLine(const Offset(387, 575), const Offset(496, 544), renglon);
    canvas.drawLine(const Offset(387, 604), const Offset(455, 585), renglon);

    // Pluma de firma.
    canvas.drawLine(const Offset(580, 208), const Offset(580, 252), trazo);
    figura(_poli([566, 246, 594, 259, 594, 323, 580, 350, 566, 323]), fondo);
    canvas.drawLine(
      const Offset(566, 271),
      const Offset(594, 283),
      Paint()
        ..color = tinta
        ..strokeWidth = 8,
    );

    // Base.
    canvas.drawLine(const Offset(312, 647), const Offset(710, 647), trazo);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SimboloPainter old) =>
      old.tinta != tinta || old.acento != acento || old.relleno != relleno;
}
