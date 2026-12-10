import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';

import '../../data/models/avance_estado.dart';
import '../../data/models/departamento_model.dart';
import '../../data/models/partida_model.dart';
import '../../data/models/plano_model.dart';
import '../providers/avance_providers.dart';

const colorRealizado = Color(0xFF43A047);
const colorEnProceso = Color(0xFFDDD400);
const colorPorHacer = Color(0xFFE53935);
const colorSinDatos = Color(0xFF9E9E9E);

class FloorPlanViewer extends ConsumerStatefulWidget {
  const FloorPlanViewer({
    super.key,
    required this.plano,
    required this.departamentos,
    required this.partidas,
    required this.partidaActivaId,
    required this.editMode,
    required this.draftPoints,
    required this.onDepartamentoTap,
    required this.onDepartamentoEditTap,
    required this.onDraftChanged,
  });

  final PlanoModel plano;
  final List<DepartamentoModel> departamentos;
  final List<PartidaModel> partidas;
  final int? partidaActivaId;
  final bool editMode;
  final List<Offset> draftPoints;
  final ValueChanged<DepartamentoModel> onDepartamentoTap;
  final ValueChanged<DepartamentoModel> onDepartamentoEditTap;
  final ValueChanged<List<Offset>> onDraftChanged;

  @override
  ConsumerState<FloorPlanViewer> createState() => _FloorPlanViewerState();
}

class _FloorPlanViewerState extends ConsumerState<FloorPlanViewer> {
  final TransformationController _controller = TransformationController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _zoom(double factor) {
    HapticFeedback.selectionClick();
    final next = Matrix4.copy(_controller.value)
      ..multiply(Matrix4.diagonal3Values(factor, factor, 1));
    _controller.value = next;
  }

  void _resetZoom() {
    HapticFeedback.selectionClick();
    _controller.value = Matrix4.identity();
  }

  @override
  Widget build(BuildContext context) {
    final estadoPorDepto = <int, AvanceEstado>{};
    for (final departamento in widget.departamentos) {
      final avances = ref.watch(avanceDeptoProvider(departamento.id));
      final estado = avances.valueOrNull
              ?.where((avance) => avance.partidaId == widget.partidaActivaId)
              .map((avance) => avance.estado)
              .firstOrNull ??
          AvanceEstado.sinDatos;
      estadoPorDepto[departamento.id] = estado;
    }

    return Stack(
      children: [
        InteractiveViewer(
          transformationController: _controller,
          boundaryMargin: const EdgeInsets.all(220),
          minScale: 0.5,
          maxScale: 4,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = Size(constraints.maxWidth, constraints.maxHeight);

              DepartamentoModel? deptoEnPunto(Offset punto) {
                for (final departamento in widget.departamentos.reversed) {
                  final path = FloorPlanPainter.pathDelPoligono(
                    departamento.poligono,
                    size,
                  );
                  if (path.contains(punto)) {
                    return departamento;
                  }
                }
                return null;
              }

              Offset normalizar(Offset local) {
                return Offset(
                  (local.dx / size.width).clamp(0, 1),
                  (local.dy / size.height).clamp(0, 1),
                );
              }

              final content = Stack(
                fit: StackFit.expand,
                children: [
                  _PlanoImage(imageUrl: widget.plano.imageUrl),
                  CustomPaint(
                    painter: FloorPlanPainter(
                      departamentos: widget.departamentos,
                      estadoPorDepto: estadoPorDepto,
                      draftPoints: widget.draftPoints,
                      editMode: widget.editMode,
                    ),
                  ),
                ],
              );

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) {
                  final departamento = deptoEnPunto(details.localPosition);
                  if (widget.editMode) {
                    if (widget.draftPoints.isEmpty && departamento != null) {
                      HapticFeedback.lightImpact();
                      widget.onDepartamentoEditTap(departamento);
                      return;
                    }
                    HapticFeedback.selectionClick();
                    widget.onDraftChanged([
                      ...widget.draftPoints,
                      normalizar(details.localPosition),
                    ]);
                    return;
                  }
                  if (departamento != null) {
                    HapticFeedback.lightImpact();
                    widget.onDepartamentoTap(departamento);
                  }
                },
                child: content,
              );
            },
          ),
        ),
        Positioned(
          right: 14,
          bottom: 14,
          child: _ZoomCapsule(
            onZoomIn: () => _zoom(1.18),
            onZoomOut: () => _zoom(0.84),
            onReset: _resetZoom,
          ),
        ),
      ],
    );
  }
}

class _ZoomCapsule extends StatelessWidget {
  const _ZoomCapsule({
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onReset,
  });

  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFFE4EAF1)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ZoomButton(
            icon: Icons.remove,
            tooltip: 'Alejar',
            onPressed: onZoomOut,
          ),
          _ZoomButton(
            icon: Icons.center_focus_strong,
            tooltip: 'Centrar',
            onPressed: onReset,
          ),
          _ZoomButton(
            icon: Icons.add,
            tooltip: 'Acercar',
            onPressed: onZoomIn,
          ),
        ],
      ),
    );
  }
}

class _ZoomButton extends StatelessWidget {
  const _ZoomButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      constraints: const BoxConstraints.tightFor(width: 42, height: 42),
      visualDensity: VisualDensity.compact,
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      color: const Color(0xFF1C3548),
    );
  }
}

class _PlanoImage extends StatelessWidget {
  const _PlanoImage({required this.imageUrl});

  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    final isNetwork =
        imageUrl.startsWith('http://') || imageUrl.startsWith('https://');
    final provider = isNetwork
        ? NetworkImage(imageUrl)
        : AssetImage(imageUrl.replaceFirst(RegExp('^/'), '')) as ImageProvider;

    return Image(
      image: provider,
      fit: BoxFit.fill,
      errorBuilder: (context, error, stackTrace) {
        return Container(
          color: const Color(0xFFE8EEF5),
          alignment: Alignment.center,
          child: Text('No se pudo cargar:\n$imageUrl'),
        );
      },
    );
  }
}

class FloorPlanPainter extends CustomPainter {
  const FloorPlanPainter({
    required this.departamentos,
    required this.estadoPorDepto,
    required this.draftPoints,
    required this.editMode,
  });

  final List<DepartamentoModel> departamentos;
  final Map<int, AvanceEstado> estadoPorDepto;
  final List<Offset> draftPoints;
  final bool editMode;

  static Path pathDelPoligono(List<Offset> puntosNormalizados, Size size) {
    final path = Path();
    for (var i = 0; i < puntosNormalizados.length; i++) {
      final punto = Offset(
        puntosNormalizados[i].dx * size.width,
        puntosNormalizados[i].dy * size.height,
      );
      if (i == 0) {
        path.moveTo(punto.dx, punto.dy);
      } else {
        path.lineTo(punto.dx, punto.dy);
      }
    }
    path.close();
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (final departamento in departamentos) {
      final estado = estadoPorDepto[departamento.id] ?? AvanceEstado.sinDatos;
      final path = pathDelPoligono(departamento.poligono, size);
      _dibujarDepartamento(canvas, path, estado);
      _dibujarEtiqueta(canvas, departamento, path);
    }

    if (editMode && draftPoints.isNotEmpty) {
      _dibujarBorrador(canvas, size);
    }
  }

  void _dibujarDepartamento(Canvas canvas, Path path, AvanceEstado estado) {
    switch (estado) {
      case AvanceEstado.realizado:
        canvas.drawPath(
          path,
          Paint()
            ..color = colorRealizado
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5
            ..strokeJoin = StrokeJoin.round,
        );
        break;
      case AvanceEstado.enProceso:
        canvas.save();
        canvas.clipPath(path);
        _dibujarRayado(canvas, path.getBounds());
        canvas.restore();
        canvas.drawPath(
          path,
          Paint()
            ..color = colorEnProceso
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
        break;
      case AvanceEstado.porHacer:
        canvas.drawPath(
          path,
          Paint()..color = colorPorHacer.withValues(alpha: 0.35),
        );
        canvas.drawPath(
          path,
          Paint()
            ..color = colorPorHacer
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
        break;
      case AvanceEstado.sinDatos:
        canvas.drawPath(
          path,
          Paint()..color = colorSinDatos.withValues(alpha: 0.15),
        );
        canvas.drawPath(
          path,
          Paint()
            ..color = colorSinDatos.withValues(alpha: 0.45)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1,
        );
        break;
    }
  }

  void _dibujarRayado(Canvas canvas, Rect bounds) {
    final paint = Paint()
      ..color = colorEnProceso.withValues(alpha: 0.85)
      ..strokeWidth = 5;
    const espaciado = 10.0;
    final diagonal = bounds.width + bounds.height;
    for (double i = -diagonal; i < diagonal; i += espaciado) {
      canvas.drawLine(
        Offset(bounds.left + i, bounds.top),
        Offset(bounds.left + i + bounds.height, bounds.top + bounds.height),
        paint,
      );
    }
  }

  void _dibujarEtiqueta(
    Canvas canvas,
    DepartamentoModel departamento,
    Path path,
  ) {
    final bounds = path.getBounds();
    final painter = TextPainter(
      text: TextSpan(
        text: departamento.numero,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w900,
          shadows: [
            Shadow(
              color: Colors.black87,
              blurRadius: 5,
            ),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: bounds.width);
    painter.paint(
      canvas,
      bounds.center - Offset(painter.width / 2, painter.height / 2),
    );
  }

  void _dibujarBorrador(Canvas canvas, Size size) {
    final puntos = draftPoints
        .map((punto) => Offset(punto.dx * size.width, punto.dy * size.height))
        .toList();
    final paint = Paint()
      ..color = const Color(0xFF1F2E4D)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;
    final path = Path()..moveTo(puntos.first.dx, puntos.first.dy);
    for (final punto in puntos.skip(1)) {
      path.lineTo(punto.dx, punto.dy);
    }
    canvas.drawPath(path, paint);

    if (puntos.length > 2) {
      canvas.drawLine(
        puntos.last,
        puntos.first,
        paint..color = const Color(0xFF1F2E4D).withValues(alpha: 0.45),
      );
    }

    final pointPaint = Paint()..color = const Color(0xFF1F2E4D);
    for (final punto in puntos) {
      canvas.drawCircle(punto, 5, pointPaint);
      canvas.drawCircle(
        punto,
        7,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(covariant FloorPlanPainter oldDelegate) {
    return oldDelegate.estadoPorDepto != estadoPorDepto ||
        oldDelegate.departamentos != departamentos ||
        oldDelegate.draftPoints != draftPoints ||
        oldDelegate.editMode != editMode;
  }
}
