import 'package:flutter/material.dart';

import '../../core/platform/pdf_exporter.dart';
import '../models/casa_model.dart';
import '../models/observacion_model.dart';
import '../repositories/observaciones_repository.dart';
import '../services/calidad_observaciones_pdf_service.dart';

/// =======================================
/// PANTALLA: OBSERVACIONES POR CASA
/// =======================================
///
/// Esta pantalla muestra las observaciones registradas
/// para una vivienda específica.
///
/// Las observaciones se obtienen desde el repositorio compartido,
/// por lo tanto ya no dependen de una lista local de texto.
///
class ObservacionesPage extends StatefulWidget {
  const ObservacionesPage({super.key});

  @override
  State<ObservacionesPage> createState() => _ObservacionesPageState();
}

class _ObservacionesPageState extends State<ObservacionesPage> {
  final ObservacionesRepository _repository = ObservacionesRepository.instance;
  bool _exportandoPdf = false;

  @override
  void initState() {
    super.initState();
    _repository.addListener(_refrescarPantalla);
  }

  @override
  void dispose() {
    _repository.removeListener(_refrescarPantalla);
    super.dispose();
  }

  void _refrescarPantalla() {
    if (mounted) {
      setState(() {});
    }
  }

  String _formatearFecha(DateTime fecha) {
    final dia = fecha.day.toString().padLeft(2, '0');
    final mes = fecha.month.toString().padLeft(2, '0');
    final anio = fecha.year.toString();
    final hora = fecha.hour.toString().padLeft(2, '0');
    final minuto = fecha.minute.toString().padLeft(2, '0');

    return '$dia/$mes/$anio $hora:$minuto';
  }

  String _textoEstado(EstadoObservacion estado) {
    switch (estado) {
      case EstadoObservacion.pendiente:
        return 'Pendiente';
      case EstadoObservacion.enProceso:
        return 'En proceso';
      case EstadoObservacion.levantada:
        return 'Levantada';
    }
  }

  Color _colorEstado(EstadoObservacion estado) {
    switch (estado) {
      case EstadoObservacion.pendiente:
        return const Color(0x80FF3B30);
      case EstadoObservacion.enProceso:
        return const Color(0x80FF9F0A);
      case EstadoObservacion.levantada:
        return const Color(0x8034C759);
    }
  }

  EstadoObservacion _siguienteEstado(EstadoObservacion estado) {
    switch (estado) {
      case EstadoObservacion.pendiente:
        return EstadoObservacion.enProceso;
      case EstadoObservacion.enProceso:
        return EstadoObservacion.levantada;
      case EstadoObservacion.levantada:
        return EstadoObservacion.pendiente;
    }
  }

  String _textoBotonEstado(EstadoObservacion estado) {
    switch (estado) {
      case EstadoObservacion.pendiente:
        return 'Marcar en proceso';
      case EstadoObservacion.enProceso:
        return 'Marcar levantada';
      case EstadoObservacion.levantada:
        return 'Volver a pendiente';
    }
  }

  void _toggleEstadoObservacion(ObservacionCalidad observacion) {
    _repository.actualizarEstado(
      observacionId: observacion.id,
      nuevoEstado: _siguienteEstado(observacion.estado),
    );
  }

  Future<void> _exportarPdf(CasaModel casa) async {
    final messenger = ScaffoldMessenger.of(context);

    setState(() {
      _exportandoPdf = true;
    });

    try {
      final observaciones = _repository.obtenerPorCasa(casa.id);
      final bytes = await CalidadObservacionesPdfService.generarPdfCasa(
        casa: casa,
        observaciones: observaciones,
      );

      if (!mounted) return;

      await exportPdfBytes(
        bytes: bytes,
        filename: CalidadObservacionesPdfService.nombreArchivoCasa(casa),
      );
      messenger.showSnackBar(
        const SnackBar(
          content: Text('PDF generado con las observaciones de la casa.'),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(
          content: Text('No se pudo generar el PDF de observaciones.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _exportandoPdf = false;
        });
      }
    }
  }

  Future<void> _confirmarEliminacion(ObservacionCalidad observacion) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Eliminar observación'),
        content: const Text(
          '¿Deseas eliminar esta observación? Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmar == true) {
      _repository.eliminarObservacion(observacion.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final casa = ModalRoute.of(context)!.settings.arguments as CasaModel;
    final observacionesCasa = _repository.obtenerPorCasa(casa.id);

    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F7),
      appBar: AppBar(
        title: Text('Observaciones - ${casa.nombre}'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              onPressed: _exportandoPdf ? null : () => _exportarPdf(casa),
              icon: _exportandoPdf
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.picture_as_pdf_outlined),
              label: const Text('PDF'),
            ),
          ),
        ],
      ),
      body: observacionesCasa.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Aún no hay observaciones registradas para esta casa.',
                      style: TextStyle(
                        fontSize: 15,
                        color: Colors.black54,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed:
                          _exportandoPdf ? null : () => _exportarPdf(casa),
                      icon: _exportandoPdf
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.picture_as_pdf_outlined),
                      label: const Text('Exportar PDF'),
                    ),
                  ],
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: observacionesCasa.length,
              itemBuilder: (context, index) {
                final observacion = observacionesCasa[index];

                return Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE5E5EA),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.construction_outlined,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  observacion.elementoCodigo,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${observacion.sector} · ${observacion.cara}',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Colors.black87,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  observacion.espacioNombre
                                              ?.trim()
                                              .isNotEmpty ==
                                          true
                                      ? '${observacion.partidaNombre} · ${observacion.nivelEtiqueta} · ${observacion.espacioNombre}'
                                      : '${observacion.partidaNombre} · ${observacion.nivelEtiqueta}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Colors.black54,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: _colorEstado(observacion.estado),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _textoEstado(observacion.estado),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        observacion.descripcion,
                        style: const TextStyle(
                          fontSize: 15,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF2F2F7),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.black12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Fecha: ${_formatearFecha(observacion.fechaCreacion)}',
                              style: const TextStyle(fontSize: 13),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Creada por: ${observacion.creadaPor ?? 'Sin usuario'}',
                              style: const TextStyle(fontSize: 13),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              observacion.fotoPath == null
                                  ? 'Foto: no adjunta'
                                  : 'Foto: adjunta',
                              style: const TextStyle(fontSize: 13),
                            ),
                            if (observacion.fechaLevantamiento != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                'Levantada: ${_formatearFecha(observacion.fechaLevantamiento!)}',
                                style: const TextStyle(fontSize: 13),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () =>
                                  _toggleEstadoObservacion(observacion),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.black,
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 13),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: Text(
                                _textoBotonEstado(observacion.estado),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          IconButton(
                            onPressed: () => _confirmarEliminacion(observacion),
                            icon: const Icon(Icons.delete_outline),
                            tooltip: 'Eliminar observación',
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
