import 'package:flutter/material.dart';

import '../../core/platform/pdf_exporter.dart';
import '../models/casa_model.dart';
import '../models/espacios_calidad_model.dart';
import '../models/observacion_model.dart';
import '../models/partida_model.dart';
import '../repositories/espacios_calidad_repository.dart';
import '../repositories/observaciones_repository.dart';
import '../repositories/partidas_repository.dart';
import '../services/calidad_observaciones_pdf_service.dart';

class CalidadEspaciosArgs {
  const CalidadEspaciosArgs({
    required this.casa,
    this.partidaIdPreferida,
  });

  final CasaModel casa;
  final String? partidaIdPreferida;
}

class CalidadEspaciosPage extends StatefulWidget {
  const CalidadEspaciosPage({super.key});

  @override
  State<CalidadEspaciosPage> createState() => _CalidadEspaciosPageState();
}

class _CalidadEspaciosPageState extends State<CalidadEspaciosPage> {
  final EspaciosCalidadRepository _espaciosRepository =
      EspaciosCalidadRepository.instance;
  final ObservacionesRepository _observacionesRepository =
      ObservacionesRepository.instance;
  final PartidasRepository _partidasRepository = PartidasRepository.instance;

  NivelCalidadEspacio _nivelSeleccionado = NivelCalidadEspacio.primerNivel;
  bool _exportandoPdf = false;
  String? _partidaSeleccionadaId;

  @override
  void initState() {
    super.initState();
    _espaciosRepository.addListener(_refrescar);
    _observacionesRepository.addListener(_refrescar);
  }

  @override
  void dispose() {
    _espaciosRepository.removeListener(_refrescar);
    _observacionesRepository.removeListener(_refrescar);
    super.dispose();
  }

  void _refrescar() {
    if (mounted) {
      setState(() {});
    }
  }

  void _abrirEspacioDetalle({
    required String casaId,
    required String espacioId,
    String? partidaIdPreferida,
  }) {
    Navigator.pushNamed(
      context,
      '/calidad_espacio_detalle',
      arguments: EspacioDetalleArgs(
        casaId: casaId,
        espacioId: espacioId,
        partidaIdPreferida: partidaIdPreferida,
      ),
    );
  }

  Future<void> _crearEspacioSugerido({
    required CasaModel casa,
    required NivelCalidadEspacio nivel,
    required String nombre,
  }) async {
    final espacio = _espaciosRepository.crearEspacio(
      casaId: casa.id,
      nombre: nombre,
      nivel: nivel,
    );

    if (!mounted) return;

    setState(() {
      _nivelSeleccionado = nivel;
    });

    _abrirEspacioDetalle(
      casaId: casa.id,
      espacioId: espacio.id,
      partidaIdPreferida: _partidaSeleccionadaId,
    );
  }

  Future<void> _crearEspacio(CasaModel casa) async {
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final nivelesCasa = _espaciosRepository.obtenerNivelesPorCasa(casa.id);
    var nivelTemporal = nivelesCasa.contains(_nivelSeleccionado)
        ? _nivelSeleccionado
        : nivelesCasa.first;
    String? sugerenciaSeleccionada;

    final creado = await showDialog<EspacioCalidadModel>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Crear espacio'),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DropdownButtonFormField<NivelCalidadEspacio>(
                        initialValue: nivelTemporal,
                        decoration: const InputDecoration(
                          labelText: 'Nivel',
                          border: OutlineInputBorder(),
                        ),
                        items: nivelesCasa
                            .map(
                              (nivel) => DropdownMenuItem(
                                value: nivel,
                                child: Text(nivel.etiqueta),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value == null) return;
                          setDialogState(() {
                            nivelTemporal = value;
                            sugerenciaSeleccionada = null;
                            controller.clear();
                          });
                        },
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Sugeridos',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: nivelTemporal.sugerenciasBase
                            .map(
                              (sugerencia) => ChoiceChip(
                                label: Text(sugerencia),
                                selected: sugerenciaSeleccionada == sugerencia,
                                onSelected: (_) {
                                  setDialogState(() {
                                    sugerenciaSeleccionada = sugerencia;
                                    controller.text = sugerencia;
                                  });
                                },
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: controller,
                        decoration: const InputDecoration(
                          labelText: 'Nombre del espacio',
                          hintText: 'Ej: Pieza 1, baño, cocina',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Ingresa un nombre para el espacio.';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: () {
                    if (formKey.currentState?.validate() != true) {
                      return;
                    }
                    final espacio = _espaciosRepository.crearEspacio(
                      casaId: casa.id,
                      nombre: controller.text,
                      nivel: nivelTemporal,
                    );
                    Navigator.pop(context, espacio);
                  },
                  child: const Text('Crear'),
                ),
              ],
            );
          },
        );
      },
    );

    if (!mounted || creado == null) return;

    setState(() {
      _nivelSeleccionado = creado.nivel;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Espacio ${creado.nombre} creado en ${creado.nivel.etiqueta}.',
        ),
      ),
    );

    _abrirEspacioDetalle(
      casaId: casa.id,
      espacioId: creado.id,
      partidaIdPreferida: _partidaSeleccionadaId,
    );
  }

  Future<void> _agregarNivel(CasaModel casa) async {
    final disponibles =
        _espaciosRepository.obtenerNivelesDisponiblesParaAgregar(casa.id);

    if (disponibles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Esta vivienda ya tiene todos los niveles disponibles.'),
        ),
      );
      return;
    }

    var nivelTemporal = disponibles.first;

    final creado = await showDialog<NivelCalidadEspacio>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Agregar nivel'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Elige el nivel que quieres habilitar para esta vivienda.',
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<NivelCalidadEspacio>(
                    initialValue: nivelTemporal,
                    decoration: const InputDecoration(
                      labelText: 'Nivel',
                      border: OutlineInputBorder(),
                    ),
                    items: disponibles
                        .map(
                          (nivel) => DropdownMenuItem(
                            value: nivel,
                            child: Text(nivel.etiqueta),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value == null) return;
                      setDialogState(() {
                        nivelTemporal = value;
                      });
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context, nivelTemporal),
                  child: const Text('Agregar'),
                ),
              ],
            );
          },
        );
      },
    );

    if (!mounted || creado == null) return;

    final agregado = _espaciosRepository.agregarNivel(
      casaId: casa.id,
      nivel: creado,
    );

    if (!agregado) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ese nivel ya estaba agregado en esta vivienda.'),
        ),
      );
      return;
    }

    setState(() {
      _nivelSeleccionado = creado;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${creado.etiqueta} agregado correctamente.'),
      ),
    );
  }

  Future<void> _eliminarNivel({
    required CasaModel casa,
    required NivelCalidadEspacio nivel,
  }) async {
    final espaciosNivel = _espaciosRepository.obtenerEspaciosPorCasaYNivel(
      casaId: casa.id,
      nivel: nivel,
    );
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Eliminar ${nivel.etiqueta}'),
        content: Text(
          espaciosNivel.isEmpty
              ? 'Se quitará este nivel de la vivienda.'
              : 'Este nivel tiene ${espaciosNivel.length} espacio(s). Al eliminarlo también se eliminarán sus espacios y revisiones asociadas.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFAE3E44),
              foregroundColor: Colors.white,
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    final eliminado = _espaciosRepository.eliminarNivel(
      casaId: casa.id,
      nivel: nivel,
    );

    if (!mounted || !eliminado) return;

    final nivelesActualizados =
        _espaciosRepository.obtenerNivelesPorCasa(casa.id);
    setState(() {
      _nivelSeleccionado = nivelesActualizados.contains(_nivelSeleccionado)
          ? _nivelSeleccionado
          : nivelesActualizados.first;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${nivel.etiqueta} eliminado.')),
    );
  }

  Future<void> _editarEspacio(EspacioCalidadModel espacio) async {
    final controller = TextEditingController(text: espacio.nombre);
    final formKey = GlobalKey<FormState>();

    final resultado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Editar espacio'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: 'Nombre del espacio',
              border: OutlineInputBorder(),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Ingresa un nombre.';
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState?.validate() != true) {
                return;
              }
              final actualizado = _espaciosRepository.renombrarEspacio(
                espacioId: espacio.id,
                nuevoNombre: controller.text,
              );
              Navigator.pop(context, actualizado);
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );

    if (!mounted || resultado == null) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          resultado
              ? 'Espacio actualizado correctamente.'
              : 'Ya existe un espacio con ese nombre en este nivel.',
        ),
      ),
    );
  }

  Future<void> _exportarPdf(CasaModel casa) async {
    final messenger = ScaffoldMessenger.of(context);

    setState(() {
      _exportandoPdf = true;
    });

    try {
      final observaciones = _observacionesRepository.obtenerPorCasa(casa.id);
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
          content: Text('PDF generado con las observaciones de la vivienda.'),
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

  int _observacionesPorEspacio(String casaId, String espacioId) {
    return _observacionesRepository
        .obtenerPorCasa(casaId)
        .where(
          (item) =>
              item.espacioId == espacioId &&
              (_partidaSeleccionadaId == null ||
                  item.partidaId == _partidaSeleccionadaId),
        )
        .length;
  }

  int _partidasObservadasPorEspacio(String casaId, String espacioId) {
    return _espaciosRepository
        .obtenerRevisionesPorCasa(casaId)
        .where(
          (item) =>
              item.espacioId == espacioId &&
              item.estado == EstadoRevisionPartidaEspacio.observada,
        )
        .length;
  }

  int _partidasTerminadasPorEspacio(String casaId, String espacioId) {
    return _espaciosRepository
        .obtenerRevisionesPorCasa(casaId)
        .where(
          (item) =>
              item.espacioId == espacioId &&
              item.estado == EstadoRevisionPartidaEspacio.terminada,
        )
        .length;
  }

  String _resumenObservaciones(CasaModel casa) {
    final observaciones = _observacionesCasa(casa.id);
    if (observaciones.isEmpty) {
      return 'Sin observaciones registradas';
    }
    final pendientes = observaciones
        .where((item) => item.estado != EstadoObservacion.levantada)
        .length;
    return '$pendientes pendientes de ${observaciones.length} registradas';
  }

  List<ObservacionCalidad> _observacionesCasa(String casaId) {
    return _observacionesRepository
        .obtenerPorCasa(casaId)
        .where(
          (item) =>
              _partidaSeleccionadaId == null ||
              item.partidaId == _partidaSeleccionadaId,
        )
        .toList();
  }

  Future<void> _mostrarDashboardObservaciones({
    required CasaModel casa,
    required PartidaCalidadModel? partidaSeleccionada,
  }) async {
    final observaciones = _observacionesCasa(casa.id);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFF8FBFE),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  partidaSeleccionada == null
                      ? 'Dashboard de observaciones'
                      : 'Observaciones · ${partidaSeleccionada.nombre}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF22313F),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  observaciones.isEmpty
                      ? 'No hay hallazgos para esta selección.'
                      : 'Aquí ves en qué espacio está cada observación y a qué partida corresponde.',
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: Color(0xFF66788A),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 320,
                  child: observaciones.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: 20),
                            child: Text(
                              'Sin observaciones para mostrar.',
                              style: TextStyle(color: Color(0xFF66788A)),
                            ),
                          ),
                        )
                      : ListView.separated(
                          itemCount: observaciones.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final observacion = observaciones[index];
                            return Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: const Color(0xFFE1EAF2),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    observacion.descripcion,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF22313F),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      _buildInfoPill(
                                        observacion.espacioNombre ??
                                            'Sin espacio',
                                      ),
                                      _buildInfoPill(
                                        observacion.partidaNombre,
                                      ),
                                      _buildInfoPill(
                                        observacion.nivelEtiqueta,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)!.settings.arguments;
    final casa = args is CalidadEspaciosArgs ? args.casa : args as CasaModel;
    _partidaSeleccionadaId ??=
        args is CalidadEspaciosArgs ? args.partidaIdPreferida : null;
    final nivelesCasa = _espaciosRepository.obtenerNivelesPorCasa(casa.id);
    if (nivelesCasa.isNotEmpty && !nivelesCasa.contains(_nivelSeleccionado)) {
      _nivelSeleccionado = nivelesCasa.first;
    }
    final partidas = casa.partidaIds
        .map(_partidasRepository.obtenerPorId)
        .whereType<PartidaCalidadModel>()
        .toList();
    _partidaSeleccionadaId ??= partidas.isNotEmpty ? partidas.first.id : null;
    PartidaCalidadModel? partidaSeleccionada;
    for (final partida in partidas) {
      if (partida.id == _partidaSeleccionadaId) {
        partidaSeleccionada = partida;
        break;
      }
    }
    final espacios = nivelesCasa.isEmpty
        ? <EspacioCalidadModel>[]
        : _espaciosRepository.obtenerEspaciosPorCasaYNivel(
            casaId: casa.id,
            nivel: _nivelSeleccionado,
          );
    final sugeridosDisponibles = nivelesCasa.isEmpty
        ? <String>[]
        : _espaciosRepository.obtenerSugerenciasDisponibles(
            casaId: casa.id,
            nivel: _nivelSeleccionado,
          );
    final totalEspacios = _espaciosRepository.totalEspaciosPorCasa(casa.id);
    final totalObservaciones = _observacionesCasa(casa.id).length;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: AppBar(
        title: Text('Espacios · ${casa.nombre}'),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF274055),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: const LinearGradient(
                colors: [
                  Color(0xFFEEF5FB),
                  Color(0xFFDCEBF6),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF274055).withValues(alpha: 0.08),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  casa.nombre,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF22313F),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Revisión por nivel y espacios. Cada recinto puede llevar sus partidas, observaciones con foto y cierre en PDF.',
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.45,
                    color: const Color(0xFF22313F).withValues(alpha: 0.72),
                  ),
                ),
                const SizedBox(height: 18),
                if (partidas.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: DropdownButtonFormField<String>(
                      initialValue: _partidaSeleccionadaId,
                      decoration: const InputDecoration(
                        labelText: 'Partida activa',
                        border: OutlineInputBorder(),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                      items: partidas
                          .map(
                            (partida) => DropdownMenuItem(
                              value: partida.id,
                              child: Text(partida.nombre),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() {
                          _partidaSeleccionadaId = value;
                        });
                      },
                    ),
                  ),
                if (partidas.isNotEmpty) const SizedBox(height: 18),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _buildMiniMetric(
                      titulo: 'Espacios',
                      valor: '$totalEspacios',
                    ),
                    _buildMiniMetric(
                      titulo: 'Observaciones',
                      valor: '$totalObservaciones',
                      onTap: () => _mostrarDashboardObservaciones(
                        casa: casa,
                        partidaSeleccionada: partidaSeleccionada,
                      ),
                    ),
                    _buildMiniMetric(
                      titulo: 'Estado',
                      valor: casa.estadoGeneral.etiqueta,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    ElevatedButton.icon(
                      onPressed: nivelesCasa.isEmpty
                          ? null
                          : () => _crearEspacio(casa),
                      icon: const Icon(Icons.add_home_work_outlined),
                      label: const Text('Crear espacio'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2B5876),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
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
                      label: Text(
                        _exportandoPdf ? 'Generando...' : 'Exportar PDF',
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF2B5876),
                        side: const BorderSide(color: Color(0xFFBFD5E6)),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFE1EAF2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Niveles de la vivienda',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF22313F),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _resumenObservaciones(casa),
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF66788A),
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () => _agregarNivel(casa),
                      icon: const Icon(Icons.add_business_outlined),
                      label: const Text('Agregar nivel'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE8F2FB),
                        foregroundColor: const Color(0xFF1E4C6B),
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: nivelesCasa.map((nivel) {
                    return _buildNivelChip(
                      casa: casa,
                      nivel: nivel,
                      seleccionado: _nivelSeleccionado == nivel,
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (nivelesCasa.isEmpty)
            _buildSinNivelesState(casa)
          else ...[
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFE1EAF2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Espacios sugeridos',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF22313F),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Puedes crear rápido ambientes base para ${_nivelSeleccionado.etiqueta.toLowerCase()}. Después puedes seguir con espacios personalizados.',
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: Color(0xFF66788A),
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (sugeridosDisponibles.isEmpty)
                    const Text(
                      'Ya agregaste todos los espacios sugeridos para este nivel.',
                      style: TextStyle(
                        fontSize: 13,
                        color: Color(0xFF66788A),
                      ),
                    ),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      ...sugeridosDisponibles.map(
                        (nombre) => ActionChip(
                          label: Text(nombre),
                          avatar: const Icon(
                            Icons.add_circle_outline,
                            size: 18,
                            color: Color(0xFF2B5876),
                          ),
                          side: const BorderSide(color: Color(0xFFD6E3EF)),
                          backgroundColor: const Color(0xFFF7FBFE),
                          labelStyle: const TextStyle(
                            color: Color(0xFF2B5876),
                            fontWeight: FontWeight.w600,
                          ),
                          onPressed: () => _crearEspacioSugerido(
                            casa: casa,
                            nivel: _nivelSeleccionado,
                            nombre: nombre,
                          ),
                        ),
                      ),
                      ActionChip(
                        label: const Text('Otro sector'),
                        avatar: const Icon(
                          Icons.add,
                          size: 18,
                          color: Color(0xFF2B5876),
                        ),
                        side: const BorderSide(color: Color(0xFFD6E3EF)),
                        backgroundColor: const Color(0xFFF7FBFE),
                        labelStyle: const TextStyle(
                          color: Color(0xFF2B5876),
                          fontWeight: FontWeight.w700,
                        ),
                        onPressed: () => _crearEspacio(casa),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
          ],
          if (nivelesCasa.isNotEmpty && espacios.isEmpty)
            _buildEmptyState()
          else
            ...espacios.map(
              (espacio) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _buildEspacioCard(casa: casa, espacio: espacio),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMiniMetric({
    required String titulo,
    required String valor,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: 120,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.62),
          borderRadius: BorderRadius.circular(18),
          border:
              onTap == null ? null : Border.all(color: const Color(0xFFC9DFF0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              valor,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: Color(0xFF22313F),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              titulo,
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF66788A),
              ),
            ),
            if (onTap != null) ...[
              const SizedBox(height: 8),
              const Text(
                'Ver detalle',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF2B5876),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildNivelChip({
    required CasaModel casa,
    required NivelCalidadEspacio nivel,
    required bool seleccionado,
  }) {
    return Material(
      color: seleccionado ? const Color(0xFFD8EAF8) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFD6E3EF)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          setState(() {
            _nivelSeleccionado = nivel;
          });
        },
        child: Padding(
          padding: const EdgeInsets.only(left: 12, right: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (seleccionado) ...[
                const Icon(
                  Icons.check,
                  size: 16,
                  color: Color(0xFF1E4C6B),
                ),
                const SizedBox(width: 6),
              ],
              Text(
                nivel.etiqueta,
                style: TextStyle(
                  color: seleccionado
                      ? const Color(0xFF1E4C6B)
                      : const Color(0xFF536576),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                onPressed: () => _eliminarNivel(
                  casa: casa,
                  nivel: nivel,
                ),
                visualDensity: VisualDensity.compact,
                tooltip: 'Eliminar nivel',
                icon: const Icon(
                  Icons.delete_outline,
                  size: 18,
                  color: Color(0xFFAE3E44),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSinNivelesState(CasaModel casa) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE1EAF2)),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.layers_clear_outlined,
            size: 42,
            color: Color(0xFF86A5BF),
          ),
          const SizedBox(height: 12),
          const Text(
            'No hay niveles activos en esta vivienda.',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF22313F),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Agrega un nivel para volver a crear espacios y revisar partidas.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              color: Color(0xFF66788A),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => _agregarNivel(casa),
            icon: const Icon(Icons.add_business_outlined),
            label: const Text('Agregar nivel'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2B5876),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE1EAF2)),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.meeting_room_outlined,
            size: 42,
            color: Color(0xFF86A5BF),
          ),
          SizedBox(height: 12),
          Text(
            'Aún no hay espacios en este nivel.',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF22313F),
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Crea un espacio para empezar a revisar recintos como pieza 1, cocina, baño o escalera.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              color: Color(0xFF66788A),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEspacioCard({
    required CasaModel casa,
    required EspacioCalidadModel espacio,
  }) {
    final observaciones = _observacionesPorEspacio(casa.id, espacio.id);
    final partidasObservadas =
        _partidasObservadasPorEspacio(casa.id, espacio.id);
    final partidasTerminadas =
        _partidasTerminadasPorEspacio(casa.id, espacio.id);

    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: () {
        _abrirEspacioDetalle(
          casaId: casa.id,
          espacioId: espacio.id,
          partidaIdPreferida: _partidaSeleccionadaId,
        );
      },
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFE1EAF2)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF274055).withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF3FA),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.door_sliding_outlined,
                    color: Color(0xFF2B5876),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        espacio.nombre,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF22313F),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        espacio.nivel.etiqueta,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF66788A),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => _editarEspacio(espacio),
                  tooltip: 'Editar espacio',
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: Color(0xFF90A5B7),
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: Color(0xFF90A5B7),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _buildInfoPill('$partidasTerminadas partidas terminadas'),
                _buildInfoPill('$partidasObservadas partidas observadas'),
                _buildInfoPill('$observaciones observaciones'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoPill(String texto) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F8FB),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        texto,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Color(0xFF536576),
        ),
      ),
    );
  }
}
