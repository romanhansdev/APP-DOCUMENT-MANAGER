// Piezas de diseño de las pantallas nuevas de Calidad (azul marino y naranjo):
// cabecera navy, indicadores, etiquetas, pasos de entrega, secciones y botones.
import 'package:flutter/material.dart';

import '../../core/marca/marca.dart';

const verdeUi = Color(0xFF1E9E63);
const azulUi = Color(0xFF3567C9);
const fondoTablaUi = Color(0xFFF7F8FB);
const textoSuaveUi = Color(0xFF4A4F63);

/// Formato CLP con punto de miles: 195000 → $195.000.
String clp(int v) {
  final s = v
      .abs()
      .toString()
      .replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => '.');
  return '${v < 0 ? '-' : ''}\$$s';
}

/// Estilo de texto de la línea Calidad. [num] usa cifras tabulares (montos alineados).
TextStyle tc(double s,
        {FontWeight w = FontWeight.w500,
        Color c = Marca.tinta,
        bool num = false,
        double? ls}) =>
    TextStyle(
      fontSize: s,
      fontWeight: w,
      color: c,
      fontFeatures: num ? const [FontFeature.tabularFigures()] : null,
      letterSpacing: ls,
      height: 1.25,
    );

class EtiquetaUi extends StatelessWidget {
  const EtiquetaUi(this.texto, this.color,
      {super.key, this.icono, this.solida = false});
  final String texto;
  final Color color;
  final IconData? icono;
  final bool solida;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
            color: solida ? color : color.withValues(alpha: .10),
            borderRadius: BorderRadius.circular(6)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icono != null) ...[
            Icon(icono, size: 12, color: solida ? Colors.white : color),
            const SizedBox(width: 4)
          ],
          Flexible(
              child: Text(texto,
                  overflow: TextOverflow.ellipsis,
                  style: tc(11.5,
                      w: FontWeight.w600, c: solida ? Colors.white : color))),
        ]),
      );
}

class AvatarUi extends StatelessWidget {
  const AvatarUi(this.nombre, {super.key, this.radio = 15});
  final String nombre;
  final double radio;

  static const _colores = [
    Marca.navyClaro,
    Color(0xFF6B4FA0),
    Color(0xFF2E7D7A)
  ];

  @override
  Widget build(BuildContext context) {
    final partes =
        nombre.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    final ini = partes.map((p) => p[0].toUpperCase()).take(2).join();
    final c = _colores[nombre.length % _colores.length];
    return Container(
      width: radio * 2,
      height: radio * 2,
      alignment: Alignment.center,
      decoration: BoxDecoration(
          color: Color.alphaBlend(c.withValues(alpha: .14), Colors.white),
          shape: BoxShape.circle),
      child: Text(ini.isEmpty ? '?' : ini,
          style: tc(radio * .72, w: FontWeight.w700, c: c)),
    );
  }
}

/// Tres pasos de la entrega: pendiente → en proceso → entregado.
class PasosEntregaUi extends StatelessWidget {
  const PasosEntregaUi(this.paso, {super.key, this.compacto = false});
  final int paso;
  final bool compacto;

  static const nombres = ['Pendiente', 'En proceso', 'Entregado'];

  @override
  Widget build(BuildContext context) {
    final color = [Marca.gris, azulUi, verdeUi][paso];
    return Row(mainAxisSize: MainAxisSize.min, children: [
      for (var i = 0; i < 3; i++) ...[
        Container(
          width: compacto ? 14 : 18,
          height: 5,
          decoration: BoxDecoration(
              color: i <= paso ? color : Marca.linea,
              borderRadius: BorderRadius.circular(3)),
        ),
        if (i < 2) const SizedBox(width: 3),
      ],
      const SizedBox(width: 8),
      Flexible(
          child: Text(nombres[paso],
              overflow: TextOverflow.ellipsis,
              style: tc(12.5,
                  w: FontWeight.w600,
                  c: paso == 0 ? const Color(0xFF5B6075) : color))),
    ]);
  }
}

class KpiUi extends StatelessWidget {
  const KpiUi(
      {super.key,
      required this.titulo,
      required this.valor,
      required this.pie,
      this.detalle,
      this.derecha});
  final String titulo, valor;
  final String? detalle;
  final Widget pie;
  final Widget? derecha;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minHeight: 128),
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Marca.linea),
          boxShadow: [
            BoxShadow(
                color: Marca.navy.withValues(alpha: .08),
                blurRadius: 24,
                offset: const Offset(0, 8))
          ],
        ),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titulo.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tc(11, w: FontWeight.w700, c: Marca.gris, ls: .6)),
              const SizedBox(height: 10),
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(valor,
                        style: tc(28, w: FontWeight.w700, num: true, ls: -.5)),
                  ),
                ),
                if (detalle != null) ...[
                  const SizedBox(width: 8),
                  Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(detalle!, style: tc(13, c: Marca.gris))),
                ],
                const Spacer(),
                if (derecha != null) derecha!,
              ]),
              const SizedBox(height: 14),
              pie,
            ]),
      );
}

/// Cuatro indicadores en fila (ancho) o en grilla 2×2 (teléfono).
class FilaKpiUi extends StatelessWidget {
  const FilaKpiUi({super.key, required this.hijos});
  final List<Widget> hijos;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        final columnas =
            c.maxWidth >= 900 ? hijos.length : (c.maxWidth >= 520 ? 2 : 1);
        final ancho = (c.maxWidth - 16 * (columnas - 1)) / columnas;
        return Wrap(spacing: 16, runSpacing: 16, children: [
          for (final h in hijos) SizedBox(width: ancho, child: h)
        ]);
      });
}

class BarraProporcionUi extends StatelessWidget {
  const BarraProporcionUi(
      {super.key,
      required this.fraccion,
      required this.color,
      required this.texto});
  final double fraccion;
  final Color color;
  final String texto;

  @override
  Widget build(BuildContext context) => Row(children: [
        SizedBox(
          width: 80,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
                value: fraccion.clamp(0, 1).toDouble(),
                minHeight: 6,
                backgroundColor: Marca.linea,
                color: color),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
            child: Text(texto,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: tc(12.5, c: Marca.gris))),
      ]);
}

class AnilloUi extends StatelessWidget {
  const AnilloUi(
      {super.key,
      required this.fraccion,
      this.color = verdeUi,
      this.tamano = 40});
  final double fraccion;
  final Color color;
  final double tamano;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: tamano,
        height: tamano,
        child: Stack(alignment: Alignment.center, children: [
          SizedBox.expand(
            child: CircularProgressIndicator(
                value: fraccion.clamp(.001, 1).toDouble(),
                strokeWidth: 5,
                backgroundColor: Marca.linea,
                color: color),
          ),
          Text('${(fraccion * 100).round()}%',
              style: tc(10, w: FontWeight.w700, c: Marca.gris)),
        ]),
      );
}

/// Línea de tendencia pequeña. [valores] entre 0 y cualquier máximo.
class TendenciaUi extends StatelessWidget {
  const TendenciaUi(this.valores, {super.key, this.ancho = 96, this.alto = 40});
  final List<double> valores;
  final double ancho, alto;

  @override
  Widget build(BuildContext context) => SizedBox(
      width: ancho,
      height: alto,
      child: CustomPaint(painter: _Tendencia(valores)));
}

class _Tendencia extends CustomPainter {
  _Tendencia(this.v);
  final List<double> v;

  @override
  void paint(Canvas canvas, Size s) {
    if (v.length < 2) return;
    final max = v.reduce((a, b) => a > b ? a : b);
    final escala = max <= 0 ? 1.0 : max;
    final path = Path();
    for (var i = 0; i < v.length; i++) {
      final p = Offset(s.width * i / (v.length - 1),
          s.height * (1 - .85 * v[i] / escala) - 2);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    final area = Path.from(path)
      ..lineTo(s.width, s.height)
      ..lineTo(0, s.height)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Marca.navyClaro.withValues(alpha: .18),
            Marca.navyClaro.withValues(alpha: 0)
          ],
        ).createShader(Offset.zero & s),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = Marca.navyClaro
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(
        Offset(s.width, s.height * (1 - .85 * v.last / escala) - 2),
        3.5,
        Paint()..color = Marca.naranja);
  }

  @override
  bool shouldRepaint(covariant _Tendencia old) => old.v != v;
}

/// Franja navy con título y acciones. Con [solape] deja espacio para montar indicadores encima.
class CabeceraUi extends StatelessWidget {
  const CabeceraUi({
    super.key,
    required this.titulo,
    required this.subtitulo,
    this.acciones = const [],
    this.icono,
    this.estado,
    this.solape = true,
  });
  final String titulo, subtitulo;
  final List<Widget> acciones;
  final IconData? icono;
  final Widget? estado;
  final bool solape;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      // En tablet el menú lateral reduce el ancho útil aunque la ventana sea
      // grande. Bajo 1100 px las acciones deben bajar para no desbordar.
      final angosto = c.maxWidth < 1100;
      final titulos =
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 14,
            runSpacing: 8,
            children: [
              Text(titulo,
                  style: tc(angosto ? 22 : 26,
                      w: FontWeight.w700, c: Colors.white, ls: -.4)),
              if (estado != null) estado!,
            ]),
        const SizedBox(height: 6),
        Text(subtitulo, style: tc(14, c: Colors.white70, w: FontWeight.w400)),
      ]);
      return Container(
        color: Marca.navy,
        padding: EdgeInsets.fromLTRB(angosto ? 18 : 32, angosto ? 16 : 26,
            angosto ? 18 : 32, solape ? 64 : (angosto ? 20 : 26)),
        child: angosto
            ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                titulos,
                if (acciones.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Wrap(spacing: 10, runSpacing: 10, children: acciones)
                ],
              ])
            : Row(children: [
                if (icono != null) ...[
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: Icon(icono, color: Marca.naranja, size: 26),
                  ),
                  const SizedBox(width: 16),
                ],
                Expanded(child: titulos),
                for (final (i, a) in acciones.indexed) ...[
                  if (i > 0) const SizedBox(width: 10),
                  a
                ],
              ]),
      );
    });
  }
}

/// Selector sobre fondo navy (obra, período, torre).
class SelectorOscuroUi<T> extends StatelessWidget {
  const SelectorOscuroUi(
      {super.key,
      required this.icono,
      required this.valor,
      required this.opciones,
      required this.alCambiar});
  final IconData icono;
  final T valor;
  final Map<T, String> opciones;
  final ValueChanged<T> alCambiar;

  @override
  Widget build(BuildContext context) => PopupMenuButton<T>(
        tooltip: '',
        onSelected: alCambiar,
        itemBuilder: (_) => [
          for (final e in opciones.entries)
            PopupMenuItem(value: e.key, child: Text(e.value))
        ],
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white24)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icono, color: Colors.white70, size: 18),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 220),
              child: Text(opciones[valor] ?? '',
                  overflow: TextOverflow.ellipsis,
                  style: tc(14, c: Colors.white, w: FontWeight.w600)),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.expand_more_rounded,
                color: Colors.white70, size: 18),
          ]),
        ),
      );
}

/// Botones segmentados sobre fondo navy.
class SegmentosOscurosUi<T> extends StatelessWidget {
  const SegmentosOscurosUi(
      {super.key,
      required this.valor,
      required this.opciones,
      required this.alCambiar});
  final T valor;
  final Map<T, String> opciones;
  final ValueChanged<T> alCambiar;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white24)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            for (final e in opciones.entries)
              InkWell(
                borderRadius: BorderRadius.circular(7),
                onTap: () => alCambiar(e.key),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  decoration: BoxDecoration(
                      color: e.key == valor ? Colors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(7)),
                  child: Text(e.value,
                      style: tc(13,
                          w: FontWeight.w600,
                          c: e.key == valor ? Marca.navy : Colors.white70)),
                ),
              ),
          ]),
        ),
      );
}

Widget botonClaroUi(String t, IconData i, VoidCallback? f) =>
    OutlinedButton.icon(
      onPressed: f,
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        side: const BorderSide(color: Colors.white24),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      icon: Icon(i, size: 18),
      label: Text(t),
    );

Widget botonNaranjaUi(String t, IconData i, VoidCallback? f) =>
    FilledButton.icon(
      onPressed: f,
      style: FilledButton.styleFrom(
        backgroundColor: Marca.naranja,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      icon: Icon(i, size: 20),
      label: Text(t, style: const TextStyle(fontWeight: FontWeight.w700)),
    );

Widget botonBordeUi(String t, IconData i, VoidCallback? f,
        {Color c = Marca.navy}) =>
    OutlinedButton.icon(
      onPressed: f,
      style: OutlinedButton.styleFrom(
        foregroundColor: c,
        side: BorderSide(
            color: c == Marca.navy ? Marca.linea : c.withValues(alpha: .4)),
        backgroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      icon: Icon(i, size: 18),
      label: Text(t, style: const TextStyle(fontWeight: FontWeight.w600)),
    );

Widget botonLlenoUi(String t, IconData i, VoidCallback? f,
        {Color color = Marca.navy}) =>
    FilledButton.icon(
      onPressed: f,
      style: FilledButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      icon: Icon(i, size: 19),
      label: Text(t, style: const TextStyle(fontWeight: FontWeight.w700)),
    );

/// Tarjeta blanca con título de sección.
class SeccionUi extends StatelessWidget {
  const SeccionUi({
    super.key,
    required this.titulo,
    required this.child,
    this.icono,
    this.accion,
    this.relleno = const EdgeInsets.fromLTRB(20, 0, 20, 20),
  });
  final String titulo;
  final IconData? icono;
  final Widget? accion;
  final Widget child;
  final EdgeInsets relleno;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Marca.linea)),
        clipBehavior: Clip.antiAlias,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 16, 14),
            child: Row(children: [
              if (icono != null) ...[
                Icon(icono, size: 19, color: Marca.naranja),
                const SizedBox(width: 10)
              ],
              Expanded(
                  child: Text(titulo, style: tc(15.5, w: FontWeight.w700))),
              if (accion != null) Flexible(child: accion!),
            ]),
          ),
          Padding(padding: relleno, child: child),
        ]),
      );
}

/// Enlace de acción en naranjo (título de sección).
class EnlaceUi extends StatelessWidget {
  const EnlaceUi(this.texto, {super.key, this.icono, this.alTocar});
  final String texto;
  final IconData? icono;
  final VoidCallback? alTocar;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: alTocar,
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icono != null) ...[
              Icon(icono, size: 16, color: Marca.naranja),
              const SizedBox(width: 4)
            ],
            Flexible(
                child: Text(texto,
                    overflow: TextOverflow.ellipsis,
                    style: tc(12.5, w: FontWeight.w700, c: Marca.naranja))),
          ]),
        ),
      );
}
