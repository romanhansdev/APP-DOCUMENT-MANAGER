import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:open_file/open_file.dart';

import '../data/inspecciones_reportes_data.dart';
import '../data/prevencion_session.dart';
import '../models/inspeccion_reporte_model.dart';
import '../services/inspeccion_reporte_pdf_service.dart';
import 'nueva_inspeccion_reporte_page.dart';

enum FiltroInspeccion {
  todas,
  abiertas,
  seguimiento,
  cerradas,
}

class InspeccionesReportesPage extends StatefulWidget {
  const InspeccionesReportesPage({super.key});

  @override
  State<InspeccionesReportesPage> createState() =>
      _InspeccionesReportesPageState();
}

class _InspeccionesReportesPageState extends State<InspeccionesReportesPage> {
  final InspeccionesReportesRepository _repository =
      InspeccionesReportesRepository.instance;
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy - HH:mm');
  final GlobalKey _resultadosKey = GlobalKey();
  final ImagePicker _picker = ImagePicker();

  FiltroInspeccion _filtroSeleccionado = FiltroInspeccion.todas;
  bool _soloNoCerradas = false;
  bool _soloCriticas = false;
  bool _soloConEvidencia = false;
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

  List<InspeccionReporte> _inspeccionesBase() {
    final obraId = PrevencionSession.instance.obraActivaId;
    if (obraId == null) {
      return _repository.todas;
    }

    return _repository.obtenerPorObra(obraId);
  }

  List<InspeccionReporte> _inspeccionesFiltradas() {
    var inspecciones = switch (_filtroSeleccionado) {
      FiltroInspeccion.todas => _inspeccionesBase(),
      FiltroInspeccion.abiertas => _inspeccionesBase()
          .where((item) => item.estado == EstadoInspeccion.abierta)
          .toList(),
      FiltroInspeccion.seguimiento => _inspeccionesBase()
          .where((item) => item.estado == EstadoInspeccion.enSeguimiento)
          .toList(),
      FiltroInspeccion.cerradas => _inspeccionesBase()
          .where((item) => item.estado == EstadoInspeccion.cerrada)
          .toList(),
    };

    if (_soloNoCerradas) {
      inspecciones = inspecciones
          .where((item) => item.estado != EstadoInspeccion.cerrada)
          .toList();
    }

    if (_soloCriticas) {
      inspecciones = inspecciones
          .where((item) => item.resultado == ResultadoInspeccion.critica)
          .toList();
    }

    if (_soloConEvidencia) {
      inspecciones =
          inspecciones.where((item) => item.fotoPaths.isNotEmpty).toList();
    }

    return inspecciones;
  }

  void _aplicarResumenFiltro(VoidCallback actualizar) {
    setState(actualizar);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = _resultadosKey.currentContext;
      if (context != null) {
        Scrollable.ensureVisible(
          context,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
          alignment: 0.08,
        );
      }
    });
  }

  Future<void> _crearNuevaInspeccion() async {
    final nuevaInspeccion = await Navigator.push<InspeccionReporte>(
      context,
      MaterialPageRoute(
        builder: (_) => const NuevaInspeccionReportePage(),
      ),
    );

    if (nuevaInspeccion == null) {
      return;
    }

    _repository.agregarInspeccion(nuevaInspeccion);

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Inspección registrada correctamente'),
      ),
    );
  }

  Future<void> _confirmarEliminacion(InspeccionReporte inspeccion) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Eliminar inspección'),
        content: const Text(
          '¿Deseas eliminar este reporte? Esta acción no se puede deshacer.',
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
      _repository.eliminarInspeccion(inspeccion.id);
    }
  }

  Future<void> _cerrarReporteFormal(InspeccionReporte inspeccion) async {
    final comentarioController = TextEditingController();
    final evidenciaPaths = <String>[];
    var procesandoFoto = false;

    final resultado = await showDialog<_CierreInspeccionResult>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> agregarEvidencia(ImageSource source) async {
              setDialogState(() => procesandoFoto = true);
              try {
                final foto = await _picker.pickImage(
                  source: source,
                  imageQuality: 85,
                );
                if (foto != null) {
                  setDialogState(() => evidenciaPaths.add(foto.path));
                }
              } finally {
                if (context.mounted) {
                  setDialogState(() => procesandoFoto = false);
                }
              }
            }

            Future<void> seleccionarFuente() async {
              final source = await showModalBottomSheet<ImageSource>(
                context: context,
                backgroundColor: Colors.white,
                builder: (context) {
                  return SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ListTile(
                            leading: const Icon(Icons.camera_alt_outlined),
                            title: const Text('Tomar foto de cierre'),
                            onTap: () =>
                                Navigator.pop(context, ImageSource.camera),
                          ),
                          ListTile(
                            leading: const Icon(Icons.photo_library_outlined),
                            title: const Text('Elegir desde galería'),
                            onTap: () =>
                                Navigator.pop(context, ImageSource.gallery),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );

              if (source != null) {
                await agregarEvidencia(source);
              }
            }

            return AlertDialog(
              title: const Text('Cerrar reporte formal'),
              content: SizedBox(
                width: 520,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${inspeccion.id} · ${inspeccion.sector}',
                        style: const TextStyle(
                          color: Color(0xFF6B6B6B),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: comentarioController,
                        maxLines: 4,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          labelText: 'Comentario de cierre',
                          hintText:
                              'Describe qué se verificó, quién ejecutó el levantamiento y cómo queda cerrado.',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        onPressed: procesandoFoto ? null : seleccionarFuente,
                        icon: procesandoFoto
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.add_a_photo_outlined),
                        label: Text(
                          procesandoFoto
                              ? 'Procesando evidencia...'
                              : 'Adjuntar evidencia de cierre',
                        ),
                      ),
                      if (evidenciaPaths.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: evidenciaPaths
                              .map(
                                (path) => Chip(
                                  avatar: const Icon(Icons.photo_outlined,
                                      size: 18),
                                  label: Text(path.split('/').last),
                                  onDeleted: () {
                                    setDialogState(
                                      () => evidenciaPaths.remove(path),
                                    );
                                  },
                                ),
                              )
                              .toList(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    final comentario = comentarioController.text.trim();
                    if (comentario.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Ingresa el comentario de cierre del reporte.',
                          ),
                        ),
                      );
                      return;
                    }
                    Navigator.pop(
                      dialogContext,
                      _CierreInspeccionResult(
                        comentario: comentario,
                        evidenciaPaths: List<String>.from(evidenciaPaths),
                      ),
                    );
                  },
                  icon: const Icon(Icons.lock_outline),
                  label: const Text('Cerrar reporte'),
                ),
              ],
            );
          },
        );
      },
    );

    comentarioController.dispose();
    if (resultado == null) {
      return;
    }

    final usuario = PrevencionSession.instance.usuarioActivo;
    _repository.cerrarInspeccion(
      inspeccion.id,
      comentarioCierre: resultado.comentario,
      cerradoPor: usuario?.nombre ?? 'Usuario prevención',
      evidenciaCierrePaths: resultado.evidenciaPaths,
    );

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Reporte cerrado formalmente')),
    );
  }

  Future<void> _exportarPdf(InspeccionReporte inspeccion) async {
    if (_exportandoPdf) {
      return;
    }

    setState(() => _exportandoPdf = true);
    try {
      final file = await InspeccionReportePdfService.generarReportePdf(
        inspeccion: inspeccion,
      );
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PDF generado: ${file.path.split('/').last}')),
      );
      await OpenFile.open(file.path);
    } catch (_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo generar el PDF de la inspección.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _exportandoPdf = false);
      }
    }
  }

  Color _colorResultado(ResultadoInspeccion resultado) {
    switch (resultado) {
      case ResultadoInspeccion.conforme:
        return const Color(0xFF2E9E62);
      case ResultadoInspeccion.conObservaciones:
        return const Color(0xFFF4B400);
      case ResultadoInspeccion.critica:
        return const Color(0xFFD94B4B);
    }
  }

  IconData _iconoResultado(ResultadoInspeccion resultado) {
    switch (resultado) {
      case ResultadoInspeccion.conforme:
        return Icons.verified_outlined;
      case ResultadoInspeccion.conObservaciones:
        return Icons.report_problem_outlined;
      case ResultadoInspeccion.critica:
        return Icons.warning_amber_rounded;
    }
  }

  String _textoBotonEstado(EstadoInspeccion estado) {
    switch (estado) {
      case EstadoInspeccion.abierta:
        return 'Pasar a seguimiento';
      case EstadoInspeccion.enSeguimiento:
        return 'Cerrar reporte';
      case EstadoInspeccion.cerrada:
        return 'Cerrado';
    }
  }

  Color _colorEstado(EstadoInspeccion estado) {
    switch (estado) {
      case EstadoInspeccion.abierta:
        return const Color(0xFFEAF4FB);
      case EstadoInspeccion.enSeguimiento:
        return const Color(0xFFFFF2D8);
      case EstadoInspeccion.cerrada:
        return const Color(0xFFDAF4E4);
    }
  }

  Widget _buildResumenCard({
    required String titulo,
    required String valor,
    required Color color,
    required IconData icono,
    required VoidCallback onTap,
    bool isSelected = false,
  }) {
    return Material(
      color: isSelected ? color.withValues(alpha: 0.08) : Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icono, color: color),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      valor,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1F1F1F),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      titulo,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF6B6B6B),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                isSelected
                    ? Icons.radio_button_checked_rounded
                    : Icons.touch_app_outlined,
                size: 18,
                color: isSelected ? color : const Color(0xFF9A9A9A),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFiltroChip({
    required FiltroInspeccion filtro,
    required String label,
  }) {
    final isSelected = _filtroSeleccionado == filtro;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (_) {
          setState(() {
            _filtroSeleccionado = filtro;
            _soloNoCerradas = false;
            _soloCriticas = false;
            _soloConEvidencia = false;
          });
        },
        labelStyle: TextStyle(
          fontWeight: FontWeight.w600,
          color: isSelected ? Colors.white : const Color(0xFF444444),
        ),
        selectedColor: const Color(0xFF2980B9),
        backgroundColor: Colors.white,
        side: BorderSide(
          color: isSelected ? const Color(0xFF2980B9) : const Color(0xFFE2E2E2),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
    );
  }

  Widget _buildInfoPill({
    required IconData icono,
    required String texto,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F3F3),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 16, color: const Color(0xFF666666)),
          const SizedBox(width: 6),
          Text(
            texto,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF4A4A4A),
            ),
          ),
        ],
      ),
    );
  }

  int _checklistCumplido(List<ItemChecklistInspeccion> checklist) {
    return checklist.where((item) => item.cumplido).length;
  }

  Widget _buildInspeccionCard(InspeccionReporte inspeccion) {
    final colorResultado = _colorResultado(inspeccion.resultado);
    final checklistCumplido = _checklistCumplido(inspeccion.checklist);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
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
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: colorResultado.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  _iconoResultado(inspeccion.resultado),
                  color: colorResultado,
                  size: 28,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F3F3),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        inspeccion.id,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF5A5A5A),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      inspeccion.tipo.etiqueta,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1F1F1F),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${inspeccion.inspector} · ${inspeccion.sector}',
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF6B6B6B),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: colorResultado.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  inspeccion.resultado.etiqueta,
                  style: TextStyle(
                    color: colorResultado,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            inspeccion.descripcionGeneral,
            style: const TextStyle(
              fontSize: 15,
              color: Color(0xFF333333),
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8F8F8),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Acciones inmediatas',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: colorResultado,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  inspeccion.accionesInmediatas,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF444444),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          if (inspeccion.comentario.trim().isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F7FB),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Comentario',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: colorResultado,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    inspeccion.comentario,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF444444),
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildInfoPill(
                icono: Icons.fact_check_outlined,
                texto:
                    '$checklistCumplido/${inspeccion.checklist.length} checklist',
              ),
              _buildInfoPill(
                icono: Icons.badge_outlined,
                texto: inspeccion.registradoPor,
              ),
              _buildInfoPill(
                icono: Icons.schedule_outlined,
                texto: _dateFormat.format(inspeccion.fecha),
              ),
              _buildInfoPill(
                icono: Icons.photo_camera_back_outlined,
                texto: inspeccion.fotoPaths.isEmpty
                    ? 'Sin fotos'
                    : '${inspeccion.fotoPaths.length} foto(s)',
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: _colorEstado(inspeccion.estado),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  inspeccion.estado.etiqueta,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF333333),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFAFAFA),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE8E8E8)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: inspeccion.checklist
                  .map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            item.cumplido
                                ? Icons.check_circle_outline
                                : Icons.radio_button_unchecked,
                            size: 18,
                            color: item.cumplido
                                ? const Color(0xFF2E9E62)
                                : const Color(0xFF999999),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              item.titulo,
                              style: const TextStyle(
                                fontSize: 14,
                                color: Color(0xFF4A4A4A),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          if (inspeccion.fotoPaths.isNotEmpty) ...[
            const SizedBox(height: 14),
            SizedBox(
              height: 110,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: inspeccion.fotoPaths.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final fotoPath = inspeccion.fotoPaths[index];

                  return ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.file(
                      File(fotoPath),
                      width: 140,
                      height: 110,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) {
                        return Container(
                          width: 140,
                          height: 110,
                          color: const Color(0xFFF1F1F1),
                          alignment: Alignment.center,
                          child: const Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.broken_image_outlined,
                                color: Color(0xFF808080),
                              ),
                              SizedBox(height: 6),
                              Text(
                                'Foto no disponible',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF666666),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
          if (inspeccion.estado == EstadoInspeccion.cerrada ||
              inspeccion.comentarioCierre.trim().isNotEmpty ||
              inspeccion.evidenciaCierrePaths.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFEDF8F1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFCFE8D7)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Cierre formal',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF237A4B),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    inspeccion.comentarioCierre.trim().isEmpty
                        ? 'Reporte cerrado sin comentario registrado.'
                        : inspeccion.comentarioCierre,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF344437),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildInfoPill(
                        icono: Icons.verified_user_outlined,
                        texto: inspeccion.cerradoPor ?? 'Cierre registrado',
                      ),
                      _buildInfoPill(
                        icono: Icons.event_available_outlined,
                        texto: inspeccion.fechaCierre == null
                            ? 'Sin fecha de cierre'
                            : _dateFormat.format(inspeccion.fechaCierre!),
                      ),
                      _buildInfoPill(
                        icono: Icons.photo_library_outlined,
                        texto:
                            '${inspeccion.evidenciaCierrePaths.length} evidencia(s) cierre',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              SizedBox(
                width: 220,
                child: ElevatedButton.icon(
                  onPressed: inspeccion.estado == EstadoInspeccion.abierta
                      ? () => _repository.pasarASeguimiento(inspeccion.id)
                      : inspeccion.estado == EstadoInspeccion.enSeguimiento
                          ? () => _cerrarReporteFormal(inspeccion)
                          : null,
                  style: ElevatedButton.styleFrom(
                    elevation: 0,
                    backgroundColor: colorResultado,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: const Color(0xFFE4E4E4),
                    disabledForegroundColor: const Color(0xFF6F6F6F),
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: Icon(
                    inspeccion.estado == EstadoInspeccion.enSeguimiento
                        ? Icons.lock_outline
                        : Icons.task_alt_outlined,
                  ),
                  label: Text(_textoBotonEstado(inspeccion.estado)),
                ),
              ),
              SizedBox(
                width: 170,
                child: OutlinedButton.icon(
                  onPressed:
                      _exportandoPdf ? null : () => _exportarPdf(inspeccion),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF2980B9),
                    side: const BorderSide(color: Color(0xFF2980B9)),
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: _exportandoPdf
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.picture_as_pdf_outlined),
                  label: const Text('Exportar PDF'),
                ),
              ),
              IconButton(
                onPressed: () => _confirmarEliminacion(inspeccion),
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0xFFF3F3F3),
                  minimumSize: const Size(48, 48),
                ),
                icon: const Icon(
                  Icons.delete_outline,
                  color: Color(0xFF7A7A7A),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: const Column(
        children: [
          Icon(
            Icons.assignment_late_outlined,
            size: 42,
            color: Color(0xFF2980B9),
          ),
          SizedBox(height: 12),
          Text(
            'No hay inspecciones para este filtro',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1F1F1F),
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 8),
          Text(
            'Crea una nueva inspección o cambia el filtro para revisar otros reportes.',
            style: TextStyle(
              fontSize: 14,
              color: Color(0xFF6B6B6B),
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final obra = PrevencionSession.instance.obraActiva;
    final inspeccionesBase = _inspeccionesBase();
    final inspecciones = _inspeccionesFiltradas();
    final abiertas = inspeccionesBase
        .where((item) => item.estado != EstadoInspeccion.cerrada)
        .length;
    final criticas = inspeccionesBase
        .where((item) => item.resultado == ResultadoInspeccion.critica)
        .length;
    final conFotos =
        inspeccionesBase.where((item) => item.fotoPaths.isNotEmpty).length;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F4F7),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        title: const Text('Inspecciones y Reportes'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _crearNuevaInspeccion,
        backgroundColor: const Color(0xFF2980B9),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_task_outlined),
        label: const Text('Nueva inspección'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
          children: [
            const Text(
              'Inspecciones y reportes preventivos',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1F1F1F),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Lleva un historial independiente de revisiones por sector, con checklist, observaciones y evidencia fotográfica.',
              style: TextStyle(
                fontSize: 15,
                color: Color(0xFF6B6B6B),
                height: 1.4,
              ),
            ),
            if (obra != null) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE4E4E4)),
                ),
                child: Text(
                  'Obra activa: ${obra.nombre}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1F1F1F),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 22),
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth > 720;
                final cardWidth = isWide
                    ? (constraints.maxWidth - 12) / 2
                    : constraints.maxWidth;

                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SizedBox(
                      width: cardWidth,
                      child: _buildResumenCard(
                        titulo: 'Inspecciones registradas',
                        valor: inspeccionesBase.length.toString(),
                        color: const Color(0xFF2980B9),
                        icono: Icons.fact_check_outlined,
                        isSelected:
                            _filtroSeleccionado == FiltroInspeccion.todas &&
                                !_soloNoCerradas &&
                                !_soloCriticas &&
                                !_soloConEvidencia,
                        onTap: () {
                          _aplicarResumenFiltro(() {
                            _filtroSeleccionado = FiltroInspeccion.todas;
                            _soloNoCerradas = false;
                            _soloCriticas = false;
                            _soloConEvidencia = false;
                          });
                        },
                      ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      child: _buildResumenCard(
                        titulo: 'Abiertas o seguimiento',
                        valor: abiertas.toString(),
                        color: const Color(0xFFE67E22),
                        icono: Icons.pending_actions_outlined,
                        isSelected:
                            _filtroSeleccionado == FiltroInspeccion.todas &&
                                _soloNoCerradas &&
                                !_soloCriticas &&
                                !_soloConEvidencia,
                        onTap: () {
                          _aplicarResumenFiltro(() {
                            _filtroSeleccionado = FiltroInspeccion.todas;
                            _soloNoCerradas = true;
                            _soloCriticas = false;
                            _soloConEvidencia = false;
                          });
                        },
                      ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      child: _buildResumenCard(
                        titulo: 'Críticas',
                        valor: criticas.toString(),
                        color: const Color(0xFFD94B4B),
                        icono: Icons.priority_high_rounded,
                        isSelected:
                            _filtroSeleccionado == FiltroInspeccion.todas &&
                                !_soloNoCerradas &&
                                _soloCriticas &&
                                !_soloConEvidencia,
                        onTap: () {
                          _aplicarResumenFiltro(() {
                            _filtroSeleccionado = FiltroInspeccion.todas;
                            _soloNoCerradas = false;
                            _soloCriticas = true;
                            _soloConEvidencia = false;
                          });
                        },
                      ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      child: _buildResumenCard(
                        titulo: 'Con evidencia',
                        valor: conFotos.toString(),
                        color: const Color(0xFF2E9E62),
                        icono: Icons.photo_camera_back_outlined,
                        isSelected:
                            _filtroSeleccionado == FiltroInspeccion.todas &&
                                !_soloNoCerradas &&
                                !_soloCriticas &&
                                _soloConEvidencia,
                        onTap: () {
                          _aplicarResumenFiltro(() {
                            _filtroSeleccionado = FiltroInspeccion.todas;
                            _soloNoCerradas = false;
                            _soloCriticas = false;
                            _soloConEvidencia = true;
                          });
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 24),
            Container(key: _resultadosKey),
            const Text(
              'Estado de los reportes',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1F1F1F),
              ),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFiltroChip(
                    filtro: FiltroInspeccion.todas,
                    label: 'Todas',
                  ),
                  _buildFiltroChip(
                    filtro: FiltroInspeccion.abiertas,
                    label: 'Abiertas',
                  ),
                  _buildFiltroChip(
                    filtro: FiltroInspeccion.seguimiento,
                    label: 'Seguimiento',
                  ),
                  _buildFiltroChip(
                    filtro: FiltroInspeccion.cerradas,
                    label: 'Cerradas',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            if (inspecciones.isEmpty)
              _buildEmptyState()
            else
              ...inspecciones.map(_buildInspeccionCard),
          ],
        ),
      ),
    );
  }
}

class _CierreInspeccionResult {
  const _CierreInspeccionResult({
    required this.comentario,
    required this.evidenciaPaths,
  });

  final String comentario;
  final List<String> evidenciaPaths;
}
