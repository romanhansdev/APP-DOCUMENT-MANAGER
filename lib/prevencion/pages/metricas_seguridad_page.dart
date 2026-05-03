import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/metricas_seguridad_data.dart';
import '../data/prevencion_session.dart';
import '../models/metricas_seguridad_model.dart';
import '../models/obra_prevencion_model.dart';
import '../models/usuario_prevencion_model.dart';

class MetricasSeguridadPage extends StatelessWidget {
  const MetricasSeguridadPage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = PrevencionSession.instance;
    final metricasRepo = SeguridadMetricasRepository.instance;

    return AnimatedBuilder(
      animation: Listenable.merge([session, metricasRepo]),
      builder: (context, _) {
        final usuario = session.usuarioActivo;
        final obras = session.obrasUsuarioActivo;

        return Scaffold(
          backgroundColor: const Color(0xFFF4F6F8),
          appBar: AppBar(
            elevation: 0,
            backgroundColor: Colors.white,
            foregroundColor: Colors.black87,
            title: const Text('Métricas de seguridad'),
          ),
          body: SafeArea(
            child: usuario == null
                ? const _MetricasEmptyState(
                    titulo: 'Debes iniciar sesión en Prevención',
                    mensaje:
                        'Entra al módulo para revisar accidentabilidad, días sin accidentes y desempeño por obra.',
                  )
                : obras.isEmpty
                    ? const _MetricasEmptyState(
                        titulo: 'No hay obras asignadas',
                        mensaje:
                            'Cuando esta jefatura tenga obras vinculadas aparecerán aquí los indicadores ejecutivos de seguridad.',
                      )
                    : _MetricasSeguridadContent(
                        usuario: usuario,
                        obras: obras,
                        resumen: metricasRepo.construirDashboard(
                          obras.map((obra) => obra.id).toList(),
                        ),
                      ),
          ),
        );
      },
    );
  }
}

class _MetricasSeguridadContent extends StatelessWidget {
  const _MetricasSeguridadContent({
    required this.usuario,
    required this.obras,
    required this.resumen,
  });

  final UsuarioPrevencion usuario;
  final List<ObraPrevencion> obras;
  final SeguridadDashboardResumen resumen;

  @override
  Widget build(BuildContext context) {
    final obraMap = {
      for (final obra in obras) obra.id: obra,
    };
    final tendenciaMaxima = resumen.tendenciaMensual.fold<int>(
      0,
      (maximo, punto) => math.max(maximo, punto.accidentes),
    );

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _buildHeroCard(),
        const SizedBox(height: 18),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _KpiCard(
              titulo: 'Accidentes registrados',
              valor: resumen.accidentesRegistrados.toString(),
              subtitulo: 'Consolidado de tus obras activas',
              color: const Color(0xFF2455A6),
              icono: Icons.assignment_outlined,
            ),
            _KpiCard(
              titulo: 'Con tiempo perdido',
              valor: resumen.accidentesConTiempoPerdido.toString(),
              subtitulo: '${resumen.diasPerdidos} días perdidos acumulados',
              color: const Color(0xFFD97706),
              icono: Icons.timelapse_outlined,
            ),
            _KpiCard(
              titulo: 'Tasa accidentabilidad',
              valor: '${resumen.tasaAccidentabilidad.toStringAsFixed(2)}%',
              subtitulo: 'Estimación sobre ${resumen.dotacionTotal} personas',
              color: const Color(0xFF0A7E5C),
              icono: Icons.show_chart,
            ),
            _KpiCard(
              titulo: 'Eventos graves',
              valor: resumen.accidentesGraves.toString(),
              subtitulo: 'Casos de mayor criticidad',
              color: const Color(0xFFB42318),
              icono: Icons.warning_amber_rounded,
            ),
          ],
        ),
        const SizedBox(height: 18),
        _SectionCard(
          titulo: 'Tendencia de accidentabilidad',
          subtitulo:
              'Vista mensual de los últimos 6 meses para detectar repeticiones y estabilización.',
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF0A7E5C).withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              'Pico mensual: $tendenciaMaxima',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0A7E5C),
              ),
            ),
          ),
          child: Column(
            children: [
              SizedBox(
                height: 220,
                child: _LineChart(
                  puntos: resumen.tendenciaMensual,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: resumen.tendenciaMensual
                    .map(
                      (punto) => Expanded(
                        child: Column(
                          children: [
                            Text(
                              punto.etiqueta,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF667085),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${punto.accidentes}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1F2937),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        LayoutBuilder(
          builder: (context, constraints) {
            final stacked = constraints.maxWidth < 940;

            if (stacked) {
              return Column(
                children: [
                  _buildCategoriasCard(),
                  const SizedBox(height: 18),
                  _buildObrasCard(obraMap),
                ],
              );
            }

            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _buildCategoriasCard(),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: _buildObrasCard(obraMap),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildHeroCard() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF0F172A),
            Color(0xFF1D4ED8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1D4ED8).withValues(alpha: 0.22),
            blurRadius: 24,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.workspace_premium_outlined,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Días sin accidentes',
                      style: TextStyle(
                        fontSize: 15,
                        color: Color(0xFFD7E3FF),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Panel ejecutivo de ${usuario.nombre}',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            resumen.diasSinAccidentes.toString(),
            style: const TextStyle(
              fontSize: 58,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              height: 1,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            resumen.fechaUltimoAccidente == null
                ? 'Sin accidentes registrados en el periodo analizado.'
                : 'Último accidente: ${_formatearFecha(resumen.fechaUltimoAccidente!)}',
            style: const TextStyle(
              fontSize: 14,
              color: Color(0xFFD7E3FF),
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _HeroPill(
                label: 'Tipo más recurrente',
                value:
                    '${resumen.categoriaMasRecurrente} (${resumen.repeticionesCategoria})',
              ),
              _HeroPill(
                label: 'Obras consideradas',
                value: obras.length.toString(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCategoriasCard() {
    final categorias = resumen.categoriasRecurrentes.take(4).toList();
    final maximo = categorias.fold<int>(
      1,
      (actual, item) => math.max(actual, item.total),
    );

    return _SectionCard(
      titulo: 'Accidentes que más se repiten',
      subtitulo:
          'Esto ayuda a priorizar campañas, controles críticos y revisión de estándares.',
      child: Column(
        children: categorias
            .map(
              (categoria) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            categoria.categoria,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1F2937),
                            ),
                          ),
                        ),
                        Text(
                          '${categoria.total} casos',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF667085),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        minHeight: 10,
                        value: categoria.total / maximo,
                        backgroundColor: const Color(0xFFE8EEF5),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Color(0xFF2455A6),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${(categoria.participacion * 100).toStringAsFixed(0)}% del total registrado',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF667085),
                      ),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _buildObrasCard(Map<String, ObraPrevencion> obraMap) {
    return _SectionCard(
      titulo: 'Desempeño por obra',
      subtitulo:
          'Lectura rápida para ver qué frente necesita más foco operativo.',
      child: Column(
        children: resumen.resumenPorObra
            .map(
              (obraResumen) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              obraMap[obraResumen.obraId]?.nombre ??
                                  obraResumen.obraId,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: _obraBadgeColor(obraResumen.accidentes)
                                  .withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${obraResumen.diasSinAccidentes} días',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: _obraBadgeColor(obraResumen.accidentes),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          _ObraMetricChip(
                            label: 'Accidentes',
                            value: obraResumen.accidentes.toString(),
                          ),
                          _ObraMetricChip(
                            label: 'Tiempo perdido',
                            value: obraResumen.conTiempoPerdido.toString(),
                          ),
                          _ObraMetricChip(
                            label: 'Tasa',
                            value:
                                '${obraResumen.tasaAccidentabilidad.toStringAsFixed(2)}%',
                          ),
                          _ObraMetricChip(
                            label: 'Días perdidos',
                            value: obraResumen.diasPerdidos.toString(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        obraResumen.fechaUltimoAccidente == null
                            ? 'Sin accidentes en el periodo.'
                            : 'Último evento: ${_formatearFecha(obraResumen.fechaUltimoAccidente!)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF667085),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  Color _obraBadgeColor(int accidentes) {
    if (accidentes >= 3) {
      return const Color(0xFFB42318);
    }
    if (accidentes == 2) {
      return const Color(0xFFD97706);
    }
    return const Color(0xFF0A7E5C);
  }

  String _formatearFecha(DateTime fecha) {
    const meses = [
      'ene',
      'feb',
      'mar',
      'abr',
      'may',
      'jun',
      'jul',
      'ago',
      'sep',
      'oct',
      'nov',
      'dic',
    ];

    return '${fecha.day} ${meses[fecha.month - 1]} ${fecha.year}';
  }
}

class _MetricasEmptyState extends StatelessWidget {
  const _MetricasEmptyState({
    required this.titulo,
    required this.mensaje,
  });

  final String titulo;
  final String mensaje;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 520),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: const Color(0xFF2455A6).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  Icons.analytics_outlined,
                  color: Color(0xFF2455A6),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                titulo,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF111827),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                mensaje,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF667085),
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.titulo,
    required this.valor,
    required this.subtitulo,
    required this.color,
    required this.icono,
  });

  final String titulo;
  final String valor;
  final String subtitulo;
  final Color color;
  final IconData icono;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 260,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icono, color: color),
            ),
            const SizedBox(height: 18),
            Text(
              valor,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: Color(0xFF111827),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              titulo,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1F2937),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitulo,
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF667085),
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.titulo,
    required this.subtitulo,
    required this.child,
    this.trailing,
  });

  final String titulo;
  final String subtitulo;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitulo,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF667085),
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 12),
                trailing!,
              ],
            ],
          ),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: Color(0xFFD7E3FF),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _ObraMetricChip extends StatelessWidget {
  const _ObraMetricChip({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Color(0xFF111827),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: Color(0xFF667085),
            ),
          ),
        ],
      ),
    );
  }
}

class _LineChart extends StatelessWidget {
  const _LineChart({
    required this.puntos,
  });

  final List<PuntoTendenciaSeguridad> puntos;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _TrendChartPainter(
                  puntos: puntos,
                  lineColor: const Color(0xFF2455A6),
                  fillColor: const Color(0xFF2455A6).withValues(alpha: 0.12),
                  gridColor: const Color(0xFFE2E8F0),
                ),
              ),
            ),
            Align(
              alignment: Alignment.topRight,
              child: Container(
                margin: const EdgeInsets.only(top: 8, right: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Text(
                  'Actual: ${puntos.isEmpty ? '0' : puntos.last.accidentes} accidentes',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF334155),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _TrendChartPainter extends CustomPainter {
  const _TrendChartPainter({
    required this.puntos,
    required this.lineColor,
    required this.fillColor,
    required this.gridColor,
  });

  final List<PuntoTendenciaSeguridad> puntos;
  final Color lineColor;
  final Color fillColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    final chartHeight = size.height - 24;
    final chartWidth = size.width;
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    for (var i = 0; i < 4; i++) {
      final y = (chartHeight / 3) * i + 12;
      canvas.drawLine(
        Offset(0, y),
        Offset(chartWidth, y),
        gridPaint,
      );
    }

    if (puntos.isEmpty) {
      return;
    }

    final maximo = puntos.fold<int>(
      1,
      (maximoActual, punto) => math.max(maximoActual, punto.accidentes),
    );
    final stepX =
        puntos.length == 1 ? chartWidth : chartWidth / (puntos.length - 1);
    final linePaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final areaPath = Path();
    final linePath = Path();

    for (var i = 0; i < puntos.length; i++) {
      final punto = puntos[i];
      final x = stepX * i;
      final y =
          chartHeight - ((punto.accidentes / maximo) * (chartHeight - 28)) + 8;
      final offset = Offset(x, y);

      if (i == 0) {
        linePath.moveTo(offset.dx, offset.dy);
        areaPath
          ..moveTo(offset.dx, chartHeight + 12)
          ..lineTo(offset.dx, offset.dy);
      } else {
        linePath.lineTo(offset.dx, offset.dy);
        areaPath.lineTo(offset.dx, offset.dy);
      }
    }

    areaPath
      ..lineTo(chartWidth, chartHeight + 12)
      ..close();

    canvas.drawPath(
      areaPath,
      Paint()
        ..color = fillColor
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(linePath, linePaint);

    for (var i = 0; i < puntos.length; i++) {
      final punto = puntos[i];
      final x = stepX * i;
      final y =
          chartHeight - ((punto.accidentes / maximo) * (chartHeight - 28)) + 8;
      canvas.drawCircle(
        Offset(x, y),
        5,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        Offset(x, y),
        3.4,
        Paint()..color = lineColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TrendChartPainter oldDelegate) {
    return oldDelegate.puntos != puntos ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.fillColor != fillColor ||
        oldDelegate.gridColor != gridColor;
  }
}
