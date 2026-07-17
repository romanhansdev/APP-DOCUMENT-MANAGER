import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';

import '../../../../core/platform/pdf_exporter.dart';
import '../../data/models/avance_estado.dart';
import '../../data/models/avance_partida_model.dart';
import '../../data/models/departamento_model.dart';
import '../../data/models/partida_model.dart';
import '../../data/models/plano_model.dart';
import '../../services/avance_plano_pdf_service.dart';
import 'administrar_partidas_page.dart';
import '../providers/avance_providers.dart';
import '../widgets/avance_legend.dart';
import '../widgets/floor_plan_viewer.dart';

class AvancePlanoPage extends ConsumerStatefulWidget {
  const AvancePlanoPage({
    super.key,
    this.proyectoId = 1,
    this.admin = true,
  });

  final int proyectoId;
  final bool admin;

  @override
  ConsumerState<AvancePlanoPage> createState() => _AvancePlanoPageState();
}

enum _DeptoAction { marcarAvance, editar, redibujar, eliminar }

class _AvancePlanoPageState extends ConsumerState<AvancePlanoPage> {
  int? _planoId;
  int? _partidaId;
  bool _editMode = false;
  bool _planoAmplio = false;
  bool _exportandoPdf = false;
  List<Offset> _draftPoints = [];
  DepartamentoModel? _redibujandoDepartamento;

  Future<void> _exportarPdf({
    required PlanoModel plano,
    required PartidaModel partida,
    required List<DepartamentoModel> departamentos,
  }) async {
    if (_exportandoPdf) {
      return;
    }
    setState(() => _exportandoPdf = true);

    try {
      final repository = ref.read(avanceRepositoryProvider);
      final avances = await Future.wait(
        departamentos.map(
          (departamento) =>
              repository.obtenerAvanceDepartamento(departamento.id),
        ),
      );
      final avancePorDepartamento = <int, AvancePartidaModel>{};

      for (var i = 0; i < departamentos.length; i++) {
        final avancePartida = avances[i].where(
          (avance) => avance.partidaId == partida.id,
        );
        if (avancePartida.isNotEmpty) {
          avancePorDepartamento[departamentos[i].id] = avancePartida.first;
        }
      }

      final export = await AvancePlanoPdfService.build(
        plano: plano,
        partida: partida,
        departamentos: departamentos,
        avancePorDepartamento: avancePorDepartamento,
      );

      await exportPdfBytes(
        bytes: export.bytes,
        filename: export.filename,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PDF exportado: ${export.filename}')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo exportar el PDF: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _exportandoPdf = false);
      }
    }
  }

  Future<void> _abrirEstadoDepartamento(
    DepartamentoModel departamento,
    PartidaModel partida,
  ) async {
    final avances = ref.read(avanceDeptoProvider(departamento.id)).valueOrNull;
    final actual =
        avances?.where((avance) => avance.partidaId == partida.id).firstOrNull;
    final resultado = await showModalBottomSheet<_EstadoDialogResult>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (context) {
        return _SelectorEstadoAvance(
          departamento: departamento,
          partida: partida,
          avanceActual: actual,
        );
      },
    );

    if (resultado == null) {
      return;
    }

    try {
      await ref
          .read(avanceDeptoProvider(departamento.id).notifier)
          .actualizarEstado(
            partida.id,
            resultado.estado,
            observacion:
                resultado.observacion.isEmpty ? null : resultado.observacion,
          );
      HapticFeedback.lightImpact();
      ref.invalidate(resumenAvanceProvider(widget.proyectoId));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Avance actualizado')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo guardar: $error')),
        );
      }
    }
  }

  Future<void> _guardarDepartamento(PlanoModel plano) async {
    final redibujando = _redibujandoDepartamento;
    if (redibujando != null) {
      await _guardarDepartamentoConDatos(
        plano: plano,
        id: redibujando.id,
        numero: redibujando.numero,
      );
      return;
    }

    final controller = TextEditingController();
    final numero = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Nuevo departamento'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: 'Número de departamento',
            ),
            autofocus: true,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: const Text('Guardar'),
            ),
          ],
        );
      },
    );

    if (numero == null || numero.isEmpty) {
      setState(() => _draftPoints = []);
      return;
    }

    await _guardarDepartamentoConDatos(
      plano: plano,
      numero: numero,
    );
  }

  Future<void> _guardarDepartamentoConDatos({
    required PlanoModel plano,
    required String numero,
    int? id,
  }) async {
    try {
      await ref.read(avanceRepositoryProvider).guardarDepartamento(
            id: id,
            numero: numero,
            piso: plano.piso,
            proyectoId: widget.proyectoId,
            poligono: _draftPoints
                .map((punto) => {
                      'x': punto.dx,
                      'y': punto.dy,
                    })
                .toList(),
          );
      ref.invalidate(departamentosProvider(plano.id));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              id == null ? 'Departamento guardado' : 'Departamento actualizado',
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo guardar: $error')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _draftPoints = [];
          _redibujandoDepartamento = null;
        });
      }
    }
  }

  Future<void> _abrirMenuEdicionDepto(
    DepartamentoModel departamento,
    PlanoModel plano,
    PartidaModel? partidaActiva,
  ) async {
    HapticFeedback.lightImpact();
    final accion = await showCupertinoModalPopup<_DeptoAction>(
      context: context,
      builder: (context) {
        return CupertinoActionSheet(
          title: Text('Depto ${departamento.numero}'),
          message: partidaActiva == null
              ? null
              : Text('Partida activa: ${partidaActiva.nombre}'),
          actions: [
            if (partidaActiva != null)
              CupertinoActionSheetAction(
                onPressed: () =>
                    Navigator.pop(context, _DeptoAction.marcarAvance),
                child: Text('Marcar avance: ${partidaActiva.nombre}'),
              ),
            CupertinoActionSheetAction(
              onPressed: () => Navigator.pop(context, _DeptoAction.editar),
              child: const Text('Editar número'),
            ),
            CupertinoActionSheetAction(
              onPressed: () => Navigator.pop(context, _DeptoAction.redibujar),
              child: const Text('Redibujar polígono'),
            ),
            CupertinoActionSheetAction(
              isDestructiveAction: true,
              onPressed: () => Navigator.pop(context, _DeptoAction.eliminar),
              child: const Text('Eliminar depto'),
            ),
          ],
          cancelButton: CupertinoActionSheetAction(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
        );
      },
    );

    switch (accion) {
      case _DeptoAction.marcarAvance:
        if (partidaActiva != null) {
          _abrirEstadoDepartamento(departamento, partidaActiva);
        }
        break;
      case _DeptoAction.editar:
        _editarNumeroDepto(departamento, plano);
        break;
      case _DeptoAction.redibujar:
        setState(() {
          _redibujandoDepartamento = departamento;
          _draftPoints = [];
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Toca los puntos del nuevo contorno del depto ${departamento.numero}',
              ),
            ),
          );
        }
        break;
      case _DeptoAction.eliminar:
        _eliminarDepartamento(departamento, plano);
        break;
      case null:
        break;
    }
  }

  Future<void> _editarNumeroDepto(
    DepartamentoModel departamento,
    PlanoModel plano,
  ) async {
    final controller = TextEditingController(text: departamento.numero);
    final nuevoNumero = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Número de depto'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Número'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: const Text('Guardar'),
            ),
          ],
        );
      },
    );

    if (nuevoNumero == null || nuevoNumero.isEmpty) {
      return;
    }

    try {
      await ref.read(avanceRepositoryProvider).guardarDepartamento(
            id: departamento.id,
            numero: nuevoNumero,
            piso: departamento.piso,
            proyectoId: departamento.proyectoId,
            poligono: departamento.poligono
                .map((punto) => {
                      'x': punto.dx,
                      'y': punto.dy,
                    })
                .toList(),
          );
      ref.invalidate(departamentosProvider(plano.id));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo actualizar: $error')),
        );
      }
    }
  }

  Future<void> _eliminarDepartamento(
    DepartamentoModel departamento,
    PlanoModel plano,
  ) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Eliminar depto'),
          content: Text('Se eliminará el depto ${departamento.numero}.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Eliminar'),
            ),
          ],
        );
      },
    );

    if (confirmar != true) {
      return;
    }

    try {
      await ref
          .read(avanceRepositoryProvider)
          .eliminarDepartamento(departamento.id);
      ref.invalidate(departamentosProvider(plano.id));
      ref.invalidate(resumenAvanceProvider(widget.proyectoId));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo eliminar: $error')),
        );
      }
    }
  }

  Future<void> _abrirAdministrarPartidas(List<PartidaModel> partidas) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AdministrarPartidasPage(
          partidas: partidas,
          proyectoId: widget.proyectoId,
          onGuardar: ({
            int? id,
            required String nombre,
            required DateTime fechaInicio,
            required DateTime fechaTermino,
          }) async {
            final partida =
                await ref.read(avanceRepositoryProvider).guardarPartida(
                      id: id,
                      nombre: nombre,
                      fechaInicio: fechaInicio,
                      fechaTermino: fechaTermino,
                      proyectoId: widget.proyectoId,
                    );
            ref.invalidate(partidasProvider(widget.proyectoId));
            ref.invalidate(resumenAvanceProvider(widget.proyectoId));
            return partida;
          },
          onEliminar: (partidaId) async {
            await ref.read(avanceRepositoryProvider).eliminarPartida(partidaId);
            if (_partidaId == partidaId) {
              setState(() => _partidaId = null);
            }
            ref.invalidate(partidasProvider(widget.proyectoId));
            ref.invalidate(resumenAvanceProvider(widget.proyectoId));
          },
        ),
      ),
    );
    ref.invalidate(partidasProvider(widget.proyectoId));
    ref.invalidate(resumenAvanceProvider(widget.proyectoId));
  }

  Future<void> _crearPartidaRapida() async {
    final nombreController = TextEditingController();
    var inicio = DateTime.now();
    var termino = DateTime.now().add(const Duration(days: 9));

    final guardar = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Nueva partida'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nombreController,
                    autofocus: true,
                    decoration: const InputDecoration(labelText: 'Nombre'),
                  ),
                  const SizedBox(height: 10),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Inicio: ${_fmtDate(inicio)}'),
                    trailing: const Icon(Icons.calendar_month),
                    onTap: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: inicio,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2100),
                      );
                      if (date != null) {
                        setDialogState(() => inicio = date);
                      }
                    },
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Término: ${_fmtDate(termino)}'),
                    trailing: const Icon(Icons.calendar_month),
                    onTap: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: termino,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2100),
                      );
                      if (date != null) {
                        setDialogState(() => termino = date);
                      }
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Crear'),
                ),
              ],
            );
          },
        );
      },
    );

    final nombre = nombreController.text.trim();
    if (guardar != true || nombre.isEmpty) {
      return;
    }

    try {
      final partida = await ref.read(avanceRepositoryProvider).guardarPartida(
            nombre: nombre,
            fechaInicio: inicio,
            fechaTermino: termino,
            proyectoId: widget.proyectoId,
          );
      setState(() => _partidaId = partida.id);
      ref.invalidate(partidasProvider(widget.proyectoId));
      ref.invalidate(resumenAvanceProvider(widget.proyectoId));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Partida "${partida.nombre}" creada')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo crear: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final planosAsync = ref.watch(planosProvider(widget.proyectoId));
    final partidasAsync = ref.watch(partidasProvider(widget.proyectoId));

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: AppBar(
        backgroundColor: Colors.white.withValues(alpha: 0.72),
        foregroundColor: const Color(0xFF193247),
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        flexibleSpace: ClipRect(
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: ColoredBox(
              color: Colors.white.withValues(alpha: 0.72),
            ),
          ),
        ),
        titleSpacing: 0,
        title: const Text(
          'Plan de avance',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: 0,
          ),
        ),
        actions: [
          IconButton(
            tooltip: _planoAmplio ? 'Mostrar controles' : 'Plano amplio',
            onPressed: () {
              setState(() => _planoAmplio = !_planoAmplio);
            },
            icon: Icon(_planoAmplio ? Icons.fullscreen_exit : Icons.fullscreen),
          ),
          if (widget.admin)
            IconButton(
              tooltip: _editMode ? 'Desactivar edición' : 'Editar coordenadas',
              onPressed: () {
                setState(() {
                  _editMode = !_editMode;
                  _draftPoints = [];
                  _redibujandoDepartamento = null;
                });
              },
              icon: Icon(_editMode ? Icons.edit_off : Icons.edit_location_alt),
            ),
        ],
      ),
      body: planosAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _ErrorCard(
          mensaje: error.toString(),
          onRetry: () => ref.invalidate(planosProvider(widget.proyectoId)),
        ),
        data: (planos) {
          if (planos.isEmpty) {
            return _ErrorCard(
              mensaje: 'Este proyecto no tiene planos cargados',
              onRetry: () => ref.invalidate(planosProvider(widget.proyectoId)),
            );
          }

          final selectedPlano = planos.firstWhere(
            (plano) => plano.id == (_planoId ?? planos.first.id),
            orElse: () => planos.first,
          );
          _planoId ??= selectedPlano.id;

          final departamentosAsync =
              ref.watch(departamentosProvider(selectedPlano.id));

          return Column(
            children: [
              if (!_planoAmplio)
                Material(
                  color: const Color(0xFFF4F7FB),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: _PlanoPillSelector(
                            selectedPlano: selectedPlano,
                            planos: planos,
                            onSelected: (value) {
                              setState(() {
                                _planoId = value;
                                _draftPoints = [];
                                _redibujandoDepartamento = null;
                              });
                            },
                          ),
                        ),
                        if (_editMode) ...[
                          const SizedBox(width: 10),
                          const Chip(
                            avatar: Icon(Icons.draw, size: 18),
                            label: Text('Edición'),
                            side: BorderSide.none,
                            backgroundColor: Color(0xFFD8ECFA),
                            labelStyle: TextStyle(
                              color: Color(0xFF194762),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              Expanded(
                child: partidasAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (error, _) => _ErrorCard(
                    mensaje: error.toString(),
                    onRetry: () =>
                        ref.invalidate(partidasProvider(widget.proyectoId)),
                  ),
                  data: (partidas) {
                    if (partidas.isNotEmpty) {
                      _partidaId ??= partidas.first.id;
                    }
                    final partidaActiva = partidas
                        .where((partida) => partida.id == _partidaId)
                        .firstOrNull;

                    return departamentosAsync.when(
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (error, _) => _ErrorCard(
                        mensaje: error.toString(),
                        onRetry: () => ref.invalidate(
                          departamentosProvider(selectedPlano.id),
                        ),
                      ),
                      data: (departamentos) {
                        return Column(
                          children: [
                            if (!_planoAmplio)
                              Row(
                                children: [
                                  Expanded(
                                    child: _PartidasAvanceStrip(
                                      partidas: partidas,
                                      departamentos: departamentos,
                                      selectedPartidaId: _partidaId,
                                      onSelected: (partidaId) {
                                        setState(() => _partidaId = partidaId);
                                      },
                                    ),
                                  ),
                                  if (widget.admin)
                                    Padding(
                                      padding: const EdgeInsets.only(right: 12),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton.filled(
                                            tooltip: 'Exportar PDF',
                                            onPressed: partidaActiva == null ||
                                                    _exportandoPdf
                                                ? null
                                                : () => _exportarPdf(
                                                      plano: selectedPlano,
                                                      partida: partidaActiva,
                                                      departamentos:
                                                          departamentos,
                                                    ),
                                            icon: _exportandoPdf
                                                ? const SizedBox(
                                                    width: 16,
                                                    height: 16,
                                                    child:
                                                        CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                    ),
                                                  )
                                                : const Icon(
                                                    Icons
                                                        .picture_as_pdf_outlined,
                                                  ),
                                            style: IconButton.styleFrom(
                                              backgroundColor:
                                                  const Color(0xFF194762),
                                              foregroundColor: Colors.white,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          FilledButton.icon(
                                            onPressed: _crearPartidaRapida,
                                            icon: const Icon(Icons.add),
                                            label: const Text('Partida'),
                                            style: FilledButton.styleFrom(
                                              backgroundColor:
                                                  const Color(0xFF2A7198),
                                              foregroundColor: Colors.white,
                                              textStyle: const TextStyle(
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          IconButton.filledTonal(
                                            tooltip: 'Administrar partidas',
                                            onPressed: () =>
                                                _abrirAdministrarPartidas(
                                              partidas,
                                            ),
                                            icon: const Icon(Icons.settings),
                                            style: IconButton.styleFrom(
                                              backgroundColor:
                                                  const Color(0xFFDCEEF8),
                                              foregroundColor:
                                                  const Color(0xFF194762),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            Expanded(
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                  16,
                                  _planoAmplio ? 12 : 4,
                                  16,
                                  16,
                                ),
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: const Color(0xFFDDE7F0),
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x140E2233),
                                        blurRadius: 24,
                                        offset: Offset(0, 12),
                                      ),
                                    ],
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(20),
                                    child: Stack(
                                      children: [
                                        FloorPlanViewer(
                                          plano: selectedPlano,
                                          departamentos: departamentos,
                                          partidas: partidas,
                                          partidaActivaId: _partidaId,
                                          editMode: _editMode,
                                          draftPoints: _draftPoints,
                                          onDepartamentoTap: (departamento) {
                                            if (partidaActiva == null) {
                                              return;
                                            }
                                            _abrirEstadoDepartamento(
                                              departamento,
                                              partidaActiva,
                                            );
                                          },
                                          onDepartamentoEditTap:
                                              (departamento) {
                                            _abrirMenuEdicionDepto(
                                              departamento,
                                              selectedPlano,
                                              partidaActiva,
                                            );
                                          },
                                          onDraftChanged: (points) {
                                            setState(
                                                () => _draftPoints = points);
                                          },
                                        ),
                                        const Positioned(
                                          top: 14,
                                          right: 14,
                                          child: AvanceLegend(),
                                        ),
                                        if (_planoAmplio &&
                                            partidaActiva != null)
                                          Positioned(
                                            top: 14,
                                            left: 14,
                                            child: _ActivePartidaPill(
                                              partida: partidaActiva,
                                            ),
                                          ),
                                        if (_editMode)
                                          Positioned(
                                            left: 14,
                                            right: 14,
                                            bottom: 14,
                                            child: _EditorToolbar(
                                              departamento:
                                                  _redibujandoDepartamento,
                                              pointCount: _draftPoints.length,
                                              onUndo: _draftPoints.isEmpty
                                                  ? null
                                                  : () {
                                                      setState(() {
                                                        _draftPoints =
                                                            _draftPoints
                                                                .sublist(
                                                          0,
                                                          _draftPoints.length -
                                                              1,
                                                        );
                                                      });
                                                    },
                                              onClear: _draftPoints.isEmpty
                                                  ? null
                                                  : () => setState(
                                                        () => _draftPoints = [],
                                                      ),
                                              onClose: _draftPoints.length < 3
                                                  ? null
                                                  : () => _guardarDepartamento(
                                                        selectedPlano,
                                                      ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PlanoPillSelector extends StatelessWidget {
  const _PlanoPillSelector({
    required this.selectedPlano,
    required this.planos,
    required this.onSelected,
  });

  final PlanoModel selectedPlano;
  final List<PlanoModel> planos;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<int>(
      tooltip: 'Seleccionar plano',
      onSelected: (value) {
        HapticFeedback.selectionClick();
        onSelected(value);
      },
      itemBuilder: (context) {
        return [
          for (final plano in planos)
            PopupMenuItem(
              value: plano.id,
              child: Row(
                children: [
                  if (plano.id == selectedPlano.id)
                    const Icon(Icons.check, size: 18)
                  else
                    const SizedBox(width: 18),
                  const SizedBox(width: 8),
                  Text(plano.nombre),
                ],
              ),
            ),
        ];
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutBack,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: const Color(0xFFE2E8EF)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.layers_outlined, color: Color(0xFF2A7198)),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                selectedPlano.nombre,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF1D3346),
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Icon(Icons.keyboard_arrow_down, color: Color(0xFF6F7E8D)),
          ],
        ),
      ),
    );
  }
}

class _PartidasAvanceStrip extends ConsumerWidget {
  const _PartidasAvanceStrip({
    required this.partidas,
    required this.departamentos,
    required this.selectedPartidaId,
    required this.onSelected,
  });

  final List<PartidaModel> partidas;
  final List<DepartamentoModel> departamentos;
  final int? selectedPartidaId;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      height: 102,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        itemCount: partidas.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final partida = partidas[index];
          final avancesPartida = <AvancePartidaModel>[];
          for (final departamento in departamentos) {
            final avances = ref.watch(avanceDeptoProvider(departamento.id));
            final avance = avances.valueOrNull
                ?.where((item) => item.partidaId == partida.id)
                .firstOrNull;
            if (avance != null) {
              avancesPartida.add(avance);
            }
          }

          final terminados = avancesPartida
              .where((avance) => avance.estado == AvanceEstado.realizado)
              .length;
          final porcentaje =
              departamentos.isEmpty ? 0.0 : terminados / departamentos.length;
          final atraso = _calcularAtraso(
            partida,
            avancesPartida,
            departamentos.length,
          );
          final selected = partida.id == selectedPartidaId;

          return _PartidaAvanceCard(
            partida: partida,
            porcentaje: porcentaje,
            atraso: atraso,
            selected: selected,
            onTap: () => onSelected(partida.id),
          );
        },
      ),
    );
  }
}

class _PartidaAvanceCard extends StatelessWidget {
  const _PartidaAvanceCard({
    required this.partida,
    required this.porcentaje,
    required this.atraso,
    required this.selected,
    required this.onTap,
  });

  final PartidaModel partida;
  final double porcentaje;
  final _AtrasoInfo atraso;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorBarra = atraso.atrasado
        ? colorPorHacer
        : porcentaje >= 1
            ? colorRealizado
            : colorEnProceso;

    return SizedBox(
      width: 224,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutBack,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: atraso.atrasado
                  ? colorPorHacer
                  : selected
                      ? const Color(0xFF2A7198)
                      : const Color(0xFFE4EAF1),
              width: atraso.atrasado || selected ? 2 : 0,
            ),
            boxShadow: [
              if (selected)
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        partida.nombre,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF1E3142),
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.15,
                        ),
                      ),
                    ),
                    Text(
                      '${(porcentaje * 100).round()}%',
                      style: TextStyle(
                        color: colorBarra,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.6,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: porcentaje,
                  color: colorBarra,
                  backgroundColor: const Color(0xFFE6F1F8),
                  minHeight: 3,
                  borderRadius: BorderRadius.circular(999),
                ),
                const Spacer(),
                Text(
                  '${_fmt(partida.fechaInicio)} - ${_fmt(partida.fechaTermino)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (atraso.atrasado)
                  Text(
                    'Atrasado: faltan ${atraso.deptosFaltantes}/${atraso.deptosTotales}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: colorPorHacer,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _fmt(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }
}

class _ActivePartidaPill extends StatelessWidget {
  const _ActivePartidaPill({required this.partida});

  final PartidaModel partida;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.timeline, size: 18),
            const SizedBox(width: 8),
            Text(
              partida.nombre,
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
            const SizedBox(width: 8),
            Text(
              '${_fmtDate(partida.fechaInicio)} - ${_fmtDate(partida.fechaTermino)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _EditorToolbar extends StatelessWidget {
  const _EditorToolbar({
    required this.departamento,
    required this.pointCount,
    required this.onUndo,
    required this.onClear,
    required this.onClose,
  });

  final DepartamentoModel? departamento;
  final int pointCount;
  final VoidCallback? onUndo;
  final VoidCallback? onClear;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 3,
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                departamento == null
                    ? '$pointCount puntos'
                    : 'Redibujando ${departamento!.numero} · $pointCount puntos',
                style: const TextStyle(fontWeight: FontWeight.w800),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            IconButton(
              tooltip: 'Deshacer punto',
              onPressed: onUndo,
              icon: const Icon(Icons.undo),
            ),
            IconButton(
              tooltip: 'Limpiar puntos',
              onPressed: onClear,
              icon: const Icon(Icons.clear),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: onClose,
              icon: const Icon(Icons.check),
              label: const Text('Cerrar depto'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EstadoDialogResult {
  const _EstadoDialogResult({
    required this.estado,
    required this.observacion,
  });

  final AvanceEstado estado;
  final String observacion;
}

class _SelectorEstadoAvance extends StatefulWidget {
  const _SelectorEstadoAvance({
    required this.departamento,
    required this.partida,
    required this.avanceActual,
  });

  final DepartamentoModel departamento;
  final PartidaModel partida;
  final AvancePartidaModel? avanceActual;

  @override
  State<_SelectorEstadoAvance> createState() => _SelectorEstadoAvanceState();
}

class _SelectorEstadoAvanceState extends State<_SelectorEstadoAvance> {
  late var _seleccionado = widget.avanceActual?.estado ?? AvanceEstado.sinDatos;
  late final TextEditingController _observacionController =
      TextEditingController(text: widget.avanceActual?.observacion ?? '');

  @override
  void dispose() {
    _observacionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.black26,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Depto ${widget.departamento.numero} - ${widget.partida.nombre}',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _chip('Realizado', AvanceEstado.realizado, colorRealizado),
              _chip('En proceso', AvanceEstado.enProceso, colorEnProceso),
              _chip('Por hacer', AvanceEstado.porHacer, colorPorHacer),
              _chip('Sin datos', AvanceEstado.sinDatos, colorSinDatos),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _observacionController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Observación opcional',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                Navigator.pop(
                  context,
                  _EstadoDialogResult(
                    estado: _seleccionado,
                    observacion: _observacionController.text.trim(),
                  ),
                );
              },
              child: const Text('Guardar'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, AvanceEstado estado, Color color) {
    final activo = _seleccionado == estado;
    return ChoiceChip(
      label: Text(label),
      selected: activo,
      selectedColor: color.withValues(alpha: 0.28),
      avatar: CircleAvatar(
        radius: 5,
        backgroundColor: color,
      ),
      onSelected: (_) {
        HapticFeedback.selectionClick();
        setState(() => _seleccionado = estado);
      },
    );
  }
}

class _AtrasoInfo {
  const _AtrasoInfo({
    required this.atrasado,
    required this.deptosFaltantes,
    required this.deptosTotales,
  });

  final bool atrasado;
  final int deptosFaltantes;
  final int deptosTotales;
}

_AtrasoInfo _calcularAtraso(
  PartidaModel partida,
  List<AvancePartidaModel> avancesPartida,
  int totalDeptos,
) {
  final terminados = avancesPartida
      .where((avance) => avance.estado == AvanceEstado.realizado)
      .length;
  final faltantes = totalDeptos - terminados;

  if (partida.plazoVencido && faltantes > 0) {
    return _AtrasoInfo(
      atrasado: true,
      deptosFaltantes: faltantes,
      deptosTotales: totalDeptos,
    );
  }

  final hoy = DateTime.now();
  final totalDias = partida.duracionDias;
  final diasTranscurridos = hoy.difference(partida.fechaInicio).inDays;
  if (diasTranscurridos > 0 && diasTranscurridos < totalDias) {
    final avanceEsperado = diasTranscurridos / totalDias;
    final avanceReal = totalDeptos == 0 ? 0 : terminados / totalDeptos;
    if (avanceReal < avanceEsperado - 0.2) {
      return _AtrasoInfo(
        atrasado: true,
        deptosFaltantes: faltantes,
        deptosTotales: totalDeptos,
      );
    }
  }

  return _AtrasoInfo(
    atrasado: false,
    deptosFaltantes: faltantes,
    deptosTotales: totalDeptos,
  );
}

String _fmtDate(DateTime date) {
  return '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/'
      '${date.year}';
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({
    required this.mensaje,
    required this.onRetry,
  });

  final String mensaje;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Card(
        margin: const EdgeInsets.all(20),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 36),
              const SizedBox(height: 10),
              Text(
                'No se pudo cargar la información',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(mensaje, textAlign: TextAlign.center),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
