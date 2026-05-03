import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/avance_model.dart';
import '../models/casa_model.dart';
import '../models/elemento_plano_model.dart';
import '../models/observacion_model.dart';
import '../models/partida_model.dart';
import '../repositories/avances_repository.dart';
import '../repositories/elementos_plano_repository.dart';
import '../repositories/observaciones_repository.dart';
import '../repositories/partidas_repository.dart';
import '../repositories/usuarios_calidad_repository.dart';

enum _HerramientaDiseno {
  rectangulo('Rectangulo');

  const _HerramientaDiseno(this.etiqueta);

  final String etiqueta;
}

class CalidadPlanoPage extends StatefulWidget {
  const CalidadPlanoPage({super.key});

  @override
  State<CalidadPlanoPage> createState() => _CalidadPlanoPageState();
}

class _CalidadPlanoPageState extends State<CalidadPlanoPage> {
  final TransformationController _transformationController =
      TransformationController();
  final FocusNode _disenoFocusNode = FocusNode(debugLabel: 'plano-diseno');
  final AvancesRepository _avancesRepository = AvancesRepository.instance;
  final ElementosPlanoRepository _elementosRepository =
      ElementosPlanoRepository.instance;
  final ObservacionesRepository _observacionesRepository =
      ObservacionesRepository.instance;
  final PartidasRepository _partidasRepository = PartidasRepository.instance;
  final UsuariosCalidadRepository _usuariosRepository =
      UsuariosCalidadRepository.instance;

  PlanoNivel _nivelActual = PlanoNivel.primerNivel;
  String? _partidaActivaId;
  bool _mostrarZonas = true;
  bool _modoDiseno = false;
  _HerramientaDiseno _herramientaDiseno = _HerramientaDiseno.rectangulo;
  ElementoPlanoModel? _elementoSeleccionado;
  final Map<String, _ZonaEditable> _zonasEditadas = {};
  _ZonaEditable? _borradorZona;
  PuntoPlanoNormalizado? _inicioDiseno;

  String get _tituloPlano => _nivelActual.etiqueta;

  String get _planoActual {
    switch (_nivelActual) {
      case PlanoNivel.primerNivel:
        return 'assets/plano_nivel_1.png';
      case PlanoNivel.segundoNivel:
        return 'assets/plano_nivel_2.png';
    }
  }

  double get _aspectRatioActual {
    switch (_nivelActual) {
      case PlanoNivel.primerNivel:
        return 2600 / 1839;
      case PlanoNivel.segundoNivel:
        return 2600 / 1841;
    }
  }

  void _cambiarNivel(PlanoNivel nivel) {
    setState(() {
      _nivelActual = nivel;
      _elementoSeleccionado = null;
      _borradorZona = null;
      _inicioDiseno = null;
      _transformationController.value = Matrix4.identity();
    });
  }

  void _reiniciarVista() {
    _transformationController.value = Matrix4.identity();
  }

  void _alternarZonas() {
    setState(() {
      _mostrarZonas = !_mostrarZonas;
    });
  }

  void _alternarModoDiseno() {
    setState(() {
      _modoDiseno = !_modoDiseno;
      _borradorZona = null;
      _inicioDiseno = null;
    });

    if (_modoDiseno) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _disenoFocusNode.requestFocus();
        }
      });
    }
  }

  void _seleccionarHerramientaDiseno(_HerramientaDiseno herramienta) {
    setState(() {
      _herramientaDiseno = herramienta;
    });
  }

  List<PartidaCalidadModel> _partidasDisponibles(CasaModel casa) {
    return casa.partidaIds
        .map(_partidasRepository.obtenerPorId)
        .whereType<PartidaCalidadModel>()
        .toList();
  }

  PartidaCalidadModel _partidaActiva(CasaModel casa) {
    final partidas = _partidasDisponibles(casa);
    if (partidas.isEmpty) {
      return _partidasRepository.partidaPorDefecto;
    }

    if (_partidaActivaId == null ||
        !partidas.any((partida) => partida.id == _partidaActivaId)) {
      _partidaActivaId = partidas.first.id;
    }

    return partidas.firstWhere((partida) => partida.id == _partidaActivaId);
  }

  List<ElementoPlanoModel> _elementosInteractivos(
    List<ElementoPlanoModel> elementos,
    PartidaCalidadModel partida,
  ) {
    return elementos
        .where(
          (elemento) =>
              elemento.tipo == TipoElementoPlano.muro &&
              elemento.permiteAvance &&
              elemento.aplicaAPartida(partida.id),
        )
        .toList();
  }

  void _seleccionarPartida(String partidaId) {
    setState(() {
      _partidaActivaId = partidaId;
      _elementoSeleccionado = null;
      _borradorZona = null;
      _inicioDiseno = null;
    });
  }

  void _seleccionarElemento(ElementoPlanoModel elemento) {
    setState(() {
      _elementoSeleccionado = elemento;
      _borradorZona = null;
      _inicioDiseno = null;
    });
  }

  _ZonaEditable _zonaBase(ElementoPlanoModel elemento) {
    if (elemento.vertices != null && elemento.vertices!.isNotEmpty) {
      return _ZonaEditable(
          vertices: List<PuntoPlanoNormalizado>.from(
        elemento.vertices!,
      ));
    }

    return _ZonaEditable.rectangulo(
      left: elemento.left,
      top: elemento.top,
      width: elemento.width,
      height: elemento.height,
    );
  }

  _ZonaEditable _zonaActual(ElementoPlanoModel elemento) {
    return _zonasEditadas[elemento.id] ?? _zonaBase(elemento);
  }

  Map<String, _ZonaEditable> _zonasActuales(
      List<ElementoPlanoModel> elementos) {
    return {
      for (final elemento in elementos) elemento.id: _zonaActual(elemento),
    };
  }

  void _iniciarDiseno(PuntoPlanoNormalizado punto) {
    if (!_modoDiseno || _elementoSeleccionado == null) {
      return;
    }

    setState(() {
      _inicioDiseno = punto;
      _borradorZona = _ZonaEditable.desdePuntos(punto, punto);
    });
  }

  void _actualizarDiseno(PuntoPlanoNormalizado punto) {
    if (!_modoDiseno ||
        _elementoSeleccionado == null ||
        _inicioDiseno == null) {
      return;
    }

    switch (_herramientaDiseno) {
      case _HerramientaDiseno.rectangulo:
        setState(() {
          _borradorZona = _ZonaEditable.desdePuntos(_inicioDiseno!, punto);
        });
    }
  }

  void _terminarTrazadoDiseno() {
    if (!_modoDiseno) {
      return;
    }

    setState(() {
      _inicioDiseno = null;
    });
  }

  void _confirmarDiseno() {
    if (!_modoDiseno ||
        _elementoSeleccionado == null ||
        _borradorZona == null) {
      return;
    }

    setState(() {
      _zonasEditadas[_elementoSeleccionado!.id] = _borradorZona!;
      _borradorZona = null;
      _inicioDiseno = null;
    });
  }

  void _restablecerZonaSeleccionada() {
    final elemento = _elementoSeleccionado;
    if (elemento == null) {
      return;
    }

    setState(() {
      _zonasEditadas.remove(elemento.id);
      _borradorZona = null;
      _inicioDiseno = null;
    });
  }

  ObservacionCalidad? _ultimaObservacionElemento({
    required CasaModel casa,
    required PartidaCalidadModel partida,
    required ElementoPlanoModel? elemento,
  }) {
    if (elemento == null) {
      return null;
    }

    final observaciones = _observacionesRepository.obtenerPorCasaYPartida(
      casaId: casa.id,
      partidaId: partida.id,
    );

    for (final observacion in observaciones) {
      if (observacion.elementoPlanoId == elemento.id) {
        return observacion;
      }
    }

    return null;
  }

  Future<void> _editarElemento({
    required CasaModel casa,
    required ElementoPlanoModel elemento,
    required PartidaCalidadModel partida,
  }) async {
    _seleccionarElemento(elemento);

    final avanceActual = _avancesRepository.obtenerAvance(
      casaId: casa.id,
      partidaId: partida.id,
      elemento: elemento,
    );
    final descripcionObservacionController = TextEditingController();

    var porcentajeTemp = avanceActual.porcentaje.toDouble();
    var estadoTemp = avanceActual.estado;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  20,
                  20,
                  MediaQuery.of(context).viewInsets.bottom + 20,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        elemento.codigo,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${elemento.sector} · ${elemento.cara}',
                        style: const TextStyle(
                          fontSize: 16,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Partida activa: ${partida.nombre}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Estado de avance',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          ChoiceChip(
                            label: const Text('100%'),
                            selected:
                                estadoTemp == EstadoAvanceElemento.completo,
                            onSelected: (_) {
                              setModalState(() {
                                estadoTemp = EstadoAvanceElemento.completo;
                                porcentajeTemp = 100;
                              });
                            },
                          ),
                          ChoiceChip(
                            label: const Text('En proceso'),
                            selected:
                                estadoTemp == EstadoAvanceElemento.enProceso,
                            onSelected: (_) {
                              setModalState(() {
                                estadoTemp = EstadoAvanceElemento.enProceso;
                                if (porcentajeTemp == 100 ||
                                    porcentajeTemp == 0) {
                                  porcentajeTemp = 50;
                                }
                              });
                            },
                          ),
                          ChoiceChip(
                            label: const Text('Pendiente'),
                            selected:
                                estadoTemp == EstadoAvanceElemento.pendiente,
                            onSelected: (_) {
                              setModalState(() {
                                estadoTemp = EstadoAvanceElemento.pendiente;
                                porcentajeTemp = 0;
                              });
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      Text(
                        'Porcentaje: ${porcentajeTemp.round()}%',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Slider(
                        value: porcentajeTemp,
                        min: 0,
                        max: 100,
                        divisions: 20,
                        label: '${porcentajeTemp.round()}%',
                        onChanged: elemento.permiteAvance
                            ? (value) {
                                setModalState(() {
                                  porcentajeTemp = value;

                                  if (value == 100) {
                                    estadoTemp = EstadoAvanceElemento.completo;
                                  } else if (value == 0) {
                                    estadoTemp = EstadoAvanceElemento.pendiente;
                                  } else {
                                    estadoTemp = EstadoAvanceElemento.enProceso;
                                  }
                                });
                              }
                            : null,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Nueva observación de calidad',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: descripcionObservacionController,
                        maxLines: 4,
                        decoration: InputDecoration(
                          hintText:
                              'Ejemplo: Mancha visible en borde superior o falta retoque en esquina.',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF2F2F7),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.black12),
                        ),
                        child: const Text(
                          'Foto: preparada para la siguiente fase del módulo.',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.black54,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () {
                            final descripcionObservacion =
                                descripcionObservacionController.text.trim();

                            _avancesRepository.guardarAvance(
                              casaId: casa.id,
                              partidaId: partida.id,
                              elemento: elemento,
                              porcentaje: porcentajeTemp.round(),
                              estado: estadoTemp,
                              actualizadoPor: _usuariosRepository
                                  .usuarioDemoPrincipal.nombre,
                            );

                            if (descripcionObservacion.isNotEmpty) {
                              _observacionesRepository.agregarObservacion(
                                ObservacionCalidad(
                                  id: '${DateTime.now().millisecondsSinceEpoch}-${elemento.id}',
                                  casaId: casa.id,
                                  casaNombre: casa.nombre,
                                  partidaId: partida.id,
                                  partidaNombre: partida.nombre,
                                  elementoPlanoId: elemento.id,
                                  elementoCodigo: elemento.codigo,
                                  sector: elemento.sector,
                                  cara: elemento.cara,
                                  nivelEtiqueta: _tituloPlano,
                                  descripcion: descripcionObservacion,
                                  fechaCreacion: DateTime.now(),
                                  creadaPor: _usuariosRepository
                                      .usuarioDemoPrincipal.nombre,
                                  estado: EstadoObservacion.pendiente,
                                ),
                              );
                            }

                            if (mounted) {
                              setState(() {});
                            }
                            Navigator.pop(context);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.black,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text('Guardar cambios'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    descripcionObservacionController.dispose();
  }

  Future<void> _mostrarElementosNivel({
    required CasaModel casa,
    required PartidaCalidadModel partida,
    required List<ElementoPlanoModel> elementos,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        final pintables =
            elementos.where((elemento) => elemento.permiteAvance).toList();

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Elementos - $_tituloPlano',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Selecciona un muro para registrar avance u observaciones.',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade700,
                  ),
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: pintables.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final elemento = pintables[index];
                      final avance = _avancesRepository.obtenerAvance(
                        casaId: casa.id,
                        partidaId: partida.id,
                        elemento: elemento,
                      );

                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text('${elemento.sector} · ${elemento.cara}'),
                        subtitle: Text(
                          '${elemento.codigo} · ${avance.porcentaje}% · ${avance.estado.etiqueta}',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () async {
                          Navigator.pop(context);
                          await _editarElemento(
                            casa: casa,
                            elemento: elemento,
                            partida: partida,
                          );
                        },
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

  Color _colorPorEstado(
    ElementoPlanoModel elemento,
    AvanceElementoCalidad avance,
  ) {
    if (!elemento.permiteAvance) {
      return const Color(0xFFBFC3C9).withValues(alpha: 0.02);
    }

    switch (avance.estado) {
      case EstadoAvanceElemento.completo:
        return const Color(0xFF34C759).withValues(alpha: 0.03);
      case EstadoAvanceElemento.enProceso:
        return const Color(0xFFFF9F0A).withValues(alpha: 0.03);
      case EstadoAvanceElemento.pendiente:
        return const Color(0xFFFF3B30).withValues(alpha: 0.02);
    }
  }

  Color _bordePorEstado(
    ElementoPlanoModel elemento,
    AvanceElementoCalidad avance,
  ) {
    if (!elemento.permiteAvance) {
      return const Color(0xFF8E8E93).withValues(alpha: 0.55);
    }

    switch (avance.estado) {
      case EstadoAvanceElemento.completo:
        return const Color(0xFF28A745).withValues(alpha: 0.72);
      case EstadoAvanceElemento.enProceso:
        return const Color(0xFFFF9500).withValues(alpha: 0.72);
      case EstadoAvanceElemento.pendiente:
        return const Color(0xFFD93025).withValues(alpha: 0.68);
    }
  }

  void _mostrarLeyenda() {
    showDialog<void>(
      context: context,
      builder: (_) => const AlertDialog(
        title: Text('Leyenda'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _LeyendaItem(color: Color(0x8034C759), texto: '100%'),
            SizedBox(height: 10),
            _LeyendaItem(color: Color(0x80FF9F0A), texto: 'En proceso'),
            SizedBox(height: 10),
            _LeyendaItem(color: Color(0x80FF3B30), texto: 'Pendiente'),
            SizedBox(height: 10),
            _LeyendaItem(color: Color(0x80BFC3C9), texto: 'No editable'),
          ],
        ),
      ),
    );
  }

  Future<void> _mostrarResumenPanel({
    required double avanceGeneral,
    required int completos,
    required int enProceso,
    required int pendientes,
    required int cielos,
    required int noEditables,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.analytics_outlined),
                    SizedBox(width: 8),
                    Text(
                      'Resumen',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Avance general: ${avanceGeneral.toStringAsFixed(1)}%',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Estructura nueva: casa + partida + elemento',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.black54,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _ChipResumen(
                      texto: '100%: $completos',
                      color: const Color(0x8034C759),
                    ),
                    _ChipResumen(
                      texto: 'Proceso: $enProceso',
                      color: const Color(0x80FF9F0A),
                    ),
                    _ChipResumen(
                      texto: 'Pendientes: $pendientes',
                      color: const Color(0x80FF3B30),
                    ),
                    if (cielos > 0)
                      _ChipResumen(
                        texto: 'Cielos: $cielos',
                        color: const Color(0x80BFD7FF),
                      ),
                    _ChipResumen(
                      texto: 'No editables: $noEditables',
                      color: const Color(0x80BFC3C9),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  int _conteoPorEstado({
    required CasaModel casa,
    required List<ElementoPlanoModel> elementos,
    required String partidaId,
    required EstadoAvanceElemento estado,
  }) {
    return elementos.where((elemento) {
      if (!elemento.permiteAvance) {
        return false;
      }

      final avance = _avancesRepository.obtenerAvance(
        casaId: casa.id,
        partidaId: partidaId,
        elemento: elemento,
      );
      return avance.estado == estado;
    }).length;
  }

  int _conteoNoEditables(List<ElementoPlanoModel> elementos) {
    return elementos.where((elemento) => !elemento.permiteAvance).length;
  }

  int _conteoCielos(List<ElementoPlanoModel> elementos) {
    return elementos
        .where((elemento) => elemento.tipo == TipoElementoPlano.cielo)
        .length;
  }

  double _avanceGeneral({
    required CasaModel casa,
    required List<ElementoPlanoModel> elementos,
    required String partidaId,
  }) {
    final pintables =
        elementos.where((elemento) => elemento.permiteAvance).toList();
    if (pintables.isEmpty) {
      return 0;
    }

    final suma = pintables.fold<int>(0, (acumulado, elemento) {
      final avance = _avancesRepository.obtenerAvance(
        casaId: casa.id,
        partidaId: partidaId,
        elemento: elemento,
      );
      return acumulado + avance.porcentaje;
    });

    return suma / pintables.length;
  }

  @override
  void dispose() {
    _disenoFocusNode.dispose();
    _transformationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final casa = ModalRoute.of(context)!.settings.arguments as CasaModel;
    final partida = _partidaActiva(casa);
    final partidasDisponibles = _partidasDisponibles(casa);

    return AnimatedBuilder(
      animation: _avancesRepository,
      builder: (context, _) {
        final size = MediaQuery.of(context).size;
        final esDesktop = size.width >= 1180;
        final elementos = _elementosInteractivos(
          _elementosRepository.obtenerPorPlanoYNivel(
            casa.planoId,
            _nivelActual,
          ),
          partida,
        );
        final zonasActuales = _zonasActuales(elementos);
        final elementoSeleccionado =
            elementos.any((e) => e.id == _elementoSeleccionado?.id)
                ? _elementoSeleccionado
                : null;
        final zonaSeleccionada = elementoSeleccionado == null
            ? null
            : _borradorZona ?? zonasActuales[elementoSeleccionado.id];
        final ultimaObservacionSeleccionada = _ultimaObservacionElemento(
          casa: casa,
          partida: partida,
          elemento: elementoSeleccionado,
        );
        final avanceGeneral = _avanceGeneral(
          casa: casa,
          elementos: elementos,
          partidaId: partida.id,
        );
        final completos = _conteoPorEstado(
          casa: casa,
          elementos: elementos,
          partidaId: partida.id,
          estado: EstadoAvanceElemento.completo,
        );
        final enProceso = _conteoPorEstado(
          casa: casa,
          elementos: elementos,
          partidaId: partida.id,
          estado: EstadoAvanceElemento.enProceso,
        );
        final pendientes = _conteoPorEstado(
          casa: casa,
          elementos: elementos,
          partidaId: partida.id,
          estado: EstadoAvanceElemento.pendiente,
        );
        final noEditables = _conteoNoEditables(elementos);
        final cielos = _conteoCielos(elementos);

        return Scaffold(
          backgroundColor: const Color(0xFFF2F2F7),
          appBar: esDesktop
              ? AppBar(
                  toolbarHeight: 52,
                  titleSpacing: 16,
                  backgroundColor: const Color(0xFF1F1F21),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  title: Row(
                    children: [
                      Text(
                        'Plano - ${casa.nombre}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(width: 24),
                      Text(
                        partida.nombre.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFFD5D5D8),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 18),
                      Text(
                        _tituloPlano.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFFD5D5D8),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  actions: [
                    TextButton.icon(
                      onPressed: _alternarZonas,
                      icon: Icon(
                        _mostrarZonas
                            ? Icons.visibility_off_outlined
                            : Icons.grid_view_outlined,
                        size: 18,
                        color: Colors.white,
                      ),
                      label: Text(
                        _mostrarZonas ? 'Ocultar zonas' : 'Mostrar zonas',
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: _reiniciarVista,
                      child: const Text(
                        'Reiniciar Vista',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                )
              : AppBar(
                  title: Text('Plano - ${casa.nombre}'),
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                  elevation: 0,
                  actions: [
                    IconButton(
                      onPressed: _alternarZonas,
                      icon: Icon(
                        _mostrarZonas
                            ? Icons.visibility_off_outlined
                            : Icons.grid_view_outlined,
                      ),
                    ),
                    IconButton(
                      onPressed: _mostrarLeyenda,
                      icon: const Icon(Icons.info_outline),
                    ),
                    IconButton(
                      onPressed: _reiniciarVista,
                      icon: const Icon(Icons.center_focus_strong),
                    ),
                  ],
                ),
          body: esDesktop
              ? _PlanoDesktopLayout(
                  tituloPlano: _tituloPlano,
                  partida: partida,
                  partidasDisponibles: partidasDisponibles,
                  nivelActual: _nivelActual,
                  planoActual: _planoActual,
                  aspectRatioActual: _aspectRatioActual,
                  mostrarZonas: _modoDiseno ? false : _mostrarZonas,
                  modoDiseno: _modoDiseno,
                  herramientaDiseno: _herramientaDiseno,
                  elementos: elementos,
                  zonasActuales: zonasActuales,
                  zonaSeleccionada: zonaSeleccionada,
                  elementoSeleccionado: elementoSeleccionado,
                  ultimaObservacionSeleccionada: ultimaObservacionSeleccionada,
                  obtenerAvance: (elemento) => _avancesRepository.obtenerAvance(
                    casaId: casa.id,
                    partidaId: partida.id,
                    elemento: elemento,
                  ),
                  colorPorEstado: _colorPorEstado,
                  bordePorEstado: _bordePorEstado,
                  onSeleccionarPartida: _seleccionarPartida,
                  onCambiarNivel: _cambiarNivel,
                  onAlternarModoDiseno: _alternarModoDiseno,
                  onSeleccionarHerramientaDiseno: _seleccionarHerramientaDiseno,
                  onElementoTap: (elemento) {
                    _seleccionarElemento(elemento);
                    if (!_modoDiseno) {
                      _editarElemento(
                        casa: casa,
                        elemento: elemento,
                        partida: partida,
                      );
                    }
                  },
                  onVerElementos: () => _mostrarElementosNivel(
                    casa: casa,
                    partida: partida,
                    elementos: elementos,
                  ),
                  onVerResumen: () => _mostrarResumenPanel(
                    avanceGeneral: avanceGeneral,
                    completos: completos,
                    enProceso: enProceso,
                    pendientes: pendientes,
                    cielos: cielos,
                    noEditables: noEditables,
                  ),
                  onEditarElemento: elementoSeleccionado == null
                      ? null
                      : () => _editarElemento(
                            casa: casa,
                            elemento: elementoSeleccionado,
                            partida: partida,
                          ),
                  onConfirmarZonaSeleccionada:
                      elementoSeleccionado == null || _borradorZona == null
                          ? null
                          : _confirmarDiseno,
                  onRestablecerZonaSeleccionada: elementoSeleccionado == null
                      ? null
                      : _restablecerZonaSeleccionada,
                  onDisenoStart: _iniciarDiseno,
                  onDisenoUpdate: _actualizarDiseno,
                  onDisenoEnd: _terminarTrazadoDiseno,
                  onConfirmarDiseno: _confirmarDiseno,
                  disenoFocusNode: _disenoFocusNode,
                  transformationController: _transformationController,
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Text(
                        'Partida activa: ${partida.nombre}. Toca un muro para registrar avance u observaciones, o usa la lista si te acomoda más.',
                        style: const TextStyle(
                          fontSize: 15,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: partidasDisponibles
                              .map(
                                (item) => ChoiceChip(
                                  label: Text(item.nombre),
                                  selected: item.id == partida.id,
                                  onSelected: (_) =>
                                      _seleccionarPartida(item.id),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () =>
                                  _cambiarNivel(PlanoNivel.primerNivel),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: Colors.black,
                                elevation: 0.8,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                ),
                              ),
                              child: const Text(
                                'Primer nivel',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () =>
                                  _cambiarNivel(PlanoNivel.segundoNivel),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: Colors.black,
                                elevation: 0.8,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                ),
                              ),
                              child: const Text(
                                'Segundo nivel',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 6, bottom: 10),
                      child: Text(
                        _tituloPlano,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: _PlanoCanvas(
                          planoActual: _planoActual,
                          aspectRatioActual: _aspectRatioActual,
                          elementos: elementos,
                          mostrarZonas: _mostrarZonas,
                          modoDiseno: false,
                          elementoActivoId: null,
                          zonasActuales: zonasActuales,
                          borradorZona: null,
                          transformationController: _transformationController,
                          obtenerAvance: (elemento) =>
                              _avancesRepository.obtenerAvance(
                            casaId: casa.id,
                            partidaId: partida.id,
                            elemento: elemento,
                          ),
                          colorPorEstado: _colorPorEstado,
                          bordePorEstado: _bordePorEstado,
                          onElementoTap: (elemento) {
                            _editarElemento(
                              casa: casa,
                              elemento: elemento,
                              partida: partida,
                            );
                          },
                          onDisenoStart: (_) {},
                          onDisenoUpdate: (_) {},
                          onDisenoEnd: () {},
                          onConfirmarDiseno: () {},
                          disenoFocusNode: null,
                        ),
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }
}

class _PlanoDesktopLayout extends StatelessWidget {
  const _PlanoDesktopLayout({
    required this.tituloPlano,
    required this.partida,
    required this.partidasDisponibles,
    required this.nivelActual,
    required this.planoActual,
    required this.aspectRatioActual,
    required this.mostrarZonas,
    required this.modoDiseno,
    required this.herramientaDiseno,
    required this.elementos,
    required this.zonasActuales,
    required this.zonaSeleccionada,
    required this.elementoSeleccionado,
    required this.ultimaObservacionSeleccionada,
    required this.obtenerAvance,
    required this.colorPorEstado,
    required this.bordePorEstado,
    required this.onSeleccionarPartida,
    required this.onCambiarNivel,
    required this.onAlternarModoDiseno,
    required this.onSeleccionarHerramientaDiseno,
    required this.onElementoTap,
    required this.onVerElementos,
    required this.onVerResumen,
    required this.onEditarElemento,
    required this.onConfirmarZonaSeleccionada,
    required this.onRestablecerZonaSeleccionada,
    required this.onDisenoStart,
    required this.onDisenoUpdate,
    required this.onDisenoEnd,
    required this.onConfirmarDiseno,
    required this.disenoFocusNode,
    required this.transformationController,
  });

  final String tituloPlano;
  final PartidaCalidadModel partida;
  final List<PartidaCalidadModel> partidasDisponibles;
  final PlanoNivel nivelActual;
  final String planoActual;
  final double aspectRatioActual;
  final bool mostrarZonas;
  final bool modoDiseno;
  final _HerramientaDiseno herramientaDiseno;
  final List<ElementoPlanoModel> elementos;
  final Map<String, _ZonaEditable> zonasActuales;
  final _ZonaEditable? zonaSeleccionada;
  final ElementoPlanoModel? elementoSeleccionado;
  final ObservacionCalidad? ultimaObservacionSeleccionada;
  final AvanceElementoCalidad Function(ElementoPlanoModel elemento)
      obtenerAvance;
  final Color Function(
    ElementoPlanoModel elemento,
    AvanceElementoCalidad avance,
  ) colorPorEstado;
  final Color Function(
    ElementoPlanoModel elemento,
    AvanceElementoCalidad avance,
  ) bordePorEstado;
  final ValueChanged<String> onSeleccionarPartida;
  final ValueChanged<PlanoNivel> onCambiarNivel;
  final VoidCallback onAlternarModoDiseno;
  final ValueChanged<_HerramientaDiseno> onSeleccionarHerramientaDiseno;
  final ValueChanged<ElementoPlanoModel> onElementoTap;
  final VoidCallback onVerElementos;
  final VoidCallback onVerResumen;
  final VoidCallback? onEditarElemento;
  final VoidCallback? onConfirmarZonaSeleccionada;
  final VoidCallback? onRestablecerZonaSeleccionada;
  final ValueChanged<PuntoPlanoNormalizado> onDisenoStart;
  final ValueChanged<PuntoPlanoNormalizado> onDisenoUpdate;
  final VoidCallback onDisenoEnd;
  final VoidCallback onConfirmarDiseno;
  final FocusNode disenoFocusNode;
  final TransformationController transformationController;

  @override
  Widget build(BuildContext context) {
    final avanceSeleccionado = elementoSeleccionado == null
        ? null
        : obtenerAvance(elementoSeleccionado!);

    return Column(
      children: [
        Container(
          color: const Color(0xFFF7F7F8),
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: partidasDisponibles
                          .map(
                            (item) => ChoiceChip(
                              label: Text(item.nombre),
                              selected: item.id == partida.id,
                              onSelected: (_) => onSeleccionarPartida(item.id),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SegmentedButton<PlanoNivel>(
                    segments: const [
                      ButtonSegment(
                        value: PlanoNivel.primerNivel,
                        label: Text('Primer nivel'),
                      ),
                      ButtonSegment(
                        value: PlanoNivel.segundoNivel,
                        label: Text('Segundo nivel'),
                      ),
                    ],
                    selected: {nivelActual},
                    onSelectionChanged: (value) {
                      onCambiarNivel(value.first);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text(
                    modoDiseno
                        ? 'Modo diseno activo: selecciona un muro y arrastra su nueva zona.'
                        : 'Modo visual: ${mostrarZonas ? 'delimitaciones activas' : 'solo plano'}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: Colors.black54,
                    ),
                  ),
                  const Spacer(),
                  OutlinedButton.icon(
                    onPressed: onVerElementos,
                    icon: const Icon(Icons.view_list_outlined),
                    label: const Text('Listado'),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: onVerResumen,
                    icon: const Icon(Icons.analytics_outlined),
                    label: const Text('Resumen'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: onAlternarModoDiseno,
                    icon: Icon(
                      modoDiseno
                          ? Icons.design_services_outlined
                          : Icons.straighten_outlined,
                    ),
                    label: Text(
                      modoDiseno ? 'Salir diseno' : 'Modo diseno',
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: modoDiseno
                          ? const Color(0xFF1F6FEB)
                          : const Color(0xFF222326),
                      foregroundColor: Colors.white,
                    ),
                  ),
                  if (modoDiseno) ...[
                    const SizedBox(width: 8),
                    SegmentedButton<_HerramientaDiseno>(
                      segments: const [
                        ButtonSegment(
                          value: _HerramientaDiseno.rectangulo,
                          label: Text('Rectangulo'),
                          icon: Icon(Icons.crop_square),
                        ),
                      ],
                      selected: {herramientaDiseno},
                      onSelectionChanged: (value) {
                        onSeleccionarHerramientaDiseno(value.first);
                      },
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 12, 18),
                  child: _PlanoCanvas(
                    planoActual: planoActual,
                    aspectRatioActual: aspectRatioActual,
                    elementos: elementos,
                    mostrarZonas: mostrarZonas,
                    modoDiseno: modoDiseno,
                    elementoActivoId: elementoSeleccionado?.id,
                    zonasActuales: zonasActuales,
                    borradorZona: zonaSeleccionada != null &&
                            elementoSeleccionado != null &&
                            zonasActuales[elementoSeleccionado!.id] !=
                                zonaSeleccionada
                        ? zonaSeleccionada
                        : null,
                    transformationController: transformationController,
                    obtenerAvance: obtenerAvance,
                    colorPorEstado: colorPorEstado,
                    bordePorEstado: bordePorEstado,
                    onElementoTap: onElementoTap,
                    onDisenoStart: onDisenoStart,
                    onDisenoUpdate: onDisenoUpdate,
                    onDisenoEnd: onDisenoEnd,
                    onConfirmarDiseno: onConfirmarDiseno,
                    disenoFocusNode: disenoFocusNode,
                    header: tituloPlano,
                  ),
                ),
              ),
              Container(
                width: 330,
                margin: const EdgeInsets.fromLTRB(0, 0, 18, 18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: Colors.black12),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'EDICION DEL ELEMENTO',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _PanelField(
                        label: 'Partida activa',
                        value: partida.nombre,
                      ),
                      const SizedBox(height: 12),
                      _PanelField(
                        label: 'Nivel',
                        value: tituloPlano,
                      ),
                      const SizedBox(height: 12),
                      _PanelField(
                        label: 'Modo',
                        value: modoDiseno ? 'Diseno manual' : 'Operacion',
                      ),
                      const SizedBox(height: 18),
                      if (elementoSeleccionado == null) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF7F7F8),
                            border: Border.all(color: Colors.black12),
                          ),
                          child: const Text(
                            'Selecciona una delimitacion en el plano para ver su detalle aqui.',
                            style: TextStyle(height: 1.45),
                          ),
                        ),
                      ] else ...[
                        _PanelField(
                          label: 'Codigo',
                          value: elementoSeleccionado!.codigo,
                        ),
                        const SizedBox(height: 12),
                        _PanelField(
                          label: 'Sector',
                          value: elementoSeleccionado!.sector,
                        ),
                        const SizedBox(height: 12),
                        _PanelField(
                          label: 'Cara',
                          value: elementoSeleccionado!.cara,
                        ),
                        if (zonaSeleccionada != null) ...[
                          const SizedBox(height: 12),
                          _PanelField(
                            label: 'Zona',
                            value:
                                'x:${zonaSeleccionada!.left.toStringAsFixed(3)}  y:${zonaSeleccionada!.top.toStringAsFixed(3)}',
                          ),
                          const SizedBox(height: 12),
                          _PanelField(
                            label: 'Tamano',
                            value:
                                'w:${zonaSeleccionada!.width.toStringAsFixed(3)}  h:${zonaSeleccionada!.height.toStringAsFixed(3)}',
                          ),
                        ],
                        if (modoDiseno) ...[
                          const SizedBox(height: 14),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF7F7F8),
                              border: Border.all(color: Colors.black12),
                            ),
                            child: const Text(
                              'Con el modo diseno activo, arrastra sobre el plano limpio desde donde empieza el muro hasta donde quieres que llegue. Cuando el borrador quede bien, presiona Enter o usa Confirmar zona para convertirlo en una marca interactiva.',
                              style: TextStyle(height: 1.45),
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: onConfirmarZonaSeleccionada,
                              icon: const Icon(Icons.keyboard_return_outlined),
                              label: const Text('Confirmar zona'),
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: onRestablecerZonaSeleccionada,
                              icon: const Icon(Icons.refresh_outlined),
                              label: const Text('Restablecer zona'),
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF7F7F8),
                            border: Border.all(color: Colors.black12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'AVANCE ACTUAL',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.4,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                '${avanceSeleccionado?.porcentaje ?? 0}%',
                                style: const TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                avanceSeleccionado?.estado.etiqueta ??
                                    'Sin avance',
                                style: const TextStyle(color: Colors.black54),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF7F7F8),
                            border: Border.all(color: Colors.black12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'ULTIMA OBSERVACION',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.4,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                ultimaObservacionSeleccionada
                                        ?.estado.etiqueta ??
                                    'Sin observaciones',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                ultimaObservacionSeleccionada?.descripcion ??
                                    'Aun no hay detalle registrado para este elemento.',
                                style: const TextStyle(
                                  color: Colors.black87,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: onEditarElemento,
                            icon: const Icon(Icons.edit_outlined),
                            label: const Text('Editar elemento'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF2E6BFF),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PlanoCanvas extends StatelessWidget {
  const _PlanoCanvas({
    required this.planoActual,
    required this.aspectRatioActual,
    required this.elementos,
    required this.mostrarZonas,
    required this.modoDiseno,
    required this.elementoActivoId,
    required this.zonasActuales,
    required this.borradorZona,
    required this.transformationController,
    required this.obtenerAvance,
    required this.colorPorEstado,
    required this.bordePorEstado,
    required this.onElementoTap,
    required this.onDisenoStart,
    required this.onDisenoUpdate,
    required this.onDisenoEnd,
    required this.onConfirmarDiseno,
    required this.disenoFocusNode,
    this.header,
  });

  final String planoActual;
  final double aspectRatioActual;
  final List<ElementoPlanoModel> elementos;
  final bool mostrarZonas;
  final bool modoDiseno;
  final String? elementoActivoId;
  final Map<String, _ZonaEditable> zonasActuales;
  final _ZonaEditable? borradorZona;
  final TransformationController transformationController;
  final AvanceElementoCalidad Function(ElementoPlanoModel elemento)
      obtenerAvance;
  final Color Function(
    ElementoPlanoModel elemento,
    AvanceElementoCalidad avance,
  ) colorPorEstado;
  final Color Function(
    ElementoPlanoModel elemento,
    AvanceElementoCalidad avance,
  ) bordePorEstado;
  final ValueChanged<ElementoPlanoModel> onElementoTap;
  final ValueChanged<PuntoPlanoNormalizado> onDisenoStart;
  final ValueChanged<PuntoPlanoNormalizado> onDisenoUpdate;
  final VoidCallback onDisenoEnd;
  final VoidCallback onConfirmarDiseno;
  final FocusNode? disenoFocusNode;
  final String? header;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.black12),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Column(
          children: [
            if (header != null)
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: const BoxDecoration(
                  color: Color(0xFFF7F7F8),
                  border: Border(
                    bottom: BorderSide(color: Color(0x14000000)),
                  ),
                ),
                child: Text(
                  header!,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            Expanded(
              child: Center(
                child: Focus(
                  focusNode: disenoFocusNode,
                  autofocus: modoDiseno,
                  onKeyEvent: (node, event) {
                    if (modoDiseno &&
                        event is KeyDownEvent &&
                        event.logicalKey == LogicalKeyboardKey.enter) {
                      onConfirmarDiseno();
                      return KeyEventResult.handled;
                    }
                    return KeyEventResult.ignored;
                  },
                  child: InteractiveViewer(
                    transformationController: transformationController,
                    boundaryMargin: const EdgeInsets.all(220),
                    minScale: 0.9,
                    maxScale: 8.0,
                    panEnabled: true,
                    scaleEnabled: true,
                    child: AspectRatio(
                      aspectRatio: aspectRatioActual,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          return Stack(
                            children: [
                              Positioned.fill(
                                child: Image.asset(
                                  planoActual,
                                  fit: BoxFit.contain,
                                  filterQuality: FilterQuality.high,
                                  errorBuilder: (_, __, ___) {
                                    return Center(
                                      child: Text(
                                        'No se pudo cargar:\n$planoActual',
                                        textAlign: TextAlign.center,
                                      ),
                                    );
                                  },
                                ),
                              ),
                              if (elementos.isEmpty)
                                const Positioned.fill(
                                  child: Center(
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: Color(0xEFFFFFFF),
                                        borderRadius: BorderRadius.all(
                                          Radius.circular(12),
                                        ),
                                      ),
                                      child: Padding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 18,
                                          vertical: 14,
                                        ),
                                        child: Text(
                                          'Esta partida aun no tiene zonas configuradas sobre este plano.',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              Positioned.fill(
                                child: _PlanoInteractivoLayer(
                                  elementos: elementos,
                                  mostrarOverlay: mostrarZonas,
                                  modoDiseno: modoDiseno,
                                  elementoActivoId: elementoActivoId,
                                  zonasActuales: zonasActuales,
                                  borradorZona: borradorZona,
                                  obtenerAvance: obtenerAvance,
                                  colorPorEstado: colorPorEstado,
                                  bordePorEstado: bordePorEstado,
                                  onElementoTap: onElementoTap,
                                  onDisenoStart: onDisenoStart,
                                  onDisenoUpdate: onDisenoUpdate,
                                  onDisenoEnd: onDisenoEnd,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PanelField extends StatelessWidget {
  const _PanelField({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Colors.black54,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.black12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(value),
        ),
      ],
    );
  }
}

class _PlanoInteractivoLayer extends StatelessWidget {
  const _PlanoInteractivoLayer({
    required this.elementos,
    required this.mostrarOverlay,
    required this.modoDiseno,
    required this.elementoActivoId,
    required this.zonasActuales,
    required this.borradorZona,
    required this.obtenerAvance,
    required this.colorPorEstado,
    required this.bordePorEstado,
    required this.onElementoTap,
    required this.onDisenoStart,
    required this.onDisenoUpdate,
    required this.onDisenoEnd,
  });

  final List<ElementoPlanoModel> elementos;
  final bool mostrarOverlay;
  final bool modoDiseno;
  final String? elementoActivoId;
  final Map<String, _ZonaEditable> zonasActuales;
  final _ZonaEditable? borradorZona;
  final AvanceElementoCalidad Function(ElementoPlanoModel elemento)
      obtenerAvance;
  final Color Function(
    ElementoPlanoModel elemento,
    AvanceElementoCalidad avance,
  ) colorPorEstado;
  final Color Function(
    ElementoPlanoModel elemento,
    AvanceElementoCalidad avance,
  ) bordePorEstado;
  final ValueChanged<ElementoPlanoModel> onElementoTap;
  final ValueChanged<PuntoPlanoNormalizado> onDisenoStart;
  final ValueChanged<PuntoPlanoNormalizado> onDisenoUpdate;
  final VoidCallback onDisenoEnd;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        final entradas = elementos
            .map(
              (elemento) => _PlanoElementoEntrada(
                elemento: elemento,
                avance: obtenerAvance(elemento),
                path: _pathParaZona(zonasActuales[elemento.id]!, size),
              ),
            )
            .toList();

        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTapDown: (details) {
            final posicion = details.localPosition;

            for (final entrada in entradas.reversed) {
              if (!entrada.elemento.permiteAvance) {
                continue;
              }
              if (entrada.path.contains(posicion)) {
                onElementoTap(entrada.elemento);
                return;
              }
            }
          },
          onPanStart: modoDiseno && elementoActivoId != null
              ? (details) {
                  onDisenoStart(_normalizar(details.localPosition, size));
                }
              : null,
          onPanUpdate: modoDiseno && elementoActivoId != null
              ? (details) {
                  onDisenoUpdate(_normalizar(details.localPosition, size));
                }
              : null,
          onPanEnd: modoDiseno && elementoActivoId != null
              ? (_) => onDisenoEnd()
              : null,
          child: CustomPaint(
            painter: _PlanoInteractivoPainter(
              entradas: entradas,
              mostrarOverlay: mostrarOverlay,
              modoDiseno: modoDiseno,
              elementoActivoId: elementoActivoId,
              borradorZona: borradorZona,
              colorPorEstado: colorPorEstado,
              bordePorEstado: bordePorEstado,
            ),
          ),
        );
      },
    );
  }

  Path _pathParaZona(_ZonaEditable zona, Size size) {
    final path = Path();
    final primero = zona.vertices.first;
    path.moveTo(primero.x * size.width, primero.y * size.height);
    for (final punto in zona.vertices.skip(1)) {
      path.lineTo(punto.x * size.width, punto.y * size.height);
    }
    path.close();
    return path;
  }

  PuntoPlanoNormalizado _normalizar(Offset posicion, Size size) {
    return PuntoPlanoNormalizado(
      (posicion.dx / size.width).clamp(0.0, 1.0),
      (posicion.dy / size.height).clamp(0.0, 1.0),
    );
  }
}

class _PlanoElementoEntrada {
  const _PlanoElementoEntrada({
    required this.elemento,
    required this.avance,
    required this.path,
  });

  final ElementoPlanoModel elemento;
  final AvanceElementoCalidad avance;
  final Path path;
}

class _PlanoInteractivoPainter extends CustomPainter {
  const _PlanoInteractivoPainter({
    required this.entradas,
    required this.mostrarOverlay,
    required this.modoDiseno,
    required this.elementoActivoId,
    required this.borradorZona,
    required this.colorPorEstado,
    required this.bordePorEstado,
  });

  final List<_PlanoElementoEntrada> entradas;
  final bool mostrarOverlay;
  final bool modoDiseno;
  final String? elementoActivoId;
  final _ZonaEditable? borradorZona;
  final Color Function(
    ElementoPlanoModel elemento,
    AvanceElementoCalidad avance,
  ) colorPorEstado;
  final Color Function(
    ElementoPlanoModel elemento,
    AvanceElementoCalidad avance,
  ) bordePorEstado;

  @override
  void paint(Canvas canvas, Size size) {
    if (mostrarOverlay) {
      for (final entrada in entradas) {
        final elemento = entrada.elemento;
        final avance = entrada.avance;
        final path = entrada.path;

        final fillPaint = Paint()
          ..color = colorPorEstado(elemento, avance)
          ..style = PaintingStyle.fill;
        final strokePaint = Paint()
          ..color = bordePorEstado(elemento, avance)
          ..strokeWidth = 1.1
          ..style = PaintingStyle.stroke;

        canvas.drawPath(path, fillPaint);
        canvas.drawPath(path, strokePaint);
      }
    }

    if (modoDiseno && elementoActivoId != null) {
      final entradaActiva =
          entradas.where((e) => e.elemento.id == elementoActivoId);
      if (entradaActiva.isNotEmpty) {
        final highlightPaint = Paint()
          ..color = const Color(0xFF1F6FEB)
          ..strokeWidth = 2.0
          ..style = PaintingStyle.stroke;
        canvas.drawPath(entradaActiva.first.path, highlightPaint);
      }
    }

    if (borradorZona != null) {
      final draftPath = Path();
      final primero = borradorZona!.vertices.first;
      draftPath.moveTo(primero.x * size.width, primero.y * size.height);
      for (final punto in borradorZona!.vertices.skip(1)) {
        draftPath.lineTo(punto.x * size.width, punto.y * size.height);
      }
      draftPath.close();

      final fillPaint = Paint()
        ..color = const Color(0x331F6FEB)
        ..style = PaintingStyle.fill;
      final strokePaint = Paint()
        ..color = const Color(0xFF1F6FEB)
        ..strokeWidth = 2.2
        ..style = PaintingStyle.stroke;

      canvas.drawPath(draftPath, fillPaint);
      canvas.drawPath(draftPath, strokePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _PlanoInteractivoPainter oldDelegate) {
    return oldDelegate.entradas != entradas ||
        oldDelegate.mostrarOverlay != mostrarOverlay ||
        oldDelegate.modoDiseno != modoDiseno ||
        oldDelegate.elementoActivoId != elementoActivoId ||
        oldDelegate.borradorZona != borradorZona;
  }
}

class _ZonaEditable {
  const _ZonaEditable({
    required this.vertices,
  });

  factory _ZonaEditable.rectangulo({
    required double left,
    required double top,
    required double width,
    required double height,
  }) {
    return _ZonaEditable(
      vertices: [
        PuntoPlanoNormalizado(left, top),
        PuntoPlanoNormalizado(left + width, top),
        PuntoPlanoNormalizado(left + width, top + height),
        PuntoPlanoNormalizado(left, top + height),
      ],
    );
  }

  factory _ZonaEditable.desdePuntos(
    PuntoPlanoNormalizado inicio,
    PuntoPlanoNormalizado fin,
  ) {
    final left = inicio.x <= fin.x ? inicio.x : fin.x;
    final top = inicio.y <= fin.y ? inicio.y : fin.y;
    final right = inicio.x >= fin.x ? inicio.x : fin.x;
    final bottom = inicio.y >= fin.y ? inicio.y : fin.y;

    return _ZonaEditable.rectangulo(
      left: left,
      top: top,
      width: right - left,
      height: bottom - top,
    );
  }

  final List<PuntoPlanoNormalizado> vertices;

  double get left => vertices.map((p) => p.x).reduce((a, b) => a < b ? a : b);
  double get top => vertices.map((p) => p.y).reduce((a, b) => a < b ? a : b);
  double get right => vertices.map((p) => p.x).reduce((a, b) => a > b ? a : b);
  double get bottom => vertices.map((p) => p.y).reduce((a, b) => a > b ? a : b);
  double get width => right - left;
  double get height => bottom - top;
}

class _ChipResumen extends StatelessWidget {
  const _ChipResumen({
    required this.texto,
    required this.color,
  });

  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        texto,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _LeyendaItem extends StatelessWidget {
  const _LeyendaItem({
    required this.color,
    required this.texto,
  });

  final Color color;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: Colors.black26),
          ),
        ),
        const SizedBox(width: 10),
        Text(texto),
      ],
    );
  }
}
