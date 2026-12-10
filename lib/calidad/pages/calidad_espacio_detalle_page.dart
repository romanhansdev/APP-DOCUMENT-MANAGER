import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../models/casa_model.dart';
import '../models/espacios_calidad_model.dart';
import '../models/observacion_model.dart';
import '../models/partida_model.dart';
import '../repositories/casas_repository.dart';
import '../repositories/espacios_calidad_repository.dart';
import '../repositories/observaciones_repository.dart';
import '../repositories/partidas_repository.dart';
import '../repositories/usuarios_calidad_repository.dart';
import 'package:document_manager/core/platform/escritorio.dart';

class CalidadEspacioDetallePage extends StatefulWidget {
  const CalidadEspacioDetallePage({super.key});

  @override
  State<CalidadEspacioDetallePage> createState() =>
      _CalidadEspacioDetallePageState();
}

class _CalidadEspacioDetallePageState extends State<CalidadEspacioDetallePage> {
  final CasasRepository _casasRepository = CasasRepository.instance;
  final PartidasRepository _partidasRepository = PartidasRepository.instance;
  final EspaciosCalidadRepository _espaciosRepository =
      EspaciosCalidadRepository.instance;
  final ObservacionesRepository _observacionesRepository =
      ObservacionesRepository.instance;
  final UsuariosCalidadRepository _usuariosRepository =
      UsuariosCalidadRepository.instance;
  final ImagePicker _imagePicker = ImagePicker();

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

  String _formatearFecha(DateTime? fecha) {
    if (fecha == null) {
      return 'Sin fecha';
    }
    final dia = fecha.day.toString().padLeft(2, '0');
    final mes = fecha.month.toString().padLeft(2, '0');
    return '$dia/$mes/${fecha.year}';
  }

  Future<DateTime?> _seleccionarFecha(DateTime? inicial) async {
    final hoy = DateTime.now();
    return showDatePicker(
      context: context,
      initialDate: inicial ?? hoy,
      firstDate: DateTime(hoy.year - 2),
      lastDate: DateTime(hoy.year + 5),
    );
  }

  Future<void> _actualizarEstadoPartida({
    required CasaModel casa,
    required EspacioCalidadModel espacio,
    required PartidaCalidadModel partida,
    required EstadoRevisionPartidaEspacio estado,
  }) async {
    final observacionesExistentes = _observacionesRepository
        .obtenerPorCasa(casa.id)
        .where(
          (item) =>
              item.espacioId == espacio.id && item.partidaId == partida.id,
        )
        .toList();

    if (estado == EstadoRevisionPartidaEspacio.observada &&
        observacionesExistentes.isEmpty) {
      await _agregarObservacion(
        casa: casa,
        espacio: espacio,
        partida: partida,
      );
      return;
    }

    _espaciosRepository.guardarRevision(
      casaId: casa.id,
      espacioId: espacio.id,
      partidaId: partida.id,
      estado: estado,
      actualizadoPor: _usuariosRepository.usuarioDemoPrincipal.nombre,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${partida.nombre} quedó en estado ${estado.etiqueta.toLowerCase()}.',
        ),
      ),
    );
  }

  Future<void> _agregarObservacion({
    required CasaModel casa,
    required EspacioCalidadModel espacio,
    required PartidaCalidadModel partida,
  }) async {
    final descripcionController = TextEditingController();
    String? fotoPath;
    String? fotoBase64;
    Uint8List? fotoBytes;
    final speech = SpeechToText();
    var dictando = false;
    var dictadoDisponible = true;
    String? errorDictado;
    var textoBaseDictado = '';

    void actualizarDescripcion(String texto) {
      descripcionController.value = TextEditingValue(
        text: texto,
        selection: TextSelection.collapsed(offset: texto.length),
      );
    }

    final creada = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> detenerDictado() async {
              if (!dictando) return;
              await speech.stop();
              setDialogState(() {
                dictando = false;
              });
            }

            Future<void> alternarDictado() async {
              if (dictando) {
                await detenerDictado();
                return;
              }

              final disponible = await speech.initialize(
                onStatus: (status) {
                  if (!mounted) return;
                  if (status == 'done' || status == 'notListening') {
                    setDialogState(() {
                      dictando = false;
                    });
                  }
                },
                onError: (error) {
                  if (!mounted) return;
                  setDialogState(() {
                    dictando = false;
                    errorDictado = 'No se pudo usar el dictado de voz.';
                  });
                },
              );

              if (!disponible) {
                setDialogState(() {
                  dictadoDisponible = false;
                  dictando = false;
                  errorDictado =
                      'El dictado no está disponible en este dispositivo o navegador.';
                });
                return;
              }

              textoBaseDictado = descripcionController.text.trim();
              final prefijo =
                  textoBaseDictado.isEmpty ? '' : '$textoBaseDictado ';

              setDialogState(() {
                dictadoDisponible = true;
                dictando = true;
                errorDictado = null;
              });

              await speech.listen(
                localeId: 'es_CL',
                listenFor: const Duration(minutes: 2),
                pauseFor: const Duration(seconds: 4),
                listenOptions: SpeechListenOptions(
                  partialResults: true,
                  cancelOnError: true,
                ),
                onResult: (result) {
                  final textoReconocido = result.recognizedWords.trim();
                  final nuevoTexto = textoReconocido.isEmpty
                      ? textoBaseDictado
                      : '$prefijo$textoReconocido'.trim();
                  actualizarDescripcion(nuevoTexto);
                  if (result.finalResult) {
                    setDialogState(() {
                      dictando = false;
                    });
                  }
                },
              );
            }

            Future<void> tomarFoto() async {
              if (kIsWeb) {
                final image = await _imagePicker.pickImage(
                  source: fuenteImagenSegura(ImageSource.gallery),
                );
                if (image == null) {
                  return;
                }
                final bytes = await image.readAsBytes();
                if (bytes.isEmpty) {
                  return;
                }
                setDialogState(() {
                  fotoBytes = bytes;
                  fotoBase64 = base64Encode(bytes);
                  fotoPath = null;
                });
                return;
              }

              final image = await _imagePicker.pickImage(
                source: fuenteImagenSegura(ImageSource.camera),
                imageQuality: 84,
              );
              if (image == null) return;
              setDialogState(() {
                fotoPath = image.path;
                fotoBase64 = null;
                fotoBytes = null;
              });
            }

            return AlertDialog(
              scrollable: true,
              title: Text('Nueva observación · ${partida.nombre}'),
              content: SizedBox(
                width: 420,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${espacio.nombre} · ${espacio.nivel.etiqueta}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF6B7084),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: descripcionController,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Descripción de la observación',
                        hintText:
                            'Ej: Falta segunda mano de esmalte en zócalo norte.',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        OutlinedButton.icon(
                          onPressed: tomarFoto,
                          icon: const Icon(Icons.camera_alt_outlined),
                          label: Text(
                            fotoPath == null && fotoBytes == null
                                ? (kIsWeb ? 'Subir foto' : 'Tomar foto')
                                : 'Cambiar foto',
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: alternarDictado,
                          icon: Icon(
                            dictando ? Icons.mic_off_outlined : Icons.mic_none,
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor:
                                dictando ? const Color(0xFFAE3E44) : null,
                          ),
                          label: Text(
                            dictando ? 'Detener dictado' : 'Dictado por voz',
                          ),
                        ),
                      ],
                    ),
                    if (dictando ||
                        errorDictado != null ||
                        !dictadoDisponible) ...[
                      const SizedBox(height: 10),
                      Text(
                        dictando
                            ? 'Escuchando... habla para completar la observación.'
                            : errorDictado ??
                                'El dictado no está disponible en este dispositivo o navegador.',
                        style: TextStyle(
                          fontSize: 12,
                          color: dictando
                              ? const Color(0xFF1F2E4D)
                              : const Color(0xFFAE3E44),
                        ),
                      ),
                    ],
                    if (fotoPath != null || fotoBytes != null) ...[
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: fotoBytes != null
                            ? Image.memory(
                                fotoBytes!,
                                height: 160,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              )
                            : Image.file(
                                File(fotoPath!),
                                height: 160,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () async {
                    await detenerDictado();
                    if (!context.mounted) return;
                    Navigator.pop(context, false);
                  },
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (descripcionController.text.trim().isEmpty) {
                      return;
                    }
                    await detenerDictado();
                    if (!context.mounted) return;
                    Navigator.pop(context, true);
                  },
                  child: const Text('Guardar observación'),
                ),
              ],
            );
          },
        );
      },
    );

    if (creada != true) return;

    _observacionesRepository.agregarObservacion(
      ObservacionCalidad(
        id: 'obs-${DateTime.now().millisecondsSinceEpoch}',
        casaId: casa.id,
        casaNombre: casa.nombre,
        partidaId: partida.id,
        partidaNombre: partida.nombre,
        elementoPlanoId: 'espacio-${espacio.id}',
        elementoCodigo: espacio.nombre,
        sector: espacio.nombre,
        cara: 'Revisión general',
        nivelEtiqueta: espacio.nivel.etiqueta,
        espacioId: espacio.id,
        espacioNombre: espacio.nombre,
        descripcion: descripcionController.text.trim(),
        fotoPath: fotoPath,
        fotoBase64: fotoBase64,
        creadaPor: _usuariosRepository.usuarioDemoPrincipal.nombre,
        fechaCreacion: DateTime.now(),
      ),
    );

    _espaciosRepository.guardarRevision(
      casaId: casa.id,
      espacioId: espacio.id,
      partidaId: partida.id,
      estado: EstadoRevisionPartidaEspacio.observada,
      actualizadoPor: _usuariosRepository.usuarioDemoPrincipal.nombre,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Observación registrada con su descripción y evidencia.'),
      ),
    );
  }

  Future<void> _editarPlanificacion({
    required CasaModel casa,
    required EspacioCalidadModel espacio,
    required PartidaCalidadModel partida,
    required RevisionPartidaEspacioCalidad revision,
  }) async {
    var frecuencia = revision.frecuencia;
    var fechaInicio = revision.fechaInicio;
    var fechaTermino = revision.fechaTermino;

    final guardado = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> seleccionarInicio() async {
              final fecha = await _seleccionarFecha(fechaInicio);
              if (fecha == null) return;
              setDialogState(() {
                fechaInicio = fecha;
              });
            }

            Future<void> seleccionarTermino() async {
              final fecha =
                  await _seleccionarFecha(fechaTermino ?? fechaInicio);
              if (fecha == null) return;
              setDialogState(() {
                fechaTermino = fecha;
              });
            }

            return AlertDialog(
              title: Text('Planificación · ${partida.nombre}'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DropdownButtonFormField<FrecuenciaPlanificacionCalidad>(
                      initialValue: frecuencia,
                      decoration: const InputDecoration(
                        labelText: 'Frecuencia',
                        border: OutlineInputBorder(),
                      ),
                      items: FrecuenciaPlanificacionCalidad.values
                          .map(
                            (item) => DropdownMenuItem(
                              value: item,
                              child: Text(item.etiqueta),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value == null) return;
                        setDialogState(() {
                          frecuencia = value;
                        });
                      },
                    ),
                    const SizedBox(height: 14),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.event_available_outlined),
                      title: const Text('Fecha de inicio'),
                      subtitle: Text(_formatearFecha(fechaInicio)),
                      onTap: seleccionarInicio,
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.event_busy_outlined),
                      title: const Text('Fecha de término'),
                      subtitle: Text(_formatearFecha(fechaTermino)),
                      onTap: seleccionarTermino,
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: () {
                    _espaciosRepository.guardarPlanificacionRevision(
                      casaId: casa.id,
                      espacioId: espacio.id,
                      partidaId: partida.id,
                      frecuencia: frecuencia,
                      fechaInicio: fechaInicio,
                      fechaTermino: fechaTermino,
                      actualizadoPor:
                          _usuariosRepository.usuarioDemoPrincipal.nombre,
                    );
                    Navigator.pop(context, true);
                  },
                  child: const Text('Guardar'),
                ),
              ],
            );
          },
        );
      },
    );

    if (!mounted || guardado != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Planificación de la partida actualizada.'),
      ),
    );
  }

  Color _colorEstado(EstadoRevisionPartidaEspacio estado) {
    switch (estado) {
      case EstadoRevisionPartidaEspacio.pendiente:
        return const Color(0xFFE8EEF5);
      case EstadoRevisionPartidaEspacio.enProceso:
        return const Color(0xFFFCE7C9);
      case EstadoRevisionPartidaEspacio.terminada:
        return const Color(0xFFDCEEDC);
      case EstadoRevisionPartidaEspacio.observada:
        return const Color(0xFFF7D7D8);
    }
  }

  Color _textoEstadoColor(EstadoRevisionPartidaEspacio estado) {
    switch (estado) {
      case EstadoRevisionPartidaEspacio.pendiente:
        return const Color(0xFF617487);
      case EstadoRevisionPartidaEspacio.enProceso:
        return const Color(0xFFA96A12);
      case EstadoRevisionPartidaEspacio.terminada:
        return const Color(0xFF2B7A4B);
      case EstadoRevisionPartidaEspacio.observada:
        return const Color(0xFFAE3E44);
    }
  }

  @override
  Widget build(BuildContext context) {
    final args =
        ModalRoute.of(context)!.settings.arguments as EspacioDetalleArgs;
    _partidaSeleccionadaId ??= args.partidaIdPreferida;
    final casa = _casasRepository.obtenerPorId(args.casaId);
    final espacio = _espaciosRepository.obtenerEspacioPorId(args.espacioId);

    if (casa == null || espacio == null) {
      return const Scaffold(
        body: Center(
          child: Text('No se encontró el espacio solicitado.'),
        ),
      );
    }

    final partidas = casa.partidaIds
        .map(_partidasRepository.obtenerPorId)
        .whereType<PartidaCalidadModel>()
        .toList();

    if (partidas.isEmpty) {
      return const Scaffold(
        body: Center(
          child: Text('No hay partidas configuradas para esta vivienda.'),
        ),
      );
    }

    final partidaSeleccionada = partidas.firstWhere(
      (partida) => partida.id == _partidaSeleccionadaId,
      orElse: () => partidas.first,
    );
    _partidaSeleccionadaId = partidaSeleccionada.id;

    final observacionesEspacio = _observacionesRepository
        .obtenerPorCasa(casa.id)
        .where((item) => item.espacioId == espacio.id)
        .toList();
    final observacionesPartida = observacionesEspacio
        .where((item) => item.partidaId == partidaSeleccionada.id)
        .toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F9),
      appBar: AppBar(
        title: Text(espacio.nombre),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1F2E4D),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFE1E4EE)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${casa.nombre} · ${espacio.nivel.etiqueta}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1B1D2E),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Elige una partida y revisa solo ese frente de trabajo dentro del espacio.',
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.45,
                    color: Color(0xFF6B7084),
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _buildStatPill('${partidas.length} partidas'),
                    _buildStatPill(
                        '${observacionesEspacio.length} observaciones'),
                    _buildStatPill(espacio.nombre),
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
              border: Border.all(color: const Color(0xFFE1E4EE)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Seleccionar partida',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1B1D2E),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Así no se muestran todas a la vez y la revisión se siente más ordenada.',
                  style: TextStyle(
                    fontSize: 13,
                    color: Color(0xFF6B7084),
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: partidaSeleccionada.id,
                  decoration: InputDecoration(
                    labelText: 'Partida',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    filled: true,
                    fillColor: const Color(0xFFF8FBFE),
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
              ],
            ),
          ),
          const SizedBox(height: 18),
          _buildPartidaCard(
            casa: casa,
            espacio: espacio,
            partida: partidaSeleccionada,
            observacionesPartida: observacionesPartida,
          ),
        ],
      ),
    );
  }

  Widget _buildPartidaCard({
    required CasaModel casa,
    required EspacioCalidadModel espacio,
    required PartidaCalidadModel partida,
    required List<ObservacionCalidad> observacionesPartida,
  }) {
    final revision = _espaciosRepository.obtenerRevision(
      casaId: casa.id,
      espacioId: espacio.id,
      partidaId: partida.id,
    );

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE1E4EE)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1F2E4D).withValues(alpha: 0.04),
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      partida.nombre,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1B1D2E),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      partida.descripcion,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF6B7084),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: _colorEstado(revision.estado),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  revision.estado.etiqueta,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: _textoEstadoColor(revision.estado),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: EstadoRevisionPartidaEspacio.values
                .map(
                  (estado) => ChoiceChip(
                    label: Text(estado.etiqueta),
                    selected: revision.estado == estado,
                    onSelected: (_) => _actualizarEstadoPartida(
                      casa: casa,
                      espacio: espacio,
                      partida: partida,
                      estado: estado,
                    ),
                    selectedColor: _colorEstado(estado),
                    labelStyle: TextStyle(
                      color: revision.estado == estado
                          ? _textoEstadoColor(estado)
                          : const Color(0xFF536576),
                      fontWeight: FontWeight.w600,
                    ),
                    side: const BorderSide(color: Color(0xFFDDE2EF)),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FBFE),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFDDE9F3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Planificación',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1B1D2E),
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _editarPlanificacion(
                        casa: casa,
                        espacio: espacio,
                        partida: partida,
                        revision: revision,
                      ),
                      icon: const Icon(Icons.edit_calendar_outlined),
                      label: const Text('Editar'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _buildPlanPill(
                        'Frecuencia: ${revision.frecuencia.etiqueta}'),
                    _buildPlanPill(
                        'Inicio: ${_formatearFecha(revision.fechaInicio)}'),
                    _buildPlanPill(
                        'Término: ${_formatearFecha(revision.fechaTermino)}'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              ElevatedButton.icon(
                onPressed: () => _agregarObservacion(
                  casa: casa,
                  espacio: espacio,
                  partida: partida,
                ),
                icon: const Icon(Icons.add_a_photo_outlined),
                label: const Text('Agregar observación'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1F2E4D),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 13,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '${observacionesPartida.length} registradas',
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF6B7084),
                ),
              ),
            ],
          ),
          if (observacionesPartida.isNotEmpty ||
              revision.estado == EstadoRevisionPartidaEspacio.observada) ...[
            const SizedBox(height: 16),
            _buildObservacionesPartida(
              observacionesPartida: observacionesPartida,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildObservacionesPartida({
    required List<ObservacionCalidad> observacionesPartida,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBF5),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF1D8B5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.report_problem_outlined,
                color: Color(0xFFA96A12),
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  observacionesPartida.isEmpty
                      ? 'Observación pendiente de detalle'
                      : 'Observaciones registradas',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1B1D2E),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (observacionesPartida.isEmpty)
            const Text(
              'Esta partida está marcada como observada, pero aún no tiene descripción asociada. Agrega una observación para dejar el hallazgo trazable.',
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: Color(0xFF7E5A16),
              ),
            )
          else
            ...observacionesPartida.take(3).map(
                  (observacion) => Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFF1D8B5)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          observacion.descripcion,
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.4,
                            color: Color(0xFF1B1D2E),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _buildPlanPill(observacion.estado.etiqueta),
                            _buildPlanPill(
                              'Creada por ${observacion.creadaPor ?? 'Sin usuario'}',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  Widget _buildStatPill(String texto) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF0F7),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        texto,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Color(0xFF1F2E4D),
        ),
      ),
    );
  }

  Widget _buildPlanPill(String texto) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFFDDE2EF)),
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
