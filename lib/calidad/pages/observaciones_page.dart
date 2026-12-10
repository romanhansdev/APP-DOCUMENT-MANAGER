import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../core/platform/file_bytes_reader.dart';
import '../../core/platform/pdf_exporter.dart';
import '../models/casa_model.dart';
import '../models/espacios_calidad_model.dart';
import '../models/observacion_model.dart';
import '../models/partida_model.dart';
import '../repositories/espacios_calidad_repository.dart';
import '../repositories/casas_repository.dart';
import '../repositories/observaciones_repository.dart';
import '../repositories/partidas_repository.dart';
import '../repositories/proyectos_calidad_repository.dart';
import '../repositories/usuarios_calidad_repository.dart';
import '../services/calidad_observaciones_pdf_service.dart';
import 'package:document_manager/core/platform/escritorio.dart';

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
  final EspaciosCalidadRepository _espaciosRepository =
      EspaciosCalidadRepository.instance;
  final CasasRepository _casasRepository = CasasRepository.instance;
  final PartidasRepository _partidasRepository = PartidasRepository.instance;
  final ProyectosCalidadRepository _proyectosRepository =
      ProyectosCalidadRepository.instance;
  final UsuariosCalidadRepository _usuariosRepository =
      UsuariosCalidadRepository.instance;
  final ImagePicker _imagePicker = ImagePicker();
  final Map<String, _PlanoAdjuntoCalidad> _planosAdjuntos = {};
  final Map<String, NivelCalidadEspacio> _nivelPlanoSeleccionado = {};
  String? _observacionReubicandoId;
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

  String _generarObservacionId() {
    final ahora = DateTime.now();
    final fecha =
        '${ahora.year}${ahora.month.toString().padLeft(2, '0')}${ahora.day.toString().padLeft(2, '0')}';
    final hora =
        '${ahora.hour.toString().padLeft(2, '0')}${ahora.minute.toString().padLeft(2, '0')}${ahora.second.toString().padLeft(2, '0')}';
    return 'OBS-$fecha-$hora';
  }

  String _fotoTexto(ObservacionCalidad observacion) {
    final tieneFotoPath = (observacion.fotoPath ?? '').trim().isNotEmpty;
    final tieneFotoBase64 = (observacion.fotoBase64 ?? '').trim().isNotEmpty;
    return tieneFotoPath || tieneFotoBase64
        ? 'Foto: adjunta'
        : 'Foto: no adjunta';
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

  void _activarReubicacion(ObservacionCalidad observacion) {
    setState(() {
      _observacionReubicandoId = observacion.id;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Toca el plano para mover el punto de la observación.'),
        duration: Duration(seconds: 3),
      ),
    );
  }

  void _cancelarReubicacion() {
    setState(() {
      _observacionReubicandoId = null;
    });
  }

  void _reubicarObservacionEnPlano(Offset posicionLocal, Size planoSize) {
    final observacionId = _observacionReubicandoId;
    if (observacionId == null ||
        planoSize.width <= 0 ||
        planoSize.height <= 0) {
      return;
    }

    final x = (posicionLocal.dx / planoSize.width).clamp(0.0, 1.0);
    final y = (posicionLocal.dy / planoSize.height).clamp(0.0, 1.0);
    _repository.actualizarUbicacion(
      observacionId: observacionId,
      senalizacionX: x,
      senalizacionY: y,
    );

    if (!mounted) {
      return;
    }
    setState(() {
      _observacionReubicandoId = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Punto de ubicación actualizado.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  String _planoKey(String casaId, NivelCalidadEspacio nivel) {
    return '$casaId|${nivel.name}';
  }

  List<NivelCalidadEspacio> _nivelesCasa(CasaModel casa) {
    return _espaciosRepository.obtenerNivelesPorCasa(casa.id);
  }

  NivelCalidadEspacio _nivelActivoPlano(CasaModel casa) {
    final niveles = _nivelesCasa(casa);
    final actual = _nivelPlanoSeleccionado[casa.id];
    if (actual != null && niveles.contains(actual)) {
      return actual;
    }
    return niveles.isNotEmpty ? niveles.first : NivelCalidadEspacio.primerNivel;
  }

  bool _observacionPerteneceANivel(
    ObservacionCalidad observacion,
    NivelCalidadEspacio nivel,
  ) {
    if (observacion.nivelEtiqueta == nivel.etiqueta) {
      return true;
    }
    return nivel == NivelCalidadEspacio.primerNivel &&
        observacion.nivelEtiqueta == 'Vivienda';
  }

  Future<void> _crearObservacion(CasaModel casa) async {
    final partidas = casa.partidaIds
        .map(_partidasRepository.obtenerPorId)
        .whereType<PartidaCalidadModel>()
        .toList();
    final espacios = _espaciosRepository.obtenerEspaciosPorCasa(casa.id);

    if (partidas.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Primero configura al menos una partida en esta casa.'),
        ),
      );
      return;
    }

    final descripcionController = TextEditingController();
    final sectorController = TextEditingController();
    final caraController = TextEditingController(text: 'Revisión general');
    final formKey = GlobalKey<FormState>();
    var partidaSeleccionada = partidas.first;
    var nivelSeleccionado = _nivelActivoPlano(casa);
    EspacioCalidadModel? primerEspacioDelNivel(NivelCalidadEspacio nivel) {
      for (final espacio in espacios) {
        if (espacio.nivel == nivel) {
          return espacio;
        }
      }
      return null;
    }

    EspacioCalidadModel? espacioSeleccionado =
        primerEspacioDelNivel(nivelSeleccionado);
    String? fotoPath;
    String? fotoBase64;
    Uint8List? fotoBytes;
    double? senalizacionX;
    double? senalizacionY;
    final speech = SpeechToText();
    var dictando = false;
    var dictadoDisponible = true;
    String? errorDictado;
    var textoBaseDictado = '';
    var textoParcialDictado = '';
    var estadoDictado = 'Listo para dictar';
    final observacionId = _generarObservacionId();

    final creada = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> adjuntarFoto() async {
              try {
                if (kIsWeb) {
                  final result = await FilePicker.platform.pickFiles(
                    type: FileType.image,
                    allowMultiple: false,
                    withData: true,
                  );
                  if (result == null || result.files.isEmpty) {
                    return;
                  }

                  final archivo = result.files.single;
                  final bytes = archivo.bytes ?? Uint8List(0);
                  if (bytes.isEmpty) {
                    _mostrarErrorPlano(
                      'No se pudo leer la foto. Intenta con otra imagen.',
                    );
                    return;
                  }

                  setDialogState(() {
                    fotoBytes = bytes;
                    fotoBase64 = base64Encode(bytes);
                    fotoPath = null;
                    senalizacionX = null;
                    senalizacionY = null;
                  });
                  return;
                }

                final image = await _imagePicker.pickImage(
                  source: fuenteImagenSegura(ImageSource.camera),
                  imageQuality: 84,
                  maxWidth: 1600,
                  maxHeight: 1600,
                );
                if (image == null) return;

                setDialogState(() {
                  fotoPath = image.path;
                  fotoBase64 = null;
                  fotoBytes = null;
                  senalizacionX = null;
                  senalizacionY = null;
                });
              } catch (_) {
                _mostrarErrorPlano(
                  'No se pudo cargar la foto de la observación.',
                );
              }
            }

            void actualizarDescripcion(String texto) {
              descripcionController.value = TextEditingValue(
                text: texto,
                selection: TextSelection.collapsed(offset: texto.length),
              );
            }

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
                      estadoDictado = 'Dictado pausado';
                    });
                    return;
                  }
                  setDialogState(() {
                    estadoDictado = status == 'listening'
                        ? 'Escuchando tu observación'
                        : status;
                  });
                },
                onError: (_) {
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
                textoParcialDictado = '';
                estadoDictado = 'Escuchando tu observación';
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
                  setDialogState(() {
                    textoParcialDictado = textoReconocido;
                    estadoDictado = result.finalResult
                        ? 'Texto agregado'
                        : 'Transcribiendo en vivo';
                  });
                  if (result.finalResult) {
                    setDialogState(() {
                      dictando = false;
                    });
                  }
                },
              );
            }

            return AlertDialog(
              scrollable: true,
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 24,
              ),
              contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              title: const Text('Nueva observación'),
              content: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEEF0F7),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          'ID $observacionId',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1F2E4D),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<PartidaCalidadModel>(
                        isExpanded: true,
                        initialValue: partidaSeleccionada,
                        decoration: const InputDecoration(
                          labelText: 'Partida',
                          border: OutlineInputBorder(),
                        ),
                        items: partidas
                            .map(
                              (partida) => DropdownMenuItem(
                                value: partida,
                                child: Text(
                                  partida.nombre,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value == null) return;
                          setDialogState(() {
                            partidaSeleccionada = value;
                          });
                        },
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<NivelCalidadEspacio>(
                        isExpanded: true,
                        initialValue: nivelSeleccionado,
                        decoration: const InputDecoration(
                          labelText: 'Nivel',
                          border: OutlineInputBorder(),
                        ),
                        items: _nivelesCasa(casa)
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
                            nivelSeleccionado = value;
                            espacioSeleccionado = primerEspacioDelNivel(value);
                          });
                        },
                      ),
                      const SizedBox(height: 14),
                      Builder(
                        builder: (context) {
                          final espaciosDelNivel = espacios
                              .where(
                                (espacio) => espacio.nivel == nivelSeleccionado,
                              )
                              .toList();

                          if (espaciosDelNivel.isEmpty) {
                            return const Text(
                              'Sin espacios creados en este nivel. La observación quedará asociada al nivel seleccionado.',
                              style: TextStyle(
                                fontSize: 13,
                                color: Color(0xFF6B7084),
                              ),
                            );
                          }

                          if (espacioSeleccionado == null ||
                              espacioSeleccionado?.nivel != nivelSeleccionado) {
                            espacioSeleccionado = espaciosDelNivel.first;
                          }

                          return DropdownButtonFormField<EspacioCalidadModel>(
                            isExpanded: true,
                            key: ValueKey(nivelSeleccionado),
                            initialValue: espacioSeleccionado,
                            decoration: const InputDecoration(
                              labelText: 'Espacio',
                              border: OutlineInputBorder(),
                            ),
                            items: espaciosDelNivel
                                .map(
                                  (espacio) => DropdownMenuItem(
                                    value: espacio,
                                    child: Text(
                                      espacio.nombre,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              setDialogState(() {
                                espacioSeleccionado = value;
                              });
                            },
                          );
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: sectorController,
                        decoration: const InputDecoration(
                          labelText: 'Sector / elemento',
                          hintText: 'Ej: Muro norte, cielo, vano puerta',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: caraController,
                        decoration: const InputDecoration(
                          labelText: 'Cara / ubicación',
                          hintText: 'Ej: Interior, exterior, revisión general',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: descripcionController,
                        minLines: 3,
                        maxLines: 5,
                        decoration: const InputDecoration(
                          labelText: 'Descripción de la observación',
                          hintText:
                              'Ej: Falta remate de pasta en encuentro con cielo.',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Ingresa la observación.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 10),
                      _buildDictadoPanel(
                        dictando: dictando,
                        estado: estadoDictado,
                        textoParcial: textoParcialDictado,
                        error: errorDictado,
                        disponible: dictadoDisponible,
                        onTap: alternarDictado,
                      ),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        onPressed: adjuntarFoto,
                        icon: const Icon(Icons.camera_alt_outlined),
                        label: Text(
                          fotoPath == null && fotoBytes == null
                              ? (kIsWeb ? 'Subir foto' : 'Tomar foto')
                              : 'Cambiar foto',
                        ),
                      ),
                      if (fotoPath != null || fotoBytes != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEEF0F7),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: const Color(0xFFD7E6F1),
                            ),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.check_circle_outline_rounded,
                                color: Color(0xFF0F5A89),
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Foto cargada. La evidencia quedará guardada con la observación.',
                                  style: TextStyle(
                                    color: Color(0xFF15203A),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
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
                    if (formKey.currentState?.validate() != true) {
                      return;
                    }
                    if (fotoPath == null && fotoBytes == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Cada observación debe tener una foto adjunta.',
                          ),
                        ),
                      );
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

    final espacio = espacioSeleccionado;
    final sector = sectorController.text.trim();
    final cara = caraController.text.trim();
    _repository.agregarObservacion(
      ObservacionCalidad(
        id: observacionId,
        casaId: casa.id,
        casaNombre: casa.nombre,
        partidaId: partidaSeleccionada.id,
        partidaNombre: partidaSeleccionada.nombre,
        elementoPlanoId:
            espacio == null ? 'casa-${casa.id}' : 'espacio-${espacio.id}',
        elementoCodigo: espacio?.nombre ?? casa.nombre,
        sector: sector.isEmpty ? espacio?.nombre ?? casa.nombre : sector,
        cara: cara.isEmpty ? 'Revisión general' : cara,
        nivelEtiqueta: espacio?.nivel.etiqueta ?? nivelSeleccionado.etiqueta,
        espacioId: espacio?.id,
        espacioNombre: espacio?.nombre,
        descripcion: descripcionController.text.trim(),
        fotoPath: fotoPath,
        fotoBase64: fotoBase64,
        senalizacionX: senalizacionX,
        senalizacionY: senalizacionY,
        creadaPor: _usuariosRepository.usuarioDemoPrincipal.nombre,
        fechaCreacion: DateTime.now(),
      ),
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Observación $observacionId registrada.')),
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

  Future<void> _subirPlano(CasaModel casa, NivelCalidadEspacio nivel) async {
    final tipo = await showModalBottomSheet<_TipoPlanoAdjunto>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const ListTile(
                title: Text(
                  'Subir plano',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(
                  'Selecciona una imagen del plano o adjunta un PDF como referencia.',
                ),
              ),
              ListTile(
                leading: const Icon(Icons.image_outlined),
                title: const Text('Imagen del plano'),
                subtitle: const Text('PNG, JPG o JPEG'),
                onTap: () => Navigator.pop(context, _TipoPlanoAdjunto.imagen),
              ),
              ListTile(
                leading: const Icon(Icons.picture_as_pdf_outlined),
                title: const Text('PDF del plano'),
                subtitle: const Text('Queda adjunto como referencia'),
                onTap: () =>
                    Navigator.pop(context, _TipoPlanoAdjunto.documento),
              ),
              ListTile(
                leading: const Icon(Icons.architecture_outlined),
                title: const Text('Archivo técnico'),
                subtitle: const Text('DWG, DXF, CAD o BAK como referencia'),
                onTap: () =>
                    Navigator.pop(context, _TipoPlanoAdjunto.documento),
              ),
            ],
          ),
        ),
      ),
    );

    if (tipo == null) {
      return;
    }

    if (tipo == _TipoPlanoAdjunto.imagen) {
      await _subirImagenPlano(casa, nivel);
      return;
    }

    await _subirDocumentoPlano(casa, nivel);
  }

  Future<void> _subirImagenPlano(
    CasaModel casa,
    NivelCalidadEspacio nivel,
  ) async {
    try {
      final imagen = await _imagePicker.pickImage(
        source: fuenteImagenSegura(ImageSource.gallery),
        imageQuality: 92,
      );

      if (imagen == null) {
        return;
      }

      final bytes = await imagen.readAsBytes();
      if (bytes.isEmpty) {
        _mostrarErrorPlano(
          'No se pudo leer la imagen del plano. Intenta con otra foto.',
        );
        return;
      }

      if (!mounted) {
        return;
      }

      setState(() {
        _planosAdjuntos[_planoKey(casa.id, nivel)] = _PlanoAdjuntoCalidad(
          nombre: imagen.name,
          bytes: bytes,
          path: kIsWeb ? null : imagen.path,
          esImagen: true,
        );
      });

      _mostrarPlanoCargado(
        'Plano ${imagen.name} cargado para ${nivel.etiqueta}.',
      );
    } catch (_) {
      _mostrarErrorPlano(
        'No se pudo abrir la imagen del plano. Intenta nuevamente.',
      );
    }
  }

  Future<void> _subirDocumentoPlano(
    CasaModel casa,
    NivelCalidadEspacio nivel,
  ) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'dwg', 'dxf', 'cad', 'bak'],
      allowMultiple: false,
      withData: true,
    );

    final archivo = result?.files.single;
    if (archivo == null) {
      return;
    }

    var bytes = archivo.bytes ?? Uint8List(0);
    String? archivoPath;
    if (!kIsWeb) {
      archivoPath = archivo.path;
    }
    if (bytes.isEmpty && archivoPath != null) {
      bytes = await readFileBytesFromPath(archivoPath);
    }

    if (bytes.isEmpty) {
      _mostrarErrorPlano(
        'No se pudo leer el archivo del plano. Intenta con otro archivo.',
      );
      return;
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _planosAdjuntos[_planoKey(casa.id, nivel)] = _PlanoAdjuntoCalidad(
        nombre: archivo.name,
        bytes: bytes,
        path: archivoPath,
        esImagen: false,
      );
    });

    _mostrarPlanoCargado(
      'Plano ${archivo.name} adjuntado para ${nivel.etiqueta}.',
    );
  }

  void _mostrarPlanoCargado(String mensaje) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensaje),
      ),
    );
  }

  void _mostrarErrorPlano(String mensaje) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensaje),
        backgroundColor: const Color(0xFFC0392B),
      ),
    );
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

  bool _tieneFoto(ObservacionCalidad observacion) {
    return (observacion.fotoBase64 ?? '').trim().isNotEmpty ||
        (observacion.fotoPath ?? '').trim().isNotEmpty;
  }

  Widget _buildDictadoPanel({
    required bool dictando,
    required String estado,
    required String textoParcial,
    required String? error,
    required bool disponible,
    required VoidCallback onTap,
  }) {
    return _DictadoPanel(
      dictando: dictando,
      estado: estado,
      textoParcial: textoParcial,
      error: error,
      disponible: disponible,
      onTap: onTap,
    );
  }

  double _avanceCalidad(
      CasaModel casa, List<ObservacionCalidad> observaciones) {
    if (observaciones.isNotEmpty) {
      final levantadas = observaciones
          .where((item) => item.estado == EstadoObservacion.levantada)
          .length;
      return (levantadas / observaciones.length) * 100;
    }

    return switch (casa.estadoGeneral) {
      EstadoGeneralCasa.pendiente => 0,
      EstadoGeneralCasa.enProceso => 68,
      EstadoGeneralCasa.observada => 52,
      EstadoGeneralCasa.terminada => 100,
    };
  }

  PartidaCalidadModel? _partidaActiva(
    CasaModel casa,
    List<ObservacionCalidad> observaciones,
  ) {
    if (observaciones.isNotEmpty) {
      return _partidasRepository.obtenerPorId(observaciones.first.partidaId);
    }
    if (casa.partidaIds.isEmpty) {
      return null;
    }
    return _partidasRepository.obtenerPorId(casa.partidaIds.first);
  }

  Widget _buildFieldCard({
    required String label,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E7EE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1F2E4D),
            ),
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }

  Widget _buildNivelPlanoSelector(CasaModel casa) {
    final niveles = _nivelesCasa(casa);
    final nivelActivo = _nivelActivoPlano(casa);

    return _buildFieldCard(
      label: 'Nivel del plano',
      child: DropdownButtonFormField<NivelCalidadEspacio>(
        initialValue: nivelActivo,
        decoration: const InputDecoration(
          isDense: true,
          border: InputBorder.none,
          contentPadding: EdgeInsets.zero,
        ),
        items: niveles
            .map(
              (nivel) => DropdownMenuItem(
                value: nivel,
                child: Text(nivel.etiqueta),
              ),
            )
            .toList(),
        onChanged: (value) {
          if (value == null) return;
          setState(() {
            _nivelPlanoSeleccionado[casa.id] = value;
          });
        },
      ),
    );
  }

  Widget _buildSubirPlanoCard(CasaModel casa, NivelCalidadEspacio nivel) {
    final plano = _planosAdjuntos[_planoKey(casa.id, nivel)];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E7EE)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFFEEF0F7),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.upload_file_rounded,
              color: Color(0xFF0F5A89),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Subir plano',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF15203A),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  plano == null
                      ? 'Carga PNG, JPG, PDF, DWG, DXF o BAK del plano.'
                      : '${nivel.etiqueta}: ${plano.nombre}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF6B7084),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          OutlinedButton.icon(
            onPressed: () => _subirPlano(casa, nivel),
            icon: const Icon(Icons.file_upload_outlined, size: 18),
            label: Text(plano == null ? 'Subir' : 'Cambiar'),
          ),
        ],
      ),
    );
  }

  Widget _buildPlanoTerreno({
    required CasaModel casa,
    required NivelCalidadEspacio nivel,
    required List<ObservacionCalidad> observaciones,
  }) {
    final plano = _planosAdjuntos[_planoKey(casa.id, nivel)];

    return _buildFieldCard(
      label: 'Plano - ${nivel.etiqueta}',
      child: AspectRatio(
        aspectRatio: 1.55,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final estaReubicando = _observacionReubicandoId != null;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: estaReubicando
                    ? (details) => _reubicarObservacionEnPlano(
                          details.localPosition,
                          Size(constraints.maxWidth, constraints.maxHeight),
                        )
                    : null,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (plano?.esImagen == true && plano?.bytes != null)
                      Image.memory(
                        plano!.bytes!,
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.medium,
                        errorBuilder: (_, __, ___) =>
                            const _PlanoNoDisponible(),
                      )
                    else if (plano?.esImagen == true && plano?.path != null)
                      Image.file(
                        File(plano!.path!),
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.medium,
                        errorBuilder: (_, __, ___) =>
                            const _PlanoNoDisponible(),
                      )
                    else
                      CustomPaint(
                        painter: _PlanoCalidadPainter(),
                      ),
                    if (plano != null && !plano.esImagen)
                      const Center(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.all(Radius.circular(10)),
                          ),
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            child: Text(
                              'Archivo de plano cargado como referencia',
                              style: TextStyle(
                                color: Color(0xFF15203A),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ...observaciones.asMap().entries.map((entry) {
                      final index = entry.key;
                      final observacion = entry.value;
                      final x =
                          observacion.senalizacionX ?? (0.25 + index * 0.18);
                      final y =
                          observacion.senalizacionY ?? (0.35 + index * 0.16);
                      final pinActivo =
                          observacion.id == _observacionReubicandoId;
                      return Align(
                        alignment: Alignment(
                          (x.clamp(0.08, 0.88) * 2) - 1,
                          (y.clamp(0.12, 0.78) * 2) - 1,
                        ),
                        child: _PlanoPin(
                          color: _pinColor(observacion.estado),
                          label: (index + 1).toString(),
                          active: pinActivo,
                        ),
                      );
                    }),
                    if (observaciones.isEmpty)
                      const Positioned(
                        right: 12,
                        top: 12,
                        child: _PlanoHint(),
                      ),
                    if (estaReubicando)
                      Positioned(
                        left: 12,
                        right: 12,
                        bottom: 12,
                        child: _ReubicacionHint(
                          onCancel: _cancelarReubicacion,
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Color _pinColor(EstadoObservacion estado) {
    return switch (estado) {
      EstadoObservacion.pendiente => const Color(0xFFE84D4D),
      EstadoObservacion.enProceso => const Color(0xFFFFA726),
      EstadoObservacion.levantada => const Color(0xFF2E9E62),
    };
  }

  Widget _buildObservacionCompacta(ObservacionCalidad observacion) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E7EE)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        observacion.id,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF15203A),
                        ),
                      ),
                    ),
                    _EstadoBadge(
                      texto: _textoEstado(observacion.estado),
                      color: _colorEstado(observacion.estado),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  observacion.descripcion,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF15203A),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  _fotoTexto(observacion),
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF6B7084),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  observacion.creadaPor ?? 'Supervisor obra',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF6B7084),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _formatearFecha(observacion.fechaCreacion),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF15203A),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    TextButton.icon(
                      onPressed: () => _toggleEstadoObservacion(observacion),
                      icon: const Icon(Icons.sync_rounded, size: 16),
                      label: Text(_textoBotonEstado(observacion.estado)),
                    ),
                    TextButton.icon(
                      onPressed: () => _activarReubicacion(observacion),
                      icon: const Icon(Icons.location_on_outlined, size: 16),
                      label: Text(
                        _observacionReubicandoId == observacion.id
                            ? 'Toca el plano'
                            : 'Mover punto',
                      ),
                    ),
                    IconButton(
                      onPressed: () => _confirmarEliminacion(observacion),
                      icon: const Icon(Icons.delete_outline_rounded),
                      tooltip: 'Eliminar',
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            children: [
              _buildMiniFoto(observacion),
              const SizedBox(height: 8),
              const Icon(Icons.chevron_right_rounded, color: Color(0xFF7E8A96)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMiniFoto(ObservacionCalidad observacion) {
    if (!_tieneFoto(observacion)) {
      return Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          color: const Color(0xFFEDEFF3),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFDDE4EC)),
        ),
        child:
            const Icon(Icons.photo_camera_outlined, color: Color(0xFF6C7E90)),
      );
    }

    final foto = (observacion.fotoBase64 ?? '').trim().isNotEmpty
        ? Image.memory(
            base64Decode(observacion.fotoBase64!),
            width: 72,
            height: 72,
            fit: BoxFit.cover,
            cacheWidth: 240,
            filterQuality: FilterQuality.low,
            errorBuilder: (_, __, ___) => const _MiniFotoNoDisponible(),
          )
        : Image.file(
            File(observacion.fotoPath!),
            width: 72,
            height: 72,
            fit: BoxFit.cover,
            cacheWidth: 240,
            filterQuality: FilterQuality.low,
            errorBuilder: (_, __, ___) => const _MiniFotoNoDisponible(),
          );

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: foto,
    );
  }

  @override
  Widget build(BuildContext context) {
    final casa = ModalRoute.of(context)!.settings.arguments as CasaModel;
    final observacionesCasa = _repository.obtenerPorCasa(casa.id);

    final proyecto = _proyectosRepository.obtenerPorId(casa.proyectoId);
    final casas = _casasRepository.obtenerPorProyecto(casa.proyectoId);
    final partidaActiva = _partidaActiva(casa, observacionesCasa);
    final avance = _avanceCalidad(casa, observacionesCasa);
    final nivelPlanoActivo = _nivelActivoPlano(casa);
    final observacionesNivel = observacionesCasa
        .where((item) => _observacionPerteneceANivel(item, nivelPlanoActivo))
        .toList();
    final esAncho = MediaQuery.sizeOf(context).width >= 900;
    final panelWidth =
        esAncho ? (MediaQuery.sizeOf(context).width - 58) / 2 : double.infinity;
    final pendientes = observacionesCasa
        .where((item) => item.estado != EstadoObservacion.levantada)
        .length;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        title: const Text('Calidad'),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF15203A),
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
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Control de calidad',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: Color(0xFF15203A),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Proyecto: ${proyecto?.nombre ?? casa.proyectoId}',
              style: const TextStyle(fontSize: 14, color: Color(0xFF6B7084)),
            ),
            const SizedBox(height: 18),
            Flex(
              direction: esAncho ? Axis.horizontal : Axis.vertical,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: panelWidth,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildFieldCard(
                        label: 'Proyectos',
                        child: DropdownButtonFormField<String>(
                          initialValue: casa.id,
                          decoration: const InputDecoration(
                            isDense: true,
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.zero,
                          ),
                          items: casas
                              .map(
                                (item) => DropdownMenuItem(
                                  value: item.id,
                                  child: Text(item.nombre),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            final seleccionada = value == null
                                ? null
                                : _casasRepository.obtenerPorId(value);
                            if (seleccionada != null) {
                              Navigator.pushReplacementNamed(
                                context,
                                '/calidad_observaciones',
                                arguments: seleccionada,
                              );
                            }
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildFieldCard(
                        label: 'Partida activa',
                        child: Text(
                          partidaActiva?.nombre ?? 'Sin partida asignada',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF15203A),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildNivelPlanoSelector(casa),
                      const SizedBox(height: 12),
                      _buildSubirPlanoCard(casa, nivelPlanoActivo),
                      const SizedBox(height: 12),
                      _buildPlanoTerreno(
                        casa: casa,
                        nivel: nivelPlanoActivo,
                        observaciones: observacionesNivel,
                      ),
                      const SizedBox(height: 12),
                      _buildFieldCard(
                        label: 'Observaciones',
                        child: Text(
                          observacionesCasa.isEmpty
                              ? 'Sin observaciones registradas en terreno.'
                              : '${observacionesNivel.length} observación(es) en ${nivelPlanoActivo.etiqueta}. $pendientes pendiente(s) en total.',
                          style: const TextStyle(
                            height: 1.35,
                            color: Color(0xFF15203A),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: esAncho ? 18 : 0, height: esAncho ? 0 : 18),
                SizedBox(
                  width: panelWidth,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFE2E7EE)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Avance',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF15203A),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Text(
                                  '${avance.round()}%',
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF15203A),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(999),
                                    child: LinearProgressIndicator(
                                      value: (avance / 100).clamp(0, 1),
                                      minHeight: 8,
                                      backgroundColor: const Color(0xFFE5EAF0),
                                      valueColor:
                                          const AlwaysStoppedAnimation<Color>(
                                        Color(0xFF0F5A89),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: () => _crearObservacion(casa),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Nueva observación'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0F5A89),
                          foregroundColor: Colors.white,
                          minimumSize: const Size(double.infinity, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (observacionesNivel.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(22),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFE2E7EE)),
                          ),
                          child: const Text(
                            'Aún no hay observaciones registradas para este nivel.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Color(0xFF6B7084)),
                          ),
                        )
                      else
                        ...observacionesNivel.map(_buildObservacionCompacta),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PlanoAdjuntoCalidad {
  const _PlanoAdjuntoCalidad({
    required this.nombre,
    required this.esImagen,
    this.bytes,
    this.path,
  });

  final String nombre;
  final bool esImagen;
  final Uint8List? bytes;
  final String? path;
}

enum _TipoPlanoAdjunto {
  imagen,
  documento,
}

class _PlanoNoDisponible extends StatelessWidget {
  const _PlanoNoDisponible();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text(
        'No se pudo mostrar el plano.',
        style: TextStyle(
          color: Color(0xFF6B7084),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _MiniFotoNoDisponible extends StatelessWidget {
  const _MiniFotoNoDisponible();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 72,
      height: 72,
      color: const Color(0xFFEDEFF3),
      child: const Icon(
        Icons.broken_image_outlined,
        color: Color(0xFF6B7084),
      ),
    );
  }
}

class _EstadoBadge extends StatelessWidget {
  const _EstadoBadge({
    required this.texto,
    required this.color,
  });

  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        texto,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: Color(0xFF15203A),
        ),
      ),
    );
  }
}

class _PlanoPin extends StatelessWidget {
  const _PlanoPin({
    required this.color,
    required this.label,
    this.active = false,
  });

  final Color color;
  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: Offset(active ? -18 : -16, active ? -36 : -32),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (active)
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: color.withValues(alpha: 0.55),
                  width: 3,
                ),
              ),
            ),
          Icon(
            Icons.location_on_rounded,
            color: color,
            size: active ? 44 : 38,
            shadows: [
              Shadow(
                color: color.withValues(alpha: active ? 0.5 : 0.35),
                blurRadius: active ? 12 : 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          Positioned(
            top: active ? 8 : 7,
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReubicacionHint extends StatelessWidget {
  const _ReubicacionHint({
    required this.onCancel,
  });

  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFF0F5A89),
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            const Icon(
              Icons.touch_app_outlined,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Toca el plano para mover el punto seleccionado.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            TextButton(
              onPressed: onCancel,
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                visualDensity: VisualDensity.compact,
              ),
              child: const Text('Cancelar'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlanoHint extends StatelessWidget {
  const _PlanoHint();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.all(Radius.circular(8)),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.location_on_outlined,
              size: 16,
              color: Color(0xFF6C7E90),
            ),
            SizedBox(width: 6),
            Text(
              'Marca observaciones',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xFF6C7E90),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlanoCalidadPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final background = Paint()..color = const Color(0xFFF7F9FC);
    canvas.drawRect(Offset.zero & size, background);

    final wall = Paint()
      ..color = const Color(0xFF9AA8B6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final thin = Paint()
      ..color = const Color(0xFFD4DCE5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    final outer = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        size.width * 0.06,
        size.height * 0.12,
        size.width * 0.82,
        size.height * 0.72,
      ),
      const Radius.circular(4),
    );
    canvas.drawRRect(outer, wall);

    final lines = <Offset>[
      Offset(size.width * 0.32, size.height * 0.12),
      Offset(size.width * 0.32, size.height * 0.84),
      Offset(size.width * 0.58, size.height * 0.12),
      Offset(size.width * 0.58, size.height * 0.84),
      Offset(size.width * 0.06, size.height * 0.42),
      Offset(size.width * 0.88, size.height * 0.42),
      Offset(size.width * 0.06, size.height * 0.62),
      Offset(size.width * 0.58, size.height * 0.62),
    ];

    for (var i = 0; i < lines.length; i += 2) {
      canvas.drawLine(lines[i], lines[i + 1], i < 4 ? wall : thin);
    }

    for (var i = 0; i < 9; i++) {
      final x = size.width * (0.08 + i * 0.08);
      canvas.drawLine(
        Offset(x, size.height * 0.76),
        Offset(x + size.width * 0.08, size.height * 0.84),
        thin,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DictadoPanel extends StatefulWidget {
  const _DictadoPanel({
    required this.dictando,
    required this.estado,
    required this.textoParcial,
    required this.error,
    required this.disponible,
    required this.onTap,
  });

  final bool dictando;
  final String estado;
  final String textoParcial;
  final String? error;
  final bool disponible;
  final VoidCallback onTap;

  @override
  State<_DictadoPanel> createState() => _DictadoPanelState();
}

class _DictadoPanelState extends State<_DictadoPanel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 920),
    );
    if (widget.dictando) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant _DictadoPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.dictando && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!widget.dictando && _controller.isAnimating) {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tieneError = widget.error != null || !widget.disponible;
    final accent =
        widget.dictando ? const Color(0xFFAE3E44) : const Color(0xFF1F2E4D);
    final background =
        widget.dictando ? const Color(0xFFFFF3F3) : const Color(0xFFF6FAFD);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tieneError ? const Color(0xFFFFF3F3) : background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: tieneError
              ? const Color(0xFFEF9A9A)
              : widget.dictando
                  ? const Color(0xFFFFCDD2)
                  : const Color(0xFFDDE2EF),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              InkWell(
                onTap: widget.onTap,
                borderRadius: BorderRadius.circular(999),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.dictando
                        ? const Color(0xFFAE3E44)
                        : const Color(0xFFEEF0F7),
                    boxShadow: widget.dictando
                        ? [
                            BoxShadow(
                              color: const Color(0xFFAE3E44)
                                  .withValues(alpha: 0.22),
                              blurRadius: 18,
                              spreadRadius: 2,
                            ),
                          ]
                        : null,
                  ),
                  child: Icon(
                    widget.dictando ? Icons.stop_rounded : Icons.mic_none,
                    color: widget.dictando ? Colors.white : accent,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.dictando ? 'Dictado activo' : 'Dictar descripción',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: accent,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tieneError
                          ? widget.error ??
                              'El dictado no está disponible en este dispositivo.'
                          : widget.estado,
                      style: TextStyle(
                        fontSize: 12,
                        color: tieneError
                            ? const Color(0xFFAE3E44)
                            : const Color(0xFF6B7084),
                      ),
                    ),
                  ],
                ),
              ),
              _VoiceBars(
                animation: _controller,
                active: widget.dictando,
                color: accent,
              ),
            ],
          ),
          if (widget.dictando || widget.textoParcial.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE1E4EE)),
              ),
              child: Text(
                widget.textoParcial.trim().isEmpty
                    ? 'Habla ahora. El texto aparecerá aquí mientras se transcribe.'
                    : widget.textoParcial,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.35,
                  fontStyle: widget.textoParcial.trim().isEmpty
                      ? FontStyle.italic
                      : FontStyle.normal,
                  color: widget.textoParcial.trim().isEmpty
                      ? const Color(0xFF8A8FA3)
                      : const Color(0xFF1B1D2E),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _VoiceBars extends StatelessWidget {
  const _VoiceBars({
    required this.animation,
    required this.active,
    required this.color,
  });

  final Animation<double> animation;
  final bool active;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 38,
      height: 28,
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, _) {
          final t = active ? animation.value : 0.0;
          final heights = [
            8.0 + (t * 12),
            16.0 - (t * 7),
            10.0 + (t * 15),
            18.0 - (t * 10),
          ];

          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              for (final height in heights)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 140),
                  width: 5,
                  height: active ? height : 8,
                  decoration: BoxDecoration(
                    color: active
                        ? color
                        : const Color(0xFF8A8FA3).withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
