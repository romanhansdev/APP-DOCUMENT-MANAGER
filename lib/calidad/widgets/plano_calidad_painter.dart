import 'package:flutter/material.dart';

/// Plano esquemático de una vivienda o departamento cuando no hay plano cargado.
class PlanoCalidadPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final background = Paint()..color = const Color(0xFFF7F9FC);
    canvas.drawRect(Offset.zero & size, background);

    final wall = Paint()
      ..color = const Color(0xFF9AA8B6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final thin = Paint()
      ..color = const Color(0xFFD4DCE5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    final outer = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        size.width * 0.06,
        size.height * 0.12,
        size.width * 0.82,
        size.height * 0.72,
      ),
      const Radius.circular(4),
    );
    canvas.drawRRect(outer, wall);

    final lines = <Offset>[
      Offset(size.width * 0.32, size.height * 0.12),
      Offset(size.width * 0.32, size.height * 0.84),
      Offset(size.width * 0.58, size.height * 0.12),
      Offset(size.width * 0.58, size.height * 0.84),
      Offset(size.width * 0.06, size.height * 0.42),
      Offset(size.width * 0.88, size.height * 0.42),
      Offset(size.width * 0.06, size.height * 0.62),
      Offset(size.width * 0.58, size.height * 0.62),
    ];

    for (var i = 0; i < lines.length; i += 2) {
      canvas.drawLine(lines[i], lines[i + 1], i < 4 ? wall : thin);
    }

    for (var i = 0; i < 9; i++) {
      final x = size.width * (0.08 + i * 0.08);
      canvas.drawLine(
        Offset(x, size.height * 0.76),
        Offset(x + size.width * 0.08, size.height * 0.84),
        thin,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
