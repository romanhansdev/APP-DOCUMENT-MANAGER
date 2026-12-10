import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../cumplimiento/widgets/dialogos.dart';
import '../data/prevencion_session.dart';
import '../data/riesgos_data.dart';
import '../models/riesgo_model.dart';
import '../models/usuario_prevencion_model.dart';
import '../services/riesgo_pdf_service.dart';
import 'riesgo_detalle_page.dart';
import 'nuevo_riesgo_page.dart';
import 'package:document_manager/core/platform/escritorio.dart';

enum FiltroRiesgo {
  todos,
  pendientes,
  enRevision,
  controlados,
}

class RiesgosPage extends StatefulWidget {
  const RiesgosPage({super.key});

  @override
  State<RiesgosPage> createState() => _RiesgosPageState();
}

class _RiesgosPageState extends State<RiesgosPage> {
  final RiesgosRepository _repository = RiesgosRepository.instance;
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy - HH:mm');
  final ImagePicker _picker = ImagePicker();
  final GlobalKey _resultadosKey = GlobalKey();

  FiltroRiesgo _filtroSeleccionado = FiltroRiesgo.todos;
  bool _soloPendientesORevision = false;
  bool _soloAltosCriticos = false;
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

  Widget _buildImagenRiesgo(
    String path, {
    required double width,
    required double height,
    BoxFit fit = BoxFit.cover,
    Widget Function()? errorBuilder,
  }) {
    final fallback = errorBuilder?.call() ??
        Container(
          width: width,
          height: height,
          color: const Color(0xFFF1F1F1),
          alignment: Alignment.center,
          child: const Text('Foto no disponible'),
        );

    if (kIsWeb) {
      return Image.network(
        path,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => fallback,
      );
    }

    return Image.file(
      File(path),
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, __, ___) => fallback,
    );
  }

  List<Riesgo> _riesgosBase() {
    final obraId = PrevencionSession.instance.obraActivaId;
    if (obraId == null) {
      return _repository.todos;
    }

    return _repository.obtenerPorObra(obraId);
  }

  List<Riesgo> _riesgosFiltrados() {
    var riesgos = switch (_filtroSeleccionado) {
      FiltroRiesgo.todos => _riesgosBase(),
      FiltroRiesgo.pendientes => _riesgosBase()
          .where((riesgo) => riesgo.estado == EstadoRiesgo.pendiente)
          .toList(),
      FiltroRiesgo.enRevision => _riesgosBase()
          .where((riesgo) => riesgo.estado == EstadoRiesgo.enRevision)
          .toList(),
      FiltroRiesgo.controlados => _riesgosBase()
          .where((riesgo) => riesgo.estado == EstadoRiesgo.controlado)
          .toList(),
    };

    if (_soloPendientesORevision) {
      riesgos = riesgos
          .where((riesgo) => riesgo.estado != EstadoRiesgo.controlado)
          .toList();
    }

    if (!_soloAltosCriticos) {
      return riesgos;
    }

    return riesgos
        .where(
          (riesgo) =>
              riesgo.nivel == NivelRiesgo.alto ||
              riesgo.nivel == NivelRiesgo.critico,
        )
        .toList();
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

  Future<void> _crearNuevoRiesgo() async {
    final nuevoRiesgo = await Navigator.push<Riesgo>(
      context,
      MaterialPageRoute(
        builder: (_) => const NuevoRiesgoPage(),
      ),
    );

    if (nuevoRiesgo == null) {
      return;
    }

    _repository.agregarRiesgo(nuevoRiesgo);

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Riesgo registrado correctamente'),
      ),
    );
  }

  Future<void> _exportarReporteFiltrado() async {
    final obra = PrevencionSession.instance.obraActiva;
    final riesgos = _riesgosFiltrados();

    setState(() {
      _exportandoPdf = true;
    });

    try {
      final file = await RiesgoPdfService.generarConsolidadoPdf(
        riesgos: riesgos,
        obraNombre: obra?.nombre ?? 'Todas las obras',
      );

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Reporte PDF generado: ${file.path.split('/').last}'),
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

  Future<void> _anularRiesgo(Riesgo riesgo) async {
    if (riesgo.anulado) return;
    final motivo = await pedirMotivoAnulacion(context, que: 'el riesgo');
    if (motivo == null || !mounted) return;
    _repository.anularRiesgo(
      riesgo.id,
      motivo: motivo,
      usuario: PrevencionSession.instance.usuarioActivo?.nombre ?? '',
    );
    avisar(context, 'Riesgo anulado. Queda en el historial con su motivo.');
  }

  Future<void> _avanzarEstadoRiesgo(Riesgo riesgo) async {
    if (riesgo.estado == EstadoRiesgo.controlado) {
      return;
    }

    if (riesgo.estado == EstadoRiesgo.pendiente) {
      await _tomarAccionInicial(riesgo);
      return;
    }

    final comentarioController = TextEditingController(
      text: riesgo.comentarioLevantamiento,
    );
    final evidenciaPaths =
        List<String>.from(riesgo.evidenciaLevantamientoPaths);
    var procesandoFoto = false;

    Future<void> agregarFoto(
      StateSetter setSheetState,
      ImageSource source,
    ) async {
      setSheetState(() {
        procesandoFoto = true;
      });

      try {
        final foto = await _picker.pickImage(
          source: fuenteImagenSegura(source),
          imageQuality: 85,
        );

        if (foto == null) {
          return;
        }

        setSheetState(() {
          evidenciaPaths.add(foto.path);
        });
      } finally {
        setSheetState(() {
          procesandoFoto = false;
        });
      }
    }

    Future<void> seleccionarFuenteFoto(StateSetter setSheetState) async {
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
                    title: const Text('Tomar foto'),
                    onTap: () => Navigator.pop(context, ImageSource.camera),
                  ),
                  ListTile(
                    leading: const Icon(Icons.photo_library_outlined),
                    title: const Text('Elegir desde galería'),
                    onTap: () => Navigator.pop(context, ImageSource.gallery),
                  ),
                ],
              ),
            ),
          );
        },
      );

      if (source == null) {
        return;
      }

      await agregarFoto(setSheetState, source);
    }

    final confirmar = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Levantar riesgo con evidencia',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1B1D2E),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Para marcarlo como levantado, debes dejar al menos una foto del levantamiento real en terreno.',
                      style: TextStyle(
                        fontSize: 14,
                        color: Color(0xFF6B7084),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: procesandoFoto
                          ? null
                          : () => seleccionarFuenteFoto(setSheetState),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFD94B4B),
                        side: const BorderSide(color: Color(0xFFD94B4B)),
                        minimumSize: const Size(double.infinity, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: procesandoFoto
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.add_a_photo_outlined),
                      label: Text(
                        evidenciaPaths.isEmpty
                            ? 'Agregar evidencia obligatoria'
                            : 'Agregar otra foto',
                      ),
                    ),
                    if (evidenciaPaths.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 110,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: evidenciaPaths.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(width: 10),
                          itemBuilder: (context, index) {
                            final fotoPath = evidenciaPaths[index];

                            return Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: _buildImagenRiesgo(
                                    fotoPath,
                                    width: 140,
                                    height: 110,
                                  ),
                                ),
                                Positioned(
                                  top: 6,
                                  right: 6,
                                  child: GestureDetector(
                                    onTap: () {
                                      setSheetState(() {
                                        evidenciaPaths.removeAt(index);
                                      });
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: const BoxDecoration(
                                        color: Colors.black54,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.close,
                                        size: 16,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    TextField(
                      controller: comentarioController,
                      minLines: 3,
                      maxLines: 4,
                      decoration: InputDecoration(
                        labelText: 'Comentario de levantamiento',
                        hintText:
                            'Ej: Se instaló la barrera, se retiró el riesgo y se verificó el cierre.',
                        filled: true,
                        fillColor: const Color(0xFFF7F8FB),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: Color(0xFFE1E4EE),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('Cancelar'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              if (evidenciaPaths.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Debes adjuntar al menos una foto del levantamiento',
                                    ),
                                  ),
                                );
                                return;
                              }

                              Navigator.pop(context, true);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFD94B4B),
                              foregroundColor: Colors.white,
                              minimumSize: const Size.fromHeight(48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: const Icon(Icons.verified_outlined),
                            label: const Text('Levantar riesgo'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (confirmar == true) {
      _repository.avanzarEstado(
        riesgo.id,
        evidenciaLevantamientoPaths: evidenciaPaths,
        comentarioLevantamiento: comentarioController.text.trim(),
        fechaLevantamiento: DateTime.now(),
      );
    }

    comentarioController.dispose();
  }

  Future<void> _tomarAccionInicial(Riesgo riesgo) async {
    final session = PrevencionSession.instance;
    final usuario = session.usuarioActivo;
    final obra = session.obraActiva;

    if (usuario == null || obra == null) {
      return;
    }

    final planController = TextEditingController(text: riesgo.planAccion);
    final comentarioController = TextEditingController(
      text: riesgo.comentarioAccion,
    );

    final supervisores = session.obtenerSupervisoresDeObra(obra.id);
    final prevencionista = session.obtenerPrevencionistaDeObra(obra.id);
    final responsablesDisponibles = switch (usuario.rol) {
      RolPrevencion.jefePrevencion => prevencionista == null
          ? <UsuarioPrevencion>[]
          : <UsuarioPrevencion>[prevencionista],
      RolPrevencion.prevencionista => <UsuarioPrevencion>[
          usuario,
          ...supervisores.where((item) => item.id != usuario.id),
        ],
      RolPrevencion.supervisor => <UsuarioPrevencion>[usuario],
    };

    final comunicadosDisponibles = switch (usuario.rol) {
      RolPrevencion.jefePrevencion => prevencionista == null
          ? <UsuarioPrevencion>[]
          : <UsuarioPrevencion>[prevencionista],
      RolPrevencion.prevencionista => <UsuarioPrevencion>[
          usuario,
          ...supervisores.where((item) => item.id != usuario.id),
        ],
      RolPrevencion.supervisor => <UsuarioPrevencion>[usuario],
    };

    UsuarioPrevencion? responsableInicial;
    UsuarioPrevencion? comunicadoInicial;

    if (riesgo.responsableLevantamientoId != null) {
      responsableInicial =
          responsablesDisponibles.cast<UsuarioPrevencion?>().firstWhere(
                (item) => item?.id == riesgo.responsableLevantamientoId,
                orElse: () => null,
              );
    }

    if (riesgo.usuarioComunicadoId != null) {
      comunicadoInicial =
          comunicadosDisponibles.cast<UsuarioPrevencion?>().firstWhere(
                (item) => item?.id == riesgo.usuarioComunicadoId,
                orElse: () => null,
              );
    }

    responsableInicial ??= switch (usuario.rol) {
      RolPrevencion.jefePrevencion => prevencionista,
      RolPrevencion.prevencionista =>
        supervisores.isNotEmpty ? supervisores.first : usuario,
      RolPrevencion.supervisor => usuario,
    };

    comunicadoInicial ??= switch (usuario.rol) {
      RolPrevencion.jefePrevencion => prevencionista,
      RolPrevencion.prevencionista => responsableInicial,
      RolPrevencion.supervisor => usuario,
    };

    String? responsableId = responsableInicial?.id;
    String? comunicadoId = comunicadoInicial?.id;
    final confirmar = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final responsableSeleccionado = responsableId == null
                ? null
                : responsablesDisponibles.cast<UsuarioPrevencion?>().firstWhere(
                      (item) => item?.id == responsableId,
                      orElse: () => null,
                    );
            final comunicadoSeleccionado = comunicadoId == null
                ? null
                : comunicadosDisponibles.cast<UsuarioPrevencion?>().firstWhere(
                      (item) => item?.id == comunicadoId,
                      orElse: () => null,
                    );

            final descripcionDestino = switch (usuario.rol) {
              RolPrevencion.jefePrevencion =>
                'El jefe deja instrucciones y la obra queda asignada al prevencionista responsable para gestionar el levantamiento.',
              RolPrevencion.prevencionista =>
                'Puedes asignar el levantamiento a un supervisor de la obra o adjudicártelo directamente para ejecutarlo tú mismo.',
              RolPrevencion.supervisor =>
                'El levantamiento queda a tu cargo y puedes dejar definidos los pasos a seguir para el equipo.',
            };

            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Gestionar levantamiento del riesgo',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1B1D2E),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      descripcionDestino,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF6B7084),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (usuario.rol == RolPrevencion.jefePrevencion &&
                        comunicadoSeleccionado != null)
                      _buildAccionInfoCard(
                        titulo: 'Se comunica a',
                        valor:
                            '${comunicadoSeleccionado.nombre} · ${comunicadoSeleccionado.rol.etiqueta}',
                        color: const Color(0xFF1B1D2E),
                        icono: Icons.person_pin_circle_outlined,
                      ),
                    if (usuario.rol == RolPrevencion.jefePrevencion &&
                        responsableSeleccionado != null) ...[
                      const SizedBox(height: 12),
                      _buildAccionInfoCard(
                        titulo: 'Responsable del levantamiento',
                        valor:
                            '${responsableSeleccionado.nombre} · ${responsableSeleccionado.rol.etiqueta}',
                        color: const Color(0xFFD94B4B),
                        icono: Icons.assignment_ind_outlined,
                      ),
                    ],
                    if (usuario.rol == RolPrevencion.prevencionista) ...[
                      DropdownButtonFormField<String>(
                        initialValue: comunicadoId,
                        decoration: InputDecoration(
                          labelText: 'Se comunica a',
                          filled: true,
                          fillColor: const Color(0xFFF7F8FB),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: Color(0xFFE1E4EE),
                            ),
                          ),
                        ),
                        items: comunicadosDisponibles
                            .map(
                              (item) => DropdownMenuItem(
                                value: item.id,
                                child: Text(
                                  item.id == usuario.id
                                      ? '${item.nombre} (Yo)'
                                      : item.nombre,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: comunicadosDisponibles.isEmpty
                            ? null
                            : (value) {
                                setSheetState(() {
                                  comunicadoId = value;
                                });
                              },
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        initialValue: responsableId,
                        decoration: InputDecoration(
                          labelText: 'Responsable del levantamiento',
                          filled: true,
                          fillColor: const Color(0xFFF7F8FB),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: Color(0xFFE1E4EE),
                            ),
                          ),
                        ),
                        items: responsablesDisponibles
                            .map(
                              (item) => DropdownMenuItem(
                                value: item.id,
                                child: Text(
                                  item.id == usuario.id
                                      ? '${item.nombre} (Yo me haré cargo)'
                                      : item.nombre,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: responsablesDisponibles.isEmpty
                            ? null
                            : (value) {
                                setSheetState(() {
                                  responsableId = value;
                                });
                              },
                      ),
                      if (supervisores.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(top: 10),
                          child: Text(
                            'No hay supervisores asignados a esta obra. Puedes adjudicarte el levantamiento para gestionarlo tú mismo.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFFF07A1A),
                              height: 1.35,
                            ),
                          ),
                        ),
                    ],
                    if (usuario.rol == RolPrevencion.supervisor &&
                        responsableSeleccionado != null) ...[
                      _buildAccionInfoCard(
                        titulo: 'Responsable del levantamiento',
                        valor: '${responsableSeleccionado.nombre} · Supervisor',
                        color: const Color(0xFFD94B4B),
                        icono: Icons.assignment_ind_outlined,
                      ),
                      const SizedBox(height: 12),
                      _buildAccionInfoCard(
                        titulo: 'Se comunica a',
                        valor: '${responsableSeleccionado.nombre} · Supervisor',
                        color: const Color(0xFF1B1D2E),
                        icono: Icons.person_pin_circle_outlined,
                      ),
                    ],
                    const SizedBox(height: 16),
                    TextField(
                      controller: planController,
                      minLines: 4,
                      maxLines: 6,
                      decoration: InputDecoration(
                        labelText: 'Pasos a seguir / medidas a instalar',
                        hintText:
                            'Ej:\n1. Delimitar el área.\n2. Instalar barandas temporales.\n3. Validar cierre seguro con evidencia.',
                        filled: true,
                        fillColor: const Color(0xFFF7F8FB),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: Color(0xFFE1E4EE),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: comentarioController,
                      minLines: 2,
                      maxLines: 4,
                      decoration: InputDecoration(
                        labelText: 'Comentario de coordinación',
                        hintText:
                            'Ej: Coordinar hoy mismo la instalación de las medidas y confirmar con fotos.',
                        filled: true,
                        fillColor: const Color(0xFFF7F8FB),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: Color(0xFFE1E4EE),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('Cancelar'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              if (planController.text.trim().isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Debes dejar definidos los pasos a seguir.',
                                    ),
                                  ),
                                );
                                return;
                              }

                              if (responsableId == null &&
                                  responsablesDisponibles.isNotEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Selecciona el responsable del levantamiento.',
                                    ),
                                  ),
                                );
                                return;
                              }

                              Navigator.pop(context, true);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFD94B4B),
                              foregroundColor: Colors.white,
                              minimumSize: const Size.fromHeight(48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon:
                                const Icon(Icons.notifications_active_outlined),
                            label: const Text('Guardar riesgo no levantado'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (confirmar == true) {
      final comunicado = comunicadoId == null
          ? null
          : comunicadosDisponibles.cast<UsuarioPrevencion?>().firstWhere(
                (item) => item?.id == comunicadoId,
                orElse: () => null,
              );
      final responsable = responsableId == null
          ? null
          : responsablesDisponibles.cast<UsuarioPrevencion?>().firstWhere(
                (item) => item?.id == responsableId,
                orElse: () => null,
              );

      _repository.avanzarEstado(
        riesgo.id,
        planAccion: planController.text.trim(),
        comentarioAccion: comentarioController.text.trim(),
        accionDefinidaPor: usuario.nombre,
        usuarioComunicadoId: comunicado?.id,
        usuarioComunicadoNombre: comunicado?.nombre ?? '',
        usuarioComunicadoRol: comunicado?.rol.etiqueta ?? '',
        fechaAccionTomada: DateTime.now(),
        responsableLevantamientoId: responsable?.id,
        responsableLevantamientoNombre: responsable?.nombre ?? '',
        responsableLevantamientoRol: responsable?.rol.etiqueta ?? '',
        fechaAsignacionLevantamiento: DateTime.now(),
      );

      if (!mounted) {
        return;
      }

      final mensaje = switch (usuario.rol) {
        RolPrevencion.jefePrevencion => responsable == null
            ? 'El riesgo quedó como no levantado con pasos definidos.'
            : 'Se asignó a ${responsable.nombre} el levantamiento del riesgo.',
        RolPrevencion.prevencionista => responsable == null
            ? 'El riesgo quedó como no levantado con medidas definidas.'
            : responsable.id == usuario.id
                ? 'Te adjudicaste el levantamiento y el riesgo quedó como no levantado.'
                : 'Se asignó a ${responsable.nombre} el levantamiento del riesgo.',
        RolPrevencion.supervisor =>
          'El riesgo quedó como no levantado con los pasos definidos.',
      };

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(mensaje)),
      );
    }

    planController.dispose();
    comentarioController.dispose();
  }

  Color _colorNivel(NivelRiesgo nivel) {
    switch (nivel) {
      case NivelRiesgo.bajo:
        return const Color(0xFF4CAF50);
      case NivelRiesgo.medio:
        return const Color(0xFFF4B400);
      case NivelRiesgo.alto:
        return const Color(0xFFF57C00);
      case NivelRiesgo.critico:
        return const Color(0xFFD94B4B);
    }
  }

  String _textoBotonEstado(EstadoRiesgo estado) {
    switch (estado) {
      case EstadoRiesgo.pendiente:
        return 'Levantar riesgo';
      case EstadoRiesgo.enRevision:
        return 'Riesgo levantado';
      case EstadoRiesgo.controlado:
        return 'Levantado';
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

  Widget _buildFiltroChip({
    required FiltroRiesgo filtro,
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
            _soloPendientesORevision = false;
            _soloAltosCriticos = false;
          });
        },
        labelStyle: TextStyle(
          fontWeight: FontWeight.w600,
          color: isSelected ? Colors.white : const Color(0xFF444444),
        ),
        selectedColor: const Color(0xFFD94B4B),
        backgroundColor: Colors.white,
        side: BorderSide(
          color: isSelected ? const Color(0xFFD94B4B) : const Color(0xFFE1E4EE),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
    );
  }

  Widget _buildRiesgoCard(Riesgo riesgo) {
    final colorNivel = _colorNivel(riesgo.nivel);
    final estadoColor = _colorEstadoTexto(riesgo.estado);
    final fotoPrincipal =
        riesgo.fotoPaths.isNotEmpty ? riesgo.fotoPaths.first : null;
    final tieneEvidenciaLevantamiento =
        riesgo.evidenciaLevantamientoPaths.isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE7EDF1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 760;
              final evidencia = _buildHallazgoEvidencia(
                riesgo: riesgo,
                fotoPrincipal: fotoPrincipal,
              );
              final detalle = _buildHallazgoDetalle(
                riesgo: riesgo,
                colorNivel: colorNivel,
                estadoColor: estadoColor,
              );

              if (compact) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    detalle,
                    const SizedBox(height: 14),
                    evidencia,
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: detalle),
                  const SizedBox(width: 16),
                  SizedBox(width: 190, child: evidencia),
                ],
              );
            },
          ),
          if (riesgo.descripcion.trim().isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              riesgo.descripcion,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF46535B),
                height: 1.35,
              ),
            ),
          ],
          if (riesgo.tienePlanAccion) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF5FF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFD7E4FF)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Gestión del levantamiento',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1F2E4D),
                    ),
                  ),
                  if (riesgo.usuarioComunicadoNombre.trim().isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Comunicado a: ${riesgo.usuarioComunicadoNombre}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF334155),
                      ),
                    ),
                  ],
                  if (riesgo.responsableLevantamientoNombre.trim().isNotEmpty)
                    Text(
                      'Responsable: ${riesgo.responsableLevantamientoNombre}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF334155),
                      ),
                    ),
                  if (riesgo.planAccion.trim().isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      riesgo.planAccion,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF334155),
                        height: 1.35,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
          if (riesgo.estado == EstadoRiesgo.controlado ||
              tieneEvidenciaLevantamiento ||
              riesgo.comentarioLevantamiento.trim().isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFEDF8F1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFCFE8D7)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Levantamiento',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF2E7D4F),
                    ),
                  ),
                  if (riesgo.fechaLevantamiento != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      _dateFormat.format(riesgo.fechaLevantamiento!),
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF3F5F4D),
                      ),
                    ),
                  ],
                  if (riesgo.comentarioLevantamiento.trim().isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      riesgo.comentarioLevantamiento,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF3F5F4D),
                        height: 1.35,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 620;
              final primaryActions = [
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => RiesgoDetallePage(riesgoId: riesgo.id),
                      ),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF3A4D78),
                    side: const BorderSide(color: Color(0xFF3A4D78)),
                    minimumSize: const Size(0, 44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.description_outlined, size: 18),
                  label: const Text('Ver registro completo'),
                ),
                ElevatedButton.icon(
                  onPressed: riesgo.estado == EstadoRiesgo.controlado
                      ? null
                      : () => _avanzarEstadoRiesgo(riesgo),
                  style: ElevatedButton.styleFrom(
                    elevation: 0,
                    backgroundColor: colorNivel,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: const Color(0xFFE1E4EE),
                    disabledForegroundColor: const Color(0xFF6F6F6F),
                    minimumSize: const Size(0, 44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.task_alt_outlined, size: 18),
                  label: Text(_textoBotonEstado(riesgo.estado)),
                ),
              ];

              if (compact) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    primaryActions.first,
                    const SizedBox(height: 8),
                    primaryActions.last,
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(child: primaryActions.first),
                  const SizedBox(width: 10),
                  Expanded(child: primaryActions.last),
                  const SizedBox(width: 10),
                  IconButton(
                    tooltip: riesgo.anulado
                        ? 'Anulado: ${riesgo.motivoAnulacion ?? ''}'
                        : 'Anular con motivo',
                    onPressed:
                        riesgo.anulado ? null : () => _anularRiesgo(riesgo),
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFFF3F3F3),
                      minimumSize: const Size(44, 44),
                    ),
                    icon: Icon(
                      riesgo.anulado ? Icons.block : Icons.block_outlined,
                      color: const Color(0xFF7A7A7A),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildHallazgoDetalle({
    required Riesgo riesgo,
    required Color colorNivel,
    required Color estadoColor,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 520;
        final columnWidth =
            compact ? constraints.maxWidth : (constraints.maxWidth - 24) / 3;

        return Wrap(
          spacing: 12,
          runSpacing: 14,
          children: [
            SizedBox(
              width: columnWidth,
              child: _buildHallazgoCampo(
                titulo: 'ID Hallazgo',
                valor: riesgo.id,
              ),
            ),
            SizedBox(
              width: columnWidth,
              child: _buildHallazgoCampo(
                titulo: 'Ubicación',
                valor: riesgo.ubicacion,
              ),
            ),
            SizedBox(
              width: columnWidth,
              child: _buildHallazgoCampo(
                titulo: 'Gravedad',
                valor: riesgo.nivel.etiqueta,
                chipColor: colorNivel.withValues(alpha: 0.14),
                textColor: colorNivel,
              ),
            ),
            SizedBox(
              width: columnWidth,
              child: _buildHallazgoCampo(
                titulo: 'Área',
                valor: riesgo.area,
              ),
            ),
            SizedBox(
              width: columnWidth,
              child: _buildHallazgoCampo(
                titulo: 'Responsable',
                valor: riesgo.responsable,
              ),
            ),
            SizedBox(
              width: columnWidth,
              child: _buildHallazgoCampo(
                titulo: 'Acción inmediata',
                valor: riesgo.accionInmediata,
              ),
            ),
            SizedBox(
              width: columnWidth,
              child: _buildHallazgoCampo(
                titulo: 'Estado',
                valor: riesgo.estado.etiqueta,
                chipColor: estadoColor.withValues(alpha: 0.14),
                textColor: estadoColor,
              ),
            ),
            SizedBox(
              width: columnWidth,
              child: _buildHallazgoCampo(
                titulo: 'Fecha',
                valor: _dateFormat.format(riesgo.fecha),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildHallazgoCampo({
    required String titulo,
    required String valor,
    Color? chipColor,
    Color? textColor,
  }) {
    final contenido = Text(
      valor,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w800,
        color: textColor ?? const Color(0xFF24313A),
        height: 1.2,
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Color(0xFF75838D),
          ),
        ),
        const SizedBox(height: 5),
        if (chipColor == null)
          contenido
        else
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: chipColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: contenido,
          ),
      ],
    );
  }

  Widget _buildHallazgoEvidencia({
    required Riesgo riesgo,
    required String? fotoPrincipal,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AspectRatio(
          aspectRatio: 1.1,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: fotoPrincipal == null
                ? Container(
                    color: const Color(0xFFF2F4F6),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.image_not_supported_outlined,
                      color: Color(0xFF8A98A3),
                    ),
                  )
                : _buildImagenRiesgo(
                    fotoPrincipal,
                    width: double.infinity,
                    height: double.infinity,
                  ),
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => RiesgoDetallePage(riesgoId: riesgo.id),
              ),
            );
          },
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFF3A4D78),
            side: const BorderSide(color: Color(0xFFD8E5EC)),
            minimumSize: const Size(double.infinity, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          icon: const Icon(Icons.photo_camera_outlined),
          label: Text(
            riesgo.fotoPaths.isEmpty
                ? 'Sin fotos'
                : '${riesgo.fotoPaths.length} foto(s)',
          ),
        ),
      ],
    );
  }

  Color _colorEstadoTexto(EstadoRiesgo estado) {
    switch (estado) {
      case EstadoRiesgo.pendiente:
        return const Color(0xFFF07A1A);
      case EstadoRiesgo.enRevision:
        return const Color(0xFF607D8B);
      case EstadoRiesgo.controlado:
        return const Color(0xFF2E9E62);
    }
  }

  Widget _buildAccionInfoCard({
    required String titulo,
    required String valor,
    required Color color,
    required IconData icono,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  valor,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF333333),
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
            Icons.verified_user_outlined,
            size: 42,
            color: Color(0xFFD94B4B),
          ),
          SizedBox(height: 12),
          Text(
            'No hay registros para este filtro',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1B1D2E),
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 8),
          Text(
            'Crea un nuevo riesgo o cambia el filtro para revisar otros hallazgos registrados.',
            style: TextStyle(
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
    final obra = PrevencionSession.instance.obraActiva;
    final riesgosBase = _riesgosBase();
    final riesgos = _riesgosFiltrados();
    final pendientes = riesgosBase
        .where((riesgo) => riesgo.estado != EstadoRiesgo.controlado)
        .length;
    final altos = riesgosBase
        .where(
          (riesgo) =>
              riesgo.nivel == NivelRiesgo.alto ||
              riesgo.nivel == NivelRiesgo.critico,
        )
        .length;
    final controlados = riesgosBase
        .where((riesgo) => riesgo.estado == EstadoRiesgo.controlado)
        .length;

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F9),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        title: const Text('Registro de Riesgo'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _crearNuevoRiesgo,
        backgroundColor: const Color(0xFFD94B4B),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_alert_outlined),
        label: const Text('Nuevo hallazgo'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
          children: [
            const Text(
              'Inspección y registro en terreno',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1B1D2E),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Registra hallazgos de inspección, adjunta evidencia, asigna responsables y exporta el reporte formal desde la misma base de riesgos.',
              style: TextStyle(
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
            OutlinedButton.icon(
              onPressed: _exportandoPdf ? null : _exportarReporteFiltrado,
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF3A4D78),
                side: const BorderSide(color: Color(0xFF3A4D78)),
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: _exportandoPdf
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.picture_as_pdf_outlined),
              label: Text(
                _exportandoPdf
                    ? 'Generando reporte...'
                    : 'Exportar PDF del filtro actual',
              ),
            ),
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
                        titulo: 'Riesgos registrados',
                        valor: riesgosBase.length.toString(),
                        color: const Color(0xFF2980B9),
                        icono: Icons.assignment_outlined,
                        isSelected: _filtroSeleccionado == FiltroRiesgo.todos &&
                            !_soloPendientesORevision &&
                            !_soloAltosCriticos,
                        onTap: () {
                          _aplicarResumenFiltro(() {
                            _filtroSeleccionado = FiltroRiesgo.todos;
                            _soloPendientesORevision = false;
                            _soloAltosCriticos = false;
                          });
                        },
                      ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      child: _buildResumenCard(
                        titulo: 'Pendientes o no levantados',
                        valor: pendientes.toString(),
                        color: const Color(0xFFD94B4B),
                        icono: Icons.pending_actions_outlined,
                        isSelected: _filtroSeleccionado == FiltroRiesgo.todos &&
                            _soloPendientesORevision &&
                            !_soloAltosCriticos,
                        onTap: () {
                          _aplicarResumenFiltro(() {
                            _filtroSeleccionado = FiltroRiesgo.todos;
                            _soloPendientesORevision = true;
                            _soloAltosCriticos = false;
                          });
                        },
                      ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      child: _buildResumenCard(
                        titulo: 'Altos y críticos',
                        valor: altos.toString(),
                        color: const Color(0xFFF57C00),
                        icono: Icons.priority_high_rounded,
                        isSelected: _soloAltosCriticos,
                        onTap: () {
                          _aplicarResumenFiltro(() {
                            _filtroSeleccionado = FiltroRiesgo.todos;
                            _soloPendientesORevision = false;
                            _soloAltosCriticos = true;
                          });
                        },
                      ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      child: _buildResumenCard(
                        titulo: 'Riesgos levantados',
                        valor: controlados.toString(),
                        color: const Color(0xFF2E9E62),
                        icono: Icons.verified_outlined,
                        isSelected:
                            _filtroSeleccionado == FiltroRiesgo.controlados &&
                                !_soloPendientesORevision &&
                                !_soloAltosCriticos,
                        onTap: () {
                          _aplicarResumenFiltro(() {
                            _filtroSeleccionado = FiltroRiesgo.controlados;
                            _soloPendientesORevision = false;
                            _soloAltosCriticos = false;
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
              'Estado del registro',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1B1D2E),
              ),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFiltroChip(
                    filtro: FiltroRiesgo.todos,
                    label: 'Todos',
                  ),
                  _buildFiltroChip(
                    filtro: FiltroRiesgo.pendientes,
                    label: 'Pendientes',
                  ),
                  _buildFiltroChip(
                    filtro: FiltroRiesgo.enRevision,
                    label: 'No levantados',
                  ),
                  _buildFiltroChip(
                    filtro: FiltroRiesgo.controlados,
                    label: 'Levantados',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            if (riesgos.isEmpty)
              _buildEmptyState()
            else
              ...riesgos.map(_buildRiesgoCard),
          ],
        ),
      ),
    );
  }
}
