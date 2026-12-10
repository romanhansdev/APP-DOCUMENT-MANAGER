import 'dart:io';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart';
import 'package:document_manager/core/platform/abrir_archivo.dart';

import '../../cumplimiento/cumplimiento_sesion.dart';
import '../../cumplimiento/widgets/dialogos.dart';
import '../../cumplimiento/widgets/requiere_sesion_empresa.dart';
import '../data/charlas_seguridad_data.dart';
import '../data/prevencion_session.dart';
import '../models/asistente_charla_model.dart';
import '../models/charla_seguridad_model.dart';
import '../models/usuario_prevencion_model.dart';
import '../services/charla_seguridad_pdf_service.dart';
import 'nueva_charla_seguridad_page.dart';

enum FiltroCharla {
  todas,
  pendientes,
  realizadas,
  cerradas,
}

enum FiltroPeriodoCharla {
  todas,
  hoy,
  semana,
}

enum FiltroEvidenciaCharla {
  todas,
  conEvidencia,
  sinEvidencia,
}

enum ModoCharlasSeguridad {
  operacion,
  historial,
}

class CharlasSeguridadPage extends StatefulWidget {
  const CharlasSeguridadPage({
    super.key,
    this.modo = ModoCharlasSeguridad.operacion,
  });

  final ModoCharlasSeguridad modo;

  @override
  State<CharlasSeguridadPage> createState() => _CharlasSeguridadPageState();
}

class _CharlasSeguridadPageState extends State<CharlasSeguridadPage> {
  final CharlasSeguridadRepository _repository =
      CharlasSeguridadRepository.instance;
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy - HH:mm');
  final TextEditingController _busquedaController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _resultadosKey = GlobalKey();
  final GlobalKey _estadoVacioKey = GlobalKey();

  FiltroCharla _filtroSeleccionado = FiltroCharla.todas;
  FiltroPeriodoCharla _filtroPeriodo = FiltroPeriodoCharla.todas;
  FiltroEvidenciaCharla _filtroEvidencia = FiltroEvidenciaCharla.todas;
  String _busqueda = '';
  String? _supervisorSeleccionado;
  String? _sectorSeleccionado;
  bool _exportandoPdf = false;

  @override
  void initState() {
    super.initState();
    _repository.addListener(_refrescarPantalla);
  }

  @override
  void dispose() {
    _repository.removeListener(_refrescarPantalla);
    _busquedaController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _refrescarPantalla() {
    if (mounted) {
      setState(() {});
    }
  }

  List<CharlaSeguridad> _charlasBase() {
    final obraId = PrevencionSession.instance.obraActivaId;
    final usuario = PrevencionSession.instance.usuarioActivo;
    final base =
        obraId == null ? _repository.todas : _repository.obtenerPorObra(obraId);

    if (usuario == null || usuario.rol != RolPrevencion.supervisor) {
      if (widget.modo == ModoCharlasSeguridad.historial) {
        return base
            .where((charla) => charla.estado != EstadoCharla.pendiente)
            .toList();
      }
      return base;
    }

    final asignadas = base
        .where(
          (charla) =>
              charla.supervisorId == usuario.id ||
              charla.supervisor == usuario.nombre,
        )
        .toList();

    if (widget.modo == ModoCharlasSeguridad.historial) {
      return asignadas
          .where((charla) => charla.estado != EstadoCharla.pendiente)
          .toList();
    }

    return asignadas
        .where((charla) => charla.estado == EstadoCharla.pendiente)
        .toList();
  }

  List<CharlaSeguridad> _charlasFiltradas() {
    return _charlasBase().where((charla) {
      final coincideEstado = switch (_filtroSeleccionado) {
        FiltroCharla.todas => true,
        FiltroCharla.pendientes => charla.estado == EstadoCharla.pendiente,
        FiltroCharla.realizadas => charla.estado == EstadoCharla.realizada,
        FiltroCharla.cerradas => charla.estado == EstadoCharla.cerrada,
      };

      final coincidePeriodo = switch (_filtroPeriodo) {
        FiltroPeriodoCharla.todas => true,
        FiltroPeriodoCharla.hoy => _esMismoDia(charla.fecha, DateTime.now()),
        FiltroPeriodoCharla.semana => _estaEnSemanaActual(charla.fecha),
      };

      final coincideEvidencia = switch (_filtroEvidencia) {
        FiltroEvidenciaCharla.todas => true,
        FiltroEvidenciaCharla.conEvidencia =>
          charla.tieneEvidenciaTerrenoCompleta,
        FiltroEvidenciaCharla.sinEvidencia =>
          !charla.tieneEvidenciaTerrenoCompleta,
      };

      final coincideSupervisor = _supervisorSeleccionado == null ||
          charla.supervisor == _supervisorSeleccionado;
      final coincideSector =
          _sectorSeleccionado == null || charla.sector == _sectorSeleccionado;
      final coincideBusqueda = _coincideBusqueda(charla, _busqueda);

      return coincideEstado &&
          coincidePeriodo &&
          coincideEvidencia &&
          coincideSupervisor &&
          coincideSector &&
          coincideBusqueda;
    }).toList();
  }

  void _aplicarResumenFiltro(VoidCallback actualizar) {
    setState(actualizar);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final destinoContext =
          _resultadosKey.currentContext ?? _estadoVacioKey.currentContext;
      if (destinoContext == null || !_scrollController.hasClients) {
        return;
      }

      final renderObject = destinoContext.findRenderObject();
      final viewport =
          renderObject == null ? null : RenderAbstractViewport.of(renderObject);
      if (renderObject == null || viewport == null) {
        return;
      }

      final offset = viewport.getOffsetToReveal(renderObject, 0).offset - 16;
      _scrollController.animateTo(
        offset.clamp(0.0, _scrollController.position.maxScrollExtent),
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    });
  }

  bool _esMismoDia(DateTime fechaA, DateTime fechaB) {
    return fechaA.year == fechaB.year &&
        fechaA.month == fechaB.month &&
        fechaA.day == fechaB.day;
  }

  bool _estaEnSemanaActual(DateTime fecha) {
    final ahora = DateTime.now();
    final inicioSemana = DateTime(
      ahora.year,
      ahora.month,
      ahora.day,
    ).subtract(Duration(days: ahora.weekday - 1));
    final finSemana = inicioSemana.add(const Duration(days: 7));

    return !fecha.isBefore(inicioSemana) && fecha.isBefore(finSemana);
  }

  String _normalizar(String valor) {
    const acentos = {
      'á': 'a',
      'é': 'e',
      'í': 'i',
      'ó': 'o',
      'ú': 'u',
      'Á': 'a',
      'É': 'e',
      'Í': 'i',
      'Ó': 'o',
      'Ú': 'u',
      'ñ': 'n',
      'Ñ': 'n',
    };

    final buffer = StringBuffer();
    for (final caracter in valor.split('')) {
      buffer.write(acentos[caracter] ?? caracter.toLowerCase());
    }
    return buffer.toString();
  }

  bool _coincideBusqueda(CharlaSeguridad charla, String busqueda) {
    final termino = _normalizar(busqueda.trim());
    if (termino.isEmpty) {
      return true;
    }

    final contenido = _normalizar([
      charla.id,
      charla.tema,
      charla.supervisor,
      charla.sector,
      charla.objetivo,
      charla.acuerdos,
      charla.registradoPor,
      ...charla.asistentesParaMostrar,
      ...charla.asistentesDetalle.map((asistente) => asistente.rut ?? ''),
      ...charla.riesgosClaves,
    ].join(' '));

    return contenido.contains(termino);
  }

  List<String> _supervisoresDisponibles(List<CharlaSeguridad> charlas) {
    final supervisores =
        charlas.map((charla) => charla.supervisor).toSet().toList()..sort();
    return supervisores;
  }

  List<String> _sectoresDisponibles(List<CharlaSeguridad> charlas) {
    final sectores = charlas.map((charla) => charla.sector).toSet().toList()
      ..sort();
    return sectores;
  }

  Future<void> _ejecutarCharlaPlanificada(CharlaSeguridad charla) async {
    final charlaEjecutada = await Navigator.push<CharlaSeguridad>(
      context,
      MaterialPageRoute(
        builder: (_) => NuevaCharlaSeguridadPage(
          charlaPlanificada: charla,
        ),
      ),
    );

    if (charlaEjecutada == null) {
      return;
    }

    _repository.actualizarCharla(charlaEjecutada);

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Charla planificada ejecutada correctamente'),
      ),
    );
  }

  Future<void> _anularCharla(CharlaSeguridad charla) async {
    if (charla.anulada) return;
    final motivo = await pedirMotivoAnulacion(context, que: 'la charla');
    if (motivo == null || !mounted) return;

    // Si la charla tiene firmas en el servidor, la anulación queda ahí también.
    final servidorId = charla.servidorId;
    if (servidorId != null) {
      if (!await asegurarSesionEmpresa(context)) return;
      final sesion = CumplimientoSesion.instance;
      try {
        await sesion.api.anularCharla(sesion.token!, servidorId, motivo);
      } catch (e) {
        sesion.manejarError(e);
        if (mounted) avisar(context, 'No se pudo anular en el servidor: $e');
        return;
      }
    }

    _repository.anularCharla(
      charla.id,
      motivo: motivo,
      usuario: PrevencionSession.instance.usuarioActivo?.nombre ?? '',
    );
    if (mounted) avisar(context, 'Charla anulada. Queda en el historial con su motivo.');
  }

  Future<void> _descargarCharlaPdf(CharlaSeguridad charla) async {
    if (_exportandoPdf) {
      return;
    }

    setState(() => _exportandoPdf = true);
    try {
      final file = await CharlaSeguridadPdfService.generarCharlaPdf(
        charla: charla,
      );
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Charla descargada: ${file.path.split('/').last}')),
      );
      await abrirArchivo(file.path);
    } catch (_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo descargar la charla en PDF.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _exportandoPdf = false);
      }
    }
  }

  void _abrirEvidencias(CharlaSeguridad charla) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        final firmados = charla.asistentesDetalle
            .where((asistente) => asistente.tieneFirmaDigital)
            .length;
        final pendientes = charla.totalAsistentes - firmados;

        return SafeArea(
          child: DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.82,
            minChildSize: 0.45,
            maxChildSize: 0.95,
            builder: (context, scrollController) {
              return ListView(
                controller: scrollController,
                padding: const EdgeInsets.all(20),
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3ECF7),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.folder_copy_outlined,
                          color: Color(0xFF1F2E4D),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Evidencias de charla',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF1B1D2E),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${charla.id} · ${charla.obraNombre}',
                              style: const TextStyle(
                                color: Color(0xFF666666),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildInfoPill(
                        icono: Icons.groups_outlined,
                        texto: '${charla.totalAsistentes} asistentes',
                      ),
                      _buildInfoPill(
                        icono: Icons.draw_outlined,
                        texto: '$firmados firmados',
                      ),
                      _buildInfoPill(
                        icono: Icons.pending_actions_outlined,
                        texto: '$pendientes pendientes',
                      ),
                      _buildInfoPill(
                        icono: Icons.photo_camera_back_outlined,
                        texto: charla.fotoPersonalPath == null
                            ? 'Sin foto personal'
                            : 'Foto personal cargada',
                      ),
                      _buildInfoPill(
                        icono: Icons.assignment_turned_in_outlined,
                        texto: charla.fotoRegistroFirmadoSegura == null
                            ? 'Sin foto papel'
                            : 'Foto papel cargada',
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _buildEvidenceSectionTitle(
                    icono: Icons.groups_outlined,
                    titulo: 'Foto del personal presente',
                  ),
                  const SizedBox(height: 10),
                  if (charla.fotoPersonalPath == null)
                    _buildEvidenceEmpty(
                      'Todavía no se adjuntó foto del personal presente.',
                    )
                  else
                    _buildEvidenceImage(charla.fotoPersonalPath!),
                  const SizedBox(height: 22),
                  _buildEvidenceSectionTitle(
                    icono: Icons.photo_camera_back_outlined,
                    titulo: 'Foto del registro firmado en terreno',
                  ),
                  const SizedBox(height: 10),
                  if (charla.fotoRegistroFirmadoSegura == null)
                    _buildEvidenceEmpty(
                      'Todavía no se adjuntó foto del papel firmado.',
                    )
                  else
                    _buildEvidenceImage(charla.fotoRegistroFirmadoSegura!),
                  const SizedBox(height: 22),
                  _buildEvidenceSectionTitle(
                    icono: Icons.draw_outlined,
                    titulo: 'Firmas digitales de asistentes',
                  ),
                  const SizedBox(height: 10),
                  if (charla.asistentesDetalle.isEmpty)
                    _buildEvidenceEmpty(
                      'Esta charla todavía no registra asistentes detallados.',
                    )
                  else
                    ...charla.asistentesDetalle.map(_buildFirmaTile),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildEvidenceSectionTitle({
    required IconData icono,
    required String titulo,
  }) {
    return Row(
      children: [
        Icon(icono, size: 20, color: const Color(0xFF1F2E4D)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            titulo,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1B1D2E),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEvidenceEmpty(String texto) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F7F7),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        texto,
        style: const TextStyle(color: Color(0xFF666666)),
      ),
    );
  }

  Widget _buildEvidenceImage(String source) {
    final image = source.startsWith('data:image/')
        ? Image.memory(
            base64Decode(source.split(',').last),
            width: double.infinity,
            height: 190,
            fit: BoxFit.contain,
          )
        : Image.file(
            File(source),
            width: double.infinity,
            height: 190,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) =>
                _buildEvidenceEmpty('No se pudo abrir esta imagen.'),
          );

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        color: const Color(0xFFF7F7F7),
        child: image,
      ),
    );
  }

  Widget _buildPreviewEvidenciaCard({
    required String titulo,
    required String path,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: Color(0xFF503A5D),
          ),
        ),
        const SizedBox(height: 8),
        _buildEvidenceImage(path),
      ],
    );
  }

  Widget _buildFirmaTile(AsistenteCharla asistente) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: asistente.tieneFirmaDigital
              ? const Color(0xFFB8DFC0)
              : const Color(0xFFE1E4EE),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                asistente.tieneFirmaDigital
                    ? Icons.verified_outlined
                    : Icons.pending_actions_outlined,
                color: asistente.tieneFirmaDigital
                    ? const Color(0xFF2E9E62)
                    : const Color(0xFFF07A1A),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      asistente.nombre,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1B1D2E),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (asistente.rut != null) asistente.rut!,
                        asistente.tipo.etiqueta,
                      ].join(' · '),
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF666666),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (asistente.tieneFirmaDigital) ...[
            const SizedBox(height: 12),
            _buildEvidenceImage(asistente.firmaPath!),
          ],
        ],
      ),
    );
  }

  IconData _iconoEstado(EstadoCharla estado) {
    switch (estado) {
      case EstadoCharla.pendiente:
        return Icons.schedule_outlined;
      case EstadoCharla.realizada:
        return Icons.campaign_outlined;
      case EstadoCharla.cerrada:
        return Icons.verified_outlined;
    }
  }

  String _textoBotonEstado(CharlaSeguridad charla) {
    if (charla.estado == EstadoCharla.pendiente &&
        charla.generadaDesdeProgramaSegura) {
      return 'Ejecutar charla';
    }

    final estado = charla.estado;
    switch (estado) {
      case EstadoCharla.pendiente:
        return 'Marcar realizada';
      case EstadoCharla.realizada:
        return 'Cerrar charla';
      case EstadoCharla.cerrada:
        return 'Cerrada';
    }
  }

  VoidCallback? _accionPrincipalCharla(CharlaSeguridad charla) {
    if (charla.estado == EstadoCharla.cerrada) {
      return null;
    }

    if (charla.estado == EstadoCharla.pendiente &&
        charla.generadaDesdeProgramaSegura) {
      return () => _ejecutarCharlaPlanificada(charla);
    }

    return () => _repository.avanzarEstado(charla.id);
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
                        color: Color(0xFF1B1D2E),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      titulo,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF6B7084),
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

  Widget _buildFiltroDropdown({
    required String label,
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String?>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE1E4EE)),
        ),
      ),
      items: [
        const DropdownMenuItem<String?>(
          value: null,
          child: Text(
            'Todos',
            overflow: TextOverflow.ellipsis,
          ),
        ),
        ...items.map(
          (item) => DropdownMenuItem<String?>(
            value: item,
            child: Text(
              item,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
      onChanged: onChanged,
    );
  }

  Widget _buildFiltroChip({
    required FiltroCharla filtro,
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
          });
        },
        labelStyle: TextStyle(
          fontWeight: FontWeight.w600,
          color: isSelected ? Colors.white : const Color(0xFF444444),
        ),
        selectedColor: const Color(0xFF1F2E4D),
        backgroundColor: Colors.white,
        side: BorderSide(
          color: isSelected ? const Color(0xFF1F2E4D) : const Color(0xFFE1E4EE),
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

  Widget _buildEtiquetasSeccion({
    required String titulo,
    required List<String> items,
    required Color color,
    required Color fondo,
  }) {
    if (items.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: items
                .map(
                  (item) => Chip(
                    label: Text(item),
                    backgroundColor: Colors.white,
                    labelStyle: const TextStyle(
                      color: Color(0xFF444444),
                    ),
                    side: BorderSide.none,
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildAlertaCard({
    required IconData icono,
    required Color color,
    required String titulo,
    required String descripcion,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icono, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1B1D2E),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  descripcion,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF5E5E5E),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCharlaCard(CharlaSeguridad charla) {
    final colorEstado = charla.estado == EstadoCharla.pendiente
        ? const Color(0xFFF07A1A)
        : charla.estado == EstadoCharla.realizada
            ? const Color(0xFF1F2E4D)
            : const Color(0xFF2E9E62);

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
                  color: colorEstado.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  _iconoEstado(charla.estado),
                  color: colorEstado,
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
                        charla.id,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF5A5A5A),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      charla.tema,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1B1D2E),
                      ),
                    ),
                    if (charla.categoria != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        charla.categoria!,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: colorEstado,
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      '${charla.supervisor} · ${charla.sector}',
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF6B7084),
                      ),
                    ),
                    if (charla.generadaDesdeProgramaSegura &&
                        charla.programaMensualNombre != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Planificada desde ${charla.programaMensualNombre}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF3A4D78),
                        ),
                      ),
                    ],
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
                  color: colorEstado.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  charla.estado.etiqueta,
                  style: TextStyle(
                    color: colorEstado,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            charla.objetivo,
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
              color: const Color(0xFFF7F8FB),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Acuerdos del día',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: colorEstado,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  charla.acuerdos,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF444444),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (charla.riesgosClaves.isNotEmpty) ...[
            _buildEtiquetasSeccion(
              titulo: 'Riesgos reforzados',
              items: charla.riesgosClaves,
              color: colorEstado,
              fondo: const Color(0xFFFFF7E8),
            ),
            const SizedBox(height: 14),
          ],
          if (charla.referenciasNormativas.isNotEmpty) ...[
            _buildEtiquetasSeccion(
              titulo: 'Referencias normativas',
              items: charla.referenciasNormativas,
              color: colorEstado,
              fondo: const Color(0xFFF7F4FB),
            ),
            const SizedBox(height: 14),
          ],
          if (charla.fuentesApoyo.isNotEmpty) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF7FBFF),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Fuentes de apoyo',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: colorEstado,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...charla.fuentesApoyo.map(
                    (fuente) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '• $fuente',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF444444),
                          height: 1.3,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildInfoPill(
                icono: Icons.groups_outlined,
                texto: '${charla.totalAsistentes} asistentes',
              ),
              if (charla.totalExtras > 0)
                _buildInfoPill(
                  icono: Icons.person_add_alt_1_outlined,
                  texto: '${charla.totalExtras} extra',
                ),
              if (charla.totalFirmasDigitales > 0)
                _buildInfoPill(
                  icono: Icons.draw_outlined,
                  texto: '${charla.totalFirmasDigitales} firmas',
                ),
              _buildInfoPill(
                icono: Icons.badge_outlined,
                texto: charla.registradoPor,
              ),
              _buildInfoPill(
                icono: Icons.schedule_outlined,
                texto: _dateFormat.format(charla.fecha),
              ),
              _buildInfoPill(
                icono: Icons.photo_camera_back_outlined,
                texto: charla.tieneEvidenciaTerrenoCompleta
                    ? 'Evidencia completa'
                    : 'Evidencia incompleta',
              ),
              if (charla.generadaDesdeProgramaSegura)
                _buildInfoPill(
                  icono: Icons.assignment_turned_in_outlined,
                  texto: 'Asignada por programa',
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (charla.totalAsistentes == 0 && charla.generadaDesdeProgramaSegura)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF7FBFF),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Text(
                'Esta charla fue cargada desde la planificación mensual y todavía no registra asistentes.',
                style: TextStyle(
                  fontSize: 13,
                  color: Color(0xFF46606F),
                  height: 1.35,
                ),
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: charla.asistentesParaMostrar
                  .map(
                    (asistente) => Chip(
                      label: Text(asistente),
                      backgroundColor: const Color(0xFFF3ECF7),
                      labelStyle: const TextStyle(
                        color: Color(0xFF503A5D),
                      ),
                    ),
                  )
                  .toList(),
            ),
          if (charla.fotoPersonalPath != null ||
              charla.fotoRegistroFirmadoSegura != null) ...[
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final ancho = constraints.maxWidth > 620
                    ? (constraints.maxWidth - 10) / 2
                    : constraints.maxWidth;
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    if (charla.fotoPersonalPath != null)
                      SizedBox(
                        width: ancho,
                        child: _buildPreviewEvidenciaCard(
                          titulo: 'Personal presente',
                          path: charla.fotoPersonalPath!,
                        ),
                      ),
                    if (charla.fotoRegistroFirmadoSegura != null)
                      SizedBox(
                        width: ancho,
                        child: _buildPreviewEvidenciaCard(
                          titulo: 'Registro firmado',
                          path: charla.fotoRegistroFirmadoSegura!,
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 680;
              final botones = [
                OutlinedButton.icon(
                  onPressed: () => _abrirEvidencias(charla),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF1F2E4D),
                    side: const BorderSide(color: Color(0xFFD8C4E6)),
                    minimumSize: const Size(double.infinity, 46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.folder_copy_outlined),
                  label: const Text('Ver evidencias y firmas'),
                ),
                OutlinedButton.icon(
                  onPressed:
                      _exportandoPdf ? null : () => _descargarCharlaPdf(charla),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF1F2E4D),
                    side: const BorderSide(color: Color(0xFFD8C4E6)),
                    minimumSize: const Size(double.infinity, 46),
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
                  label: const Text('Descargar PDF'),
                ),
              ];

              if (compact) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    botones.first,
                    const SizedBox(height: 10),
                    botones.last,
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(child: botones.first),
                  const SizedBox(width: 10),
                  Expanded(child: botones.last),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _accionPrincipalCharla(charla),
                  style: ElevatedButton.styleFrom(
                    elevation: 0,
                    backgroundColor: colorEstado,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: const Color(0xFFE1E4EE),
                    disabledForegroundColor: const Color(0xFF6F6F6F),
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.task_alt_outlined),
                  label: Text(_textoBotonEstado(charla)),
                ),
              ),
              const SizedBox(width: 10),
              IconButton(
                tooltip: charla.anulada
                    ? 'Anulada: ${charla.motivoAnulacion ?? ''}'
                    : 'Anular con motivo',
                onPressed: charla.anulada ? null : () => _anularCharla(charla),
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0xFFF3F3F3),
                  minimumSize: const Size(48, 48),
                ),
                icon: Icon(
                  charla.anulada ? Icons.block : Icons.block_outlined,
                  color: const Color(0xFF7A7A7A),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState({
    required bool esVistaControl,
  }) {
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
      child: Column(
        children: [
          const Icon(
            Icons.groups_2_outlined,
            size: 42,
            color: Color(0xFF1F2E4D),
          ),
          const SizedBox(height: 12),
          const Text(
            'No hay charlas para este filtro',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1B1D2E),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            esVistaControl
                ? 'Ajusta los filtros o la búsqueda para revisar el historial completo de la obra.'
                : 'Registra una nueva charla diaria o cambia el filtro para revisar otros registros.',
            style: const TextStyle(
              fontSize: 14,
              color: Color(0xFF6B7084),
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
    final session = PrevencionSession.instance;
    final obra = session.obraActiva;
    final usuario = session.usuarioActivo;
    final esHistorial = widget.modo == ModoCharlasSeguridad.historial;
    final esVistaControl = esHistorial ||
        (usuario != null && usuario.rol != RolPrevencion.supervisor);
    final charlasBase = _charlasBase();
    final charlas = _charlasFiltradas();
    final supervisoresDisponibles = _supervisoresDisponibles(charlasBase);
    final sectoresDisponibles = _sectoresDisponibles(charlasBase);
    final ahora = DateTime.now();
    final hoy = charlasBase.where((charla) {
      final fecha = charla.fecha;
      return fecha.year == ahora.year &&
          fecha.month == ahora.month &&
          fecha.day == ahora.day;
    }).length;
    final estaSemana =
        charlasBase.where((charla) => _estaEnSemanaActual(charla.fecha)).length;
    final pendientes = charlasBase
        .where((charla) => charla.estado == EstadoCharla.pendiente)
        .length;
    final sinEvidencia = charlasBase
        .where((charla) => !charla.tieneEvidenciaTerrenoCompleta)
        .length;
    final conEvidencia = charlasBase.length - sinEvidencia;
    final realizadasSinEvidencia = charlasBase
        .where((charla) =>
            charla.estado != EstadoCharla.pendiente &&
            !charla.tieneEvidenciaTerrenoCompleta)
        .length;
    final supervisoresObra = obra == null
        ? const <UsuarioPrevencion>[]
        : session.obtenerSupervisoresDeObra(obra.id);
    final supervisoresSinCharlaHoy = supervisoresObra.where((supervisor) {
      return !charlasBase.any(
        (charla) =>
            charla.supervisor == supervisor.nombre &&
            _esMismoDia(charla.fecha, ahora),
      );
    }).toList();

    final alertas = <Widget>[
      if (supervisoresSinCharlaHoy.isNotEmpty)
        _buildAlertaCard(
          icono: Icons.person_search_outlined,
          color: const Color(0xFFF07A1A),
          titulo: 'Supervisores sin charla hoy',
          descripcion:
              '${supervisoresSinCharlaHoy.map((item) => item.nombre).join(', ')} aún no registra charla en esta obra.',
        ),
      if (realizadasSinEvidencia > 0)
        _buildAlertaCard(
          icono: Icons.photo_camera_back_outlined,
          color: const Color(0xFFD94B4B),
          titulo: 'Charlas con evidencia incompleta',
          descripcion:
              '$realizadasSinEvidencia charla(s) realizada(s) o cerrada(s) no tienen foto del personal y registro físico firmado.',
        ),
      if (pendientes > 0)
        _buildAlertaCard(
          icono: Icons.pending_actions_outlined,
          color: const Color(0xFF1F2E4D),
          titulo: 'Charlas pendientes de cierre',
          descripcion:
              'Hay $pendientes charla(s) que todavía no terminan su ciclo de seguimiento.',
        ),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F9),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        title: Text(
          esHistorial
              ? 'Charlas realizadas'
              : esVistaControl
                  ? 'Historial de Charlas'
                  : 'Charlas de Seguridad',
        ),
      ),
      floatingActionButton: null,
      body: SafeArea(
        child: ListView(
          controller: _scrollController,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
          children: [
            Text(
              esHistorial
                  ? 'Charlas realizadas'
                  : esVistaControl
                      ? 'Historial de charlas por obra'
                      : 'Mis charlas diarias',
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1B1D2E),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              esHistorial
                  ? 'Revisa las charlas ya ejecutadas, su asistencia, firmas, evidencia de terreno y PDF asociado.'
                  : esVistaControl
                      ? 'Revisa todas las charlas ejecutadas en la obra, detecta pendientes y controla evidencia, supervisores y sectores desde una sola vista.'
                      : 'Ejecuta las charlas que el prevencionista dejó planificadas para la obra. Confirma asistencia, extras, firmas y evidencia del turno.',
              style: const TextStyle(
                fontSize: 15,
                color: Color(0xFF6B7084),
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
                  border: Border.all(color: const Color(0xFFE1E4EE)),
                ),
                child: Text(
                  'Obra activa: ${obra.nombre}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1B1D2E),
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
                        titulo: 'Charlas registradas',
                        valor: charlasBase.length.toString(),
                        color: const Color(0xFF2980B9),
                        icono: Icons.menu_book_outlined,
                        isSelected: _filtroSeleccionado == FiltroCharla.todas &&
                            _filtroPeriodo == FiltroPeriodoCharla.todas &&
                            _filtroEvidencia == FiltroEvidenciaCharla.todas,
                        onTap: () {
                          _aplicarResumenFiltro(() {
                            _filtroSeleccionado = FiltroCharla.todas;
                            _filtroPeriodo = FiltroPeriodoCharla.todas;
                            _filtroEvidencia = FiltroEvidenciaCharla.todas;
                          });
                        },
                      ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      child: _buildResumenCard(
                        titulo: 'Charlas de hoy',
                        valor: hoy.toString(),
                        color: const Color(0xFF1F2E4D),
                        icono: Icons.today_outlined,
                        isSelected: _filtroSeleccionado == FiltroCharla.todas &&
                            _filtroPeriodo == FiltroPeriodoCharla.hoy &&
                            _filtroEvidencia == FiltroEvidenciaCharla.todas,
                        onTap: () {
                          _aplicarResumenFiltro(() {
                            _filtroSeleccionado = FiltroCharla.todas;
                            _filtroPeriodo = FiltroPeriodoCharla.hoy;
                            _filtroEvidencia = FiltroEvidenciaCharla.todas;
                          });
                        },
                      ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      child: _buildResumenCard(
                        titulo: 'Esta semana',
                        valor: estaSemana.toString(),
                        color: const Color(0xFFF07A1A),
                        icono: Icons.date_range_outlined,
                        isSelected: _filtroSeleccionado == FiltroCharla.todas &&
                            _filtroPeriodo == FiltroPeriodoCharla.semana &&
                            _filtroEvidencia == FiltroEvidenciaCharla.todas,
                        onTap: () {
                          _aplicarResumenFiltro(() {
                            _filtroSeleccionado = FiltroCharla.todas;
                            _filtroPeriodo = FiltroPeriodoCharla.semana;
                            _filtroEvidencia = FiltroEvidenciaCharla.todas;
                          });
                        },
                      ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      child: _buildResumenCard(
                        titulo: 'Sin evidencia',
                        valor: sinEvidencia.toString(),
                        color: const Color(0xFF2E9E62),
                        icono: Icons.no_photography_outlined,
                        isSelected: _filtroSeleccionado == FiltroCharla.todas &&
                            _filtroPeriodo == FiltroPeriodoCharla.todas &&
                            _filtroEvidencia ==
                                FiltroEvidenciaCharla.sinEvidencia,
                        onTap: () {
                          _aplicarResumenFiltro(() {
                            _filtroSeleccionado = FiltroCharla.todas;
                            _filtroPeriodo = FiltroPeriodoCharla.todas;
                            _filtroEvidencia =
                                FiltroEvidenciaCharla.sinEvidencia;
                          });
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 24),
            const Text(
              'Búsqueda y filtros',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1B1D2E),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _busquedaController,
              onChanged: (value) {
                setState(() {
                  _busqueda = value;
                });
              },
              decoration: InputDecoration(
                hintText: 'Buscar por tema, supervisor, sector o asistente',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _busqueda.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _busquedaController.clear();
                          setState(() {
                            _busqueda = '';
                          });
                        },
                        icon: const Icon(Icons.close),
                      ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: Color(0xFFE1E4EE)),
                ),
              ),
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth > 720;
                final itemWidth = isWide
                    ? (constraints.maxWidth - 12) / 2
                    : constraints.maxWidth;

                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SizedBox(
                      width: itemWidth,
                      child: _buildFiltroDropdown(
                        label: 'Supervisor',
                        value: _supervisorSeleccionado,
                        items: supervisoresDisponibles,
                        onChanged: (value) {
                          setState(() {
                            _supervisorSeleccionado = value;
                          });
                        },
                      ),
                    ),
                    SizedBox(
                      width: itemWidth,
                      child: _buildFiltroDropdown(
                        label: 'Sector',
                        value: _sectorSeleccionado,
                        items: sectoresDisponibles,
                        onChanged: (value) {
                          setState(() {
                            _sectorSeleccionado = value;
                          });
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 14),
            const Text(
              'Estado',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1B1D2E),
              ),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFiltroChip(
                    filtro: FiltroCharla.todas,
                    label: 'Todas',
                  ),
                  _buildFiltroChip(
                    filtro: FiltroCharla.pendientes,
                    label: 'Pendientes',
                  ),
                  _buildFiltroChip(
                    filtro: FiltroCharla.realizadas,
                    label: 'Realizadas',
                  ),
                  _buildFiltroChip(
                    filtro: FiltroCharla.cerradas,
                    label: 'Cerradas',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Periodo',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1B1D2E),
              ),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: const Text('Todo el historial'),
                      selected: _filtroPeriodo == FiltroPeriodoCharla.todas,
                      onSelected: (_) {
                        setState(() {
                          _filtroPeriodo = FiltroPeriodoCharla.todas;
                        });
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: const Text('Solo hoy'),
                      selected: _filtroPeriodo == FiltroPeriodoCharla.hoy,
                      onSelected: (_) {
                        setState(() {
                          _filtroPeriodo = FiltroPeriodoCharla.hoy;
                        });
                      },
                    ),
                  ),
                  ChoiceChip(
                    label: const Text('Esta semana'),
                    selected: _filtroPeriodo == FiltroPeriodoCharla.semana,
                    onSelected: (_) {
                      setState(() {
                        _filtroPeriodo = FiltroPeriodoCharla.semana;
                      });
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Evidencia',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1B1D2E),
              ),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: const Text('Todas'),
                      selected: _filtroEvidencia == FiltroEvidenciaCharla.todas,
                      onSelected: (_) {
                        setState(() {
                          _filtroEvidencia = FiltroEvidenciaCharla.todas;
                        });
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text('Con evidencia ($conEvidencia)'),
                      selected: _filtroEvidencia ==
                          FiltroEvidenciaCharla.conEvidencia,
                      onSelected: (_) {
                        setState(() {
                          _filtroEvidencia = FiltroEvidenciaCharla.conEvidencia;
                        });
                      },
                    ),
                  ),
                  ChoiceChip(
                    label: Text('Sin evidencia ($sinEvidencia)'),
                    selected:
                        _filtroEvidencia == FiltroEvidenciaCharla.sinEvidencia,
                    onSelected: (_) {
                      setState(() {
                        _filtroEvidencia = FiltroEvidenciaCharla.sinEvidencia;
                      });
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Container(
              key: _resultadosKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Resultados del historial',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1B1D2E),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE1E4EE)),
                    ),
                    child: Text(
                      'Mostrando ${charlas.length} de ${charlasBase.length} charla(s) del historial.',
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF4A4A4A),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            if (charlas.isEmpty)
              Container(
                key: _estadoVacioKey,
                child: _buildEmptyState(esVistaControl: esVistaControl),
              )
            else
              ...charlas.map(_buildCharlaCard),
            if (esVistaControl && alertas.isNotEmpty) ...[
              const SizedBox(height: 24),
              const Text(
                'Alertas del historial',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1B1D2E),
                ),
              ),
              const SizedBox(height: 12),
              ...alertas.map(
                (alerta) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: alerta,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
