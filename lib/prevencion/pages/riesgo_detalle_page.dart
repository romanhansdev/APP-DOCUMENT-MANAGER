import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:document_manager/core/platform/abrir_archivo.dart';

import '../data/riesgos_data.dart';
import '../models/riesgo_model.dart';
import '../services/riesgo_pdf_service.dart';

class RiesgoDetallePage extends StatefulWidget {
  const RiesgoDetallePage({
    super.key,
    required this.riesgoId,
  });

  final String riesgoId;

  @override
  State<RiesgoDetallePage> createState() => _RiesgoDetallePageState();
}

class _RiesgoDetallePageState extends State<RiesgoDetallePage> {
  final RiesgosRepository _repository = RiesgosRepository.instance;
  bool _exportandoPdf = false;

  @override
  void initState() {
    super.initState();
    _repository.addListener(_refrescar);
  }

  @override
  void dispose() {
    _repository.removeListener(_refrescar);
    super.dispose();
  }

  void _refrescar() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _exportarPdf(Riesgo riesgo) async {
    setState(() {
      _exportandoPdf = true;
    });

    try {
      final file = await RiesgoPdfService.generarRegistroPdf(riesgo: riesgo);
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('PDF generado en ${file.path.split('/').last}'),
        ),
      );
      await abrirArchivo(file.path);
    } finally {
      if (mounted) {
        setState(() {
          _exportandoPdf = false;
        });
      }
    }
  }

  Widget _buildFichaItem({
    required String titulo,
    required String valor,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Colors.white70,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            valor,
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

  Widget _buildGaleria(String titulo, List<String> paths) {
    if (paths.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1B1D2E),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 140,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: paths.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final path = paths[index];
              return ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: _buildImagenRiesgo(
                  path,
                  width: 180,
                  height: 140,
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildImagenRiesgo(
    String path, {
    required double width,
    required double height,
    BoxFit fit = BoxFit.cover,
  }) {
    Widget fallback() {
      return Container(
        width: width,
        height: height,
        color: const Color(0xFFF1F1F1),
        alignment: Alignment.center,
        child: const Text('Foto no disponible'),
      );
    }

    if (kIsWeb) {
      return Image.network(
        path,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => fallback(),
      );
    }

    return Image.file(
      File(path),
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, __, ___) => fallback(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final riesgo = _repository.obtenerPorId(widget.riesgoId);
    if (riesgo == null) {
      return const Scaffold(
        body: Center(
          child: Text('No se encontró el riesgo solicitado'),
        ),
      );
    }

    final colorNivel = switch (riesgo.nivel) {
      NivelRiesgo.bajo => const Color(0xFF4CAF50),
      NivelRiesgo.medio => const Color(0xFFF4B400),
      NivelRiesgo.alto => const Color(0xFFF57C00),
      NivelRiesgo.critico => const Color(0xFFD94B4B),
    };

    final registros = [
      ('ID Hallazgo', riesgo.id, const Color(0xFF0C5F79)),
      ('Area', riesgo.area, const Color(0xFF0C5F79)),
      ('Responsable', riesgo.responsable, const Color(0xFF0C5F79)),
      ('Gravedad', riesgo.nivel.etiqueta, colorNivel.withValues(alpha: 0.72)),
      ('Creacion', _formatFecha(riesgo.fecha), const Color(0xFF0C5F79)),
      (
        'Levantado',
        riesgo.estado == EstadoRiesgo.controlado ? 'Si' : 'No',
        riesgo.estado == EstadoRiesgo.controlado
            ? const Color(0xFF2E9E62)
            : const Color(0xFFF07A1A),
      ),
      ('Auditor', riesgo.registradoPor, const Color(0xFF0C5F79)),
      (
        'Fecha levantamiento',
        riesgo.fechaLevantamiento == null
            ? 'Pendiente'
            : _formatFecha(riesgo.fechaLevantamiento!),
        const Color(0xFF0C5F79),
      ),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F9),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        title: const Text('Registro del riesgo'),
        actions: [
          TextButton.icon(
            onPressed: _exportandoPdf ? null : () => _exportarPdf(riesgo),
            icon: _exportandoPdf
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.picture_as_pdf_outlined),
            label: const Text('Exportar'),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF3A4D78), Color(0xFF0B7C97)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth > 520;
                  final itemWidth = isWide
                      ? (constraints.maxWidth - 12) / 2
                      : constraints.maxWidth;

                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: registros
                        .map(
                          (item) => SizedBox(
                            width: itemWidth,
                            child: _buildFichaItem(
                              titulo: item.$1,
                              valor: item.$2,
                              color: item.$3,
                            ),
                          ),
                        )
                        .toList(),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Pregunta',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1B1D2E),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              riesgo.area,
              style: const TextStyle(fontSize: 15, color: Color(0xFF333333)),
            ),
            const SizedBox(height: 16),
            const Text(
              'Descripcion',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1B1D2E),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              riesgo.descripcion,
              style: const TextStyle(
                fontSize: 15,
                color: Color(0xFF333333),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Ubicacion',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1B1D2E),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              riesgo.ubicacion,
              style: const TextStyle(fontSize: 15, color: Color(0xFF333333)),
            ),
            const SizedBox(height: 16),
            const Text(
              'Accion inmediata',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1B1D2E),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              riesgo.accionInmediata,
              style: const TextStyle(
                fontSize: 15,
                color: Color(0xFF333333),
                height: 1.4,
              ),
            ),
            if (riesgo.tienePlanAccion) ...[
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF5FF),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFD7E4FF)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Gestión del levantamiento',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1F2E4D),
                      ),
                    ),
                    if (riesgo.fechaAccionTomada != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Fecha de gestión: ${_formatFecha(riesgo.fechaAccionTomada!)}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF334155),
                        ),
                      ),
                    ],
                    if (riesgo.usuarioComunicadoNombre.trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Se comunica a: ${riesgo.usuarioComunicadoNombre}'
                        '${riesgo.usuarioComunicadoRol.trim().isEmpty ? '' : ' · ${riesgo.usuarioComunicadoRol}'}',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF334155),
                        ),
                      ),
                    ],
                    if (riesgo.responsableLevantamientoNombre
                        .trim()
                        .isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Responsable del levantamiento: ${riesgo.responsableLevantamientoNombre}'
                        '${riesgo.responsableLevantamientoRol.trim().isEmpty ? '' : ' · ${riesgo.responsableLevantamientoRol}'}',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF334155),
                        ),
                      ),
                    ],
                    if (riesgo.accionDefinidaPor.trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Definido por: ${riesgo.accionDefinidaPor}',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF334155),
                        ),
                      ),
                    ],
                    if (riesgo.planAccion.trim().isNotEmpty) ...[
                      const SizedBox(height: 10),
                      const Text(
                        'Pasos a seguir',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1F2E4D),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        riesgo.planAccion,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF334155),
                          height: 1.4,
                        ),
                      ),
                    ],
                    if (riesgo.comentarioAccion.trim().isNotEmpty) ...[
                      const SizedBox(height: 10),
                      const Text(
                        'Comentario de coordinación',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1F2E4D),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        riesgo.comentarioAccion,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF334155),
                          height: 1.4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            if (riesgo.comentario.trim().isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text(
                'Comentario inicial',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1B1D2E),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                riesgo.comentario,
                style: const TextStyle(
                  fontSize: 15,
                  color: Color(0xFF333333),
                  height: 1.4,
                ),
              ),
            ],
            if (riesgo.comentarioLevantamiento.trim().isNotEmpty ||
                riesgo.fechaLevantamiento != null ||
                riesgo.evidenciaLevantamientoPaths.isNotEmpty) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDF8F1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFCFE8D7)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Levantamiento / cierre',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2E7D4F),
                      ),
                    ),
                    if (riesgo.fechaLevantamiento != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Fecha de levantamiento: ${_formatFecha(riesgo.fechaLevantamiento!)}',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF3F5F4D),
                        ),
                      ),
                    ],
                    if (riesgo.comentarioLevantamiento.trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        riesgo.comentarioLevantamiento,
                        style: const TextStyle(
                          fontSize: 15,
                          color: Color(0xFF3F5F4D),
                          height: 1.4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            _buildGaleria('Documentos del hallazgo', riesgo.fotoPaths),
            if (riesgo.fotoPaths.isNotEmpty) const SizedBox(height: 20),
            _buildGaleria(
              'Evidencia de levantamiento',
              riesgo.evidenciaLevantamientoPaths,
            ),
          ],
        ),
      ),
    );
  }

  String _formatFecha(DateTime fecha) {
    return '${fecha.day.toString().padLeft(2, '0')}/${fecha.month.toString().padLeft(2, '0')}/${fecha.year} ${fecha.hour.toString().padLeft(2, '0')}:${fecha.minute.toString().padLeft(2, '0')}';
  }
}
