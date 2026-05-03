import 'package:flutter/material.dart';

import '../data/charlas_seguridad_catalogo_data.dart';
import '../data/charlas_seguridad_data.dart';
import '../data/prevencion_session.dart';
import '../data/programa_preventivo_data.dart';
import '../models/charla_seguridad_catalogo_model.dart';
import '../models/charla_seguridad_model.dart';
import '../models/programa_preventivo_model.dart';
import '../models/usuario_prevencion_model.dart';

class ResultadoProgramaMensual {
  final int actividadesGeneradas;
  final int charlasGeneradas;

  const ResultadoProgramaMensual({
    required this.actividadesGeneradas,
    required this.charlasGeneradas,
  });
}

/// Pantalla para crear un programa preventivo por periodo
/// o una actividad extraordinaria de terreno.
class NuevaActividadPreventivaPage extends StatefulWidget {
  const NuevaActividadPreventivaPage({
    super.key,
    this.esExtraordinaria = false,
  });

  final bool esExtraordinaria;

  @override
  State<NuevaActividadPreventivaPage> createState() =>
      _NuevaActividadPreventivaPageState();
}

class _NuevaActividadPreventivaPageState
    extends State<NuevaActividadPreventivaPage> {
  final _programaFormKey = GlobalKey<FormState>();
  final _actividadFormKey = GlobalKey<FormState>();
  final _nombreProgramaController = TextEditingController();
  final _responsableGeneralController = TextEditingController();
  final _nombreActividadController = TextEditingController();
  final _descripcionActividadController = TextEditingController();
  final _responsableActividadController = TextEditingController();
  final _sectorCharlaController = TextEditingController();

  final ProgramaPreventivoRepository _repository =
      ProgramaPreventivoRepository.instance;
  final CharlasSeguridadRepository _charlasRepository =
      CharlasSeguridadRepository.instance;
  final List<PlantillaCharlaSeguridad> _plantillasCharlas =
      CharlasSeguridadCatalogoRepository.instance.todas;

  late DateTime _periodoInicio;
  late DateTime _periodoFin;
  late DateTime _fechaActividadInicio;
  late DateTime _fechaActividadFin;
  EstadoActividadPreventiva _estadoSeleccionado =
      EstadoActividadPreventiva.pendiente;
  FrecuenciaActividadPreventiva _frecuenciaSeleccionada =
      FrecuenciaActividadPreventiva.semanal;
  TipoActividadPreventiva _tipoSeleccionado = TipoActividadPreventiva.actividad;
  String? _plantillaCharlaId;
  final Set<String> _supervisoresAsignadosIds = <String>{};
  final List<ActividadPreventivaPlan> _actividadesPlanificadas = [];

  @override
  void initState() {
    super.initState();
    final ahora = DateTime.now();
    _periodoInicio = DateTime(ahora.year, ahora.month, ahora.day);
    _periodoFin = DateTime(ahora.year, ahora.month + 1, 0);
    _fechaActividadInicio = _periodoInicio;
    _fechaActividadFin = _periodoFin;

    final session = PrevencionSession.instance;
    final usuario = session.usuarioActivo;
    final obra = session.obraActiva;
    if (usuario != null) {
      _responsableGeneralController.text = usuario.nombre;
      _responsableActividadController.text = usuario.nombre;
    }
    if (obra != null) {
      _nombreProgramaController.text = widget.esExtraordinaria
          ? 'Actividad extraordinaria - ${obra.nombre}'
          : _nombreSugeridoPrograma(
              inicio: _periodoInicio,
              fin: _periodoFin,
            );
    }
    if (widget.esExtraordinaria) {
      _frecuenciaSeleccionada = FrecuenciaActividadPreventiva.extraordinaria;
      _fechaActividadFin = _fechaActividadInicio;
    }
  }

  @override
  void dispose() {
    _nombreProgramaController.dispose();
    _responsableGeneralController.dispose();
    _nombreActividadController.dispose();
    _descripcionActividadController.dispose();
    _responsableActividadController.dispose();
    _sectorCharlaController.dispose();
    super.dispose();
  }

  PlantillaCharlaSeguridad? get _plantillaCharlaSeleccionada {
    final plantillaId = _plantillaCharlaId;
    if (plantillaId == null) {
      return null;
    }

    for (final plantilla in _plantillasCharlas) {
      if (plantilla.id == plantillaId) {
        return plantilla;
      }
    }

    return null;
  }

  List<UsuarioPrevencion> get _supervisoresDisponibles {
    final obraId = PrevencionSession.instance.obraActivaId;
    if (obraId == null) {
      return const [];
    }

    return PrevencionSession.instance.obtenerSupervisoresDeObra(obraId);
  }

  Future<void> _seleccionarFecha({
    required DateTime fechaActual,
    required ValueChanged<DateTime> onSelected,
    required DateTime firstDate,
    required DateTime lastDate,
  }) async {
    final seleccionado = await showDatePicker(
      context: context,
      initialDate: fechaActual,
      firstDate: firstDate,
      lastDate: lastDate,
    );

    if (seleccionado == null) {
      return;
    }

    onSelected(seleccionado);
  }

  void _aplicarPlantillaCharla(String? plantillaId) {
    setState(() {
      _plantillaCharlaId = plantillaId;
    });

    final plantilla = _plantillaCharlaSeleccionada;
    if (plantilla == null) {
      return;
    }

    _nombreActividadController.text = widget.esExtraordinaria
        ? 'Charla extraordinaria: ${plantilla.tema}'
        : 'Charla preventiva: ${plantilla.tema}';
    _descripcionActividadController.text = plantilla.objetivo;
  }

  void _toggleSupervisorAsignado(String supervisorId) {
    setState(() {
      if (_supervisoresAsignadosIds.contains(supervisorId)) {
        _supervisoresAsignadosIds.remove(supervisorId);
      } else {
        _supervisoresAsignadosIds.add(supervisorId);
      }
    });
  }

  ActividadPreventivaPlan? _construirPlanActual() {
    if (!_actividadFormKey.currentState!.validate()) {
      return null;
    }

    if (_tipoSeleccionado == TipoActividadPreventiva.charlaPlanificada) {
      if (_plantillaCharlaSeleccionada == null) {
        _mostrarMensaje('Selecciona una plantilla para la charla planificada.');
        return null;
      }
      if (_sectorCharlaController.text.trim().isEmpty) {
        _mostrarMensaje('Define el sector donde se ejecutará la charla.');
        return null;
      }
      if (_supervisoresAsignadosIds.isEmpty) {
        _mostrarMensaje('Selecciona al menos un supervisor para la charla.');
        return null;
      }
    }

    final supervisoresSeleccionados = _supervisoresDisponibles
        .where((usuario) => _supervisoresAsignadosIds.contains(usuario.id))
        .toList()
      ..sort((a, b) => a.nombre.compareTo(b.nombre));

    final frecuencia = widget.esExtraordinaria
        ? FrecuenciaActividadPreventiva.extraordinaria
        : _frecuenciaSeleccionada;
    final inicio = _fechaActividadInicio;
    final fin =
        widget.esExtraordinaria ? _fechaActividadInicio : _fechaActividadFin;

    if (fin.isBefore(inicio)) {
      _mostrarMensaje(
        'La fecha final de la actividad no puede ser menor que la inicial.',
      );
      return null;
    }

    return ActividadPreventivaPlan(
      nombreActividad: _nombreActividadController.text.trim(),
      descripcion: _descripcionActividadController.text.trim(),
      fechaInicio: inicio,
      fechaFin: fin,
      responsable: _responsableActividadController.text.trim(),
      estado: _estadoSeleccionado,
      frecuencia: frecuencia,
      tipo: _tipoSeleccionado,
      charlaPlantillaId: _plantillaCharlaId,
      charlaPlantillaTema: _plantillaCharlaSeleccionada?.tema,
      charlaSector: _sectorCharlaController.text.trim().isEmpty
          ? null
          : _sectorCharlaController.text.trim(),
      supervisorIds: supervisoresSeleccionados.map((item) => item.id).toList(),
      supervisorNombres:
          supervisoresSeleccionados.map((item) => item.nombre).toList(),
    );
  }

  void _agregarActividadAlPrograma() {
    final plan = _construirPlanActual();
    if (plan == null) {
      return;
    }

    setState(() {
      _actividadesPlanificadas.add(plan);
      _reiniciarFormularioActividad();
    });

    _mostrarMensaje(
      plan.tipo == TipoActividadPreventiva.charlaPlanificada
          ? 'Charla planificada agregada al programa.'
          : 'Actividad agregada al programa.',
    );
  }

  void _reiniciarFormularioActividad() {
    _nombreActividadController.clear();
    _descripcionActividadController.clear();
    _responsableActividadController.text =
        _responsableGeneralController.text.trim();
    _estadoSeleccionado = EstadoActividadPreventiva.pendiente;
    _frecuenciaSeleccionada = widget.esExtraordinaria
        ? FrecuenciaActividadPreventiva.extraordinaria
        : FrecuenciaActividadPreventiva.semanal;
    _tipoSeleccionado = TipoActividadPreventiva.actividad;
    _plantillaCharlaId = null;
    _sectorCharlaController.clear();
    _supervisoresAsignadosIds.clear();
    _fechaActividadInicio = _periodoInicio;
    _fechaActividadFin = widget.esExtraordinaria ? _periodoInicio : _periodoFin;
  }

  void _mostrarMensaje(String texto) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(texto)),
    );
  }

  Future<void> _guardar() async {
    final session = PrevencionSession.instance;
    final obra = session.obraActiva;
    final usuario = session.usuarioActivo;

    if (obra == null || usuario == null) {
      return;
    }

    if (widget.esExtraordinaria) {
      final plan = _construirPlanActual();
      if (plan == null) {
        return;
      }

      final actividad = _repository.crearActividadExtraordinaria(
        obraId: obra.id,
        obraNombre: obra.nombre,
        nombreActividad: plan.nombreActividad,
        descripcion: plan.descripcion,
        fecha: plan.fechaInicio,
        responsable: plan.responsable,
        estado: plan.estado,
        registradoPor: usuario.nombre,
        tipo: plan.tipo,
        charlaPlantillaId: plan.charlaPlantillaId,
        charlaPlantillaTema: plan.charlaPlantillaTema,
        charlaSector: plan.charlaSector,
        supervisorIds: plan.supervisorIds,
        supervisorNombres: plan.supervisorNombres,
      );
      final charlas = _generarCharlasDesdeActividades(
        actividades: [actividad],
        obraId: obra.id,
        obraNombre: obra.nombre,
        registradoPor: usuario.nombre,
      );

      _repository.agregarActividad(actividad);
      _charlasRepository.agregarCharlas(charlas);

      Navigator.pop(
        context,
        ResultadoProgramaMensual(
          actividadesGeneradas: 1,
          charlasGeneradas: charlas.length,
        ),
      );
      return;
    }

    if (!_programaFormKey.currentState!.validate()) {
      return;
    }

    if (_periodoFin.isBefore(_periodoInicio)) {
      _mostrarMensaje(
        'La fecha final del programa no puede ser menor que la fecha inicial.',
      );
      return;
    }

    if (_actividadesPlanificadas.isEmpty) {
      _mostrarMensaje('Agrega al menos una actividad antes de guardar.');
      return;
    }

    final actividades = _repository.generarProgramaPorPeriodo(
      obraId: obra.id,
      obraNombre: obra.nombre,
      periodoInicio: _periodoInicio,
      periodoFin: _periodoFin,
      programaNombre: _nombreProgramaController.text.trim(),
      registradoPor: usuario.nombre,
      actividadesPlanificadas: _actividadesPlanificadas,
    );
    final charlas = _generarCharlasDesdeActividades(
      actividades: actividades,
      obraId: obra.id,
      obraNombre: obra.nombre,
      registradoPor: usuario.nombre,
    );

    _repository.agregarActividades(actividades);
    _charlasRepository.agregarCharlas(charlas);

    Navigator.pop(
      context,
      ResultadoProgramaMensual(
        actividadesGeneradas: actividades.length,
        charlasGeneradas: charlas.length,
      ),
    );
  }

  List<CharlaSeguridad> _generarCharlasDesdeActividades({
    required List<ActividadPreventiva> actividades,
    required String obraId,
    required String obraNombre,
    required String registradoPor,
  }) {
    final charlas = <CharlaSeguridad>[];
    final totalCharlas = actividades.fold<int>(0, (total, actividad) {
      if (!actividad.esCharlaPlanificada) {
        return total;
      }
      return total + actividad.supervisorIds.length;
    });
    final idsDisponibles = _charlasRepository.generarNuevosIds(totalCharlas);
    var idIndex = 0;

    for (final actividad in actividades) {
      if (!actividad.esCharlaPlanificada || actividad.supervisorIds.isEmpty) {
        continue;
      }

      final plantilla = CharlasSeguridadCatalogoRepository.instance
          .obtenerPorId(actividad.charlaPlantillaId ?? '');
      if (plantilla == null) {
        continue;
      }

      for (var index = 0; index < actividad.supervisorIds.length; index++) {
        final supervisorId = actividad.supervisorIds[index];
        final supervisorNombre = index < actividad.supervisorNombres.length
            ? actividad.supervisorNombres[index]
            : PrevencionSession.instance
                    .obtenerUsuarioPorId(supervisorId)
                    ?.nombre ??
                'Supervisor asignado';

        charlas.add(
          CharlaSeguridad(
            id: idsDisponibles[idIndex++],
            obraId: obraId,
            obraNombre: obraNombre,
            registradoPor: registradoPor,
            supervisorId: supervisorId,
            plantillaId: plantilla.id,
            categoria: plantilla.categoria,
            supervisor: supervisorNombre,
            sector: actividad.charlaSector ?? 'Sector por definir',
            tema: plantilla.tema,
            objetivo: plantilla.objetivo,
            acuerdos: plantilla.acuerdos,
            asistentes: const [],
            riesgosClaves: List<String>.from(plantilla.riesgosClaves),
            referenciasNormativas: List<String>.from(
              plantilla.referenciasNormativas,
            ),
            fuentesApoyo: plantilla.fuentes
                .map((fuente) => '${fuente.entidad}: ${fuente.titulo}')
                .toList(),
            evidenciaPath: null,
            fecha: actividad.fechaProgramada,
            generadaDesdePrograma: !widget.esExtraordinaria,
            programaMensualId: actividad.programaMensualIdSeguro,
            programaMensualNombre: actividad.programaMensualNombreSeguro,
            estado: EstadoCharla.pendiente,
          ),
        );
      }
    }

    return charlas;
  }

  int _totalGeneraciones() {
    return _actividadesPlanificadas.fold<int>(
      0,
      (total, plan) =>
          total +
          _repository.estimarCantidadActividades(
            fechaInicio: plan.fechaInicio,
            fechaFin: plan.fechaFin,
            frecuencia: plan.frecuencia,
          ),
    );
  }

  int _totalCharlasPlanificadas() {
    return _actividadesPlanificadas.fold<int>(0, (total, plan) {
      if (plan.tipo != TipoActividadPreventiva.charlaPlanificada) {
        return total;
      }

      return total +
          (_repository.estimarCantidadActividades(
                fechaInicio: plan.fechaInicio,
                fechaFin: plan.fechaFin,
                frecuencia: plan.frecuencia,
              ) *
              plan.supervisorIds.length);
    });
  }

  String _nombreMes(int mes) {
    const meses = [
      'Enero',
      'Febrero',
      'Marzo',
      'Abril',
      'Mayo',
      'Junio',
      'Julio',
      'Agosto',
      'Septiembre',
      'Octubre',
      'Noviembre',
      'Diciembre',
    ];
    return meses[mes - 1];
  }

  String _nombreSugeridoPrograma({
    required DateTime inicio,
    required DateTime fin,
  }) {
    final obra = PrevencionSession.instance.obraActiva;
    final nombreObra = obra?.nombre ?? 'Obra activa';
    return inicio.month == fin.month && inicio.year == fin.year
        ? 'Programa preventivo ${_nombreMes(inicio.month).toLowerCase()} ${inicio.year} - $nombreObra'
        : 'Programa preventivo ${_fechaCorta(inicio)} al ${_fechaCorta(fin)} - $nombreObra';
  }

  String _fechaCorta(DateTime fecha) {
    return '${fecha.day.toString().padLeft(2, '0')}/'
        '${fecha.month.toString().padLeft(2, '0')}/'
        '${fecha.year}';
  }

  InputDecoration _inputDecoration({
    required String label,
    String? hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE1E1E1)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF0A6784), width: 1.4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final obra = PrevencionSession.instance.obraActiva;
    final totalGeneraciones = _totalGeneraciones();
    final totalCharlasPlanificadas = _totalCharlasPlanificadas();
    final supervisoresDisponibles = _supervisoresDisponibles;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F4F7),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        title: Text(
          widget.esExtraordinaria
              ? 'Nueva actividad extraordinaria'
              : 'Nuevo programa',
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          children: [
            Text(
              widget.esExtraordinaria
                  ? 'Registro extraordinario en terreno'
                  : 'Programación preventiva por periodo',
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1F1F1F),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.esExtraordinaria
                  ? 'Registra una actividad no contemplada originalmente para dejarla integrada al programa preventivo de la obra.'
                  : 'Define un rango de tiempo y agrega las actividades preventivas que se deben ejecutar durante ese periodo.',
              style: const TextStyle(
                fontSize: 15,
                color: Color(0xFF6B6B6B),
                height: 1.4,
              ),
            ),
            if (obra != null) ...[
              const SizedBox(height: 16),
              _InfoCard(texto: 'Obra activa: ${obra.nombre}'),
            ],
            if (!widget.esExtraordinaria) ...[
              const SizedBox(height: 20),
              Form(
                key: _programaFormKey,
                child: _BloqueCard(
                  titulo: 'Datos del programa',
                  subtitulo:
                      'Define el periodo general para que el sistema sepa qué corresponde ejecutar hoy, esta semana o dentro del rango planificado.',
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _nombreProgramaController,
                        decoration: _inputDecoration(
                          label: 'Nombre del programa',
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Ingresa el nombre del programa.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      InkWell(
                        onTap: () => _seleccionarFecha(
                          fechaActual: _periodoInicio,
                          firstDate: DateTime(2024),
                          lastDate: DateTime(2030),
                          onSelected: (fecha) {
                            setState(() {
                              _periodoInicio = fecha;
                              if (_periodoFin.isBefore(fecha)) {
                                _periodoFin = fecha;
                              }
                            });
                          },
                        ),
                        borderRadius: BorderRadius.circular(14),
                        child: InputDecorator(
                          decoration:
                              _inputDecoration(label: 'Inicio del programa'),
                          child: Text(_fechaCorta(_periodoInicio)),
                        ),
                      ),
                      const SizedBox(height: 14),
                      InkWell(
                        onTap: () => _seleccionarFecha(
                          fechaActual: _periodoFin,
                          firstDate: _periodoInicio,
                          lastDate: DateTime(2030),
                          onSelected: (fecha) {
                            setState(() {
                              _periodoFin = fecha;
                            });
                          },
                        ),
                        borderRadius: BorderRadius.circular(14),
                        child: InputDecorator(
                          decoration:
                              _inputDecoration(label: 'Fin del programa'),
                          child: Text(_fechaCorta(_periodoFin)),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _responsableGeneralController,
                        decoration: _inputDecoration(
                          label: 'Responsable general',
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Ingresa el responsable general.';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              _BloqueCard(
                titulo: 'Vista previa del periodo',
                subtitulo:
                    'Antes de guardar puedes revisar cuántas actividades y charlas se generarán dentro del rango planificado.',
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _ResumenPill(
                      icono: Icons.date_range_outlined,
                      texto:
                          '${_fechaCorta(_periodoInicio)} al ${_fechaCorta(_periodoFin)}',
                    ),
                    _ResumenPill(
                      icono: Icons.playlist_add_check_circle_outlined,
                      texto:
                          '${_actividadesPlanificadas.length} actividad(es) base',
                    ),
                    _ResumenPill(
                      icono: Icons.auto_awesome_motion_outlined,
                      texto: '$totalGeneraciones ejecución(es)',
                    ),
                    _ResumenPill(
                      icono: Icons.record_voice_over_outlined,
                      texto: '$totalCharlasPlanificadas charla(s)',
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            Form(
              key: _actividadFormKey,
              child: _BloqueCard(
                titulo: widget.esExtraordinaria
                    ? 'Actividad extraordinaria'
                    : 'Agregar actividad al programa',
                subtitulo: widget.esExtraordinaria
                    ? 'Registra una actividad o inspección no planificada originalmente.'
                    : 'Cada actividad puede ser diaria, semanal, mensual o una charla planificada para supervisores.',
                child: Column(
                  children: [
                    if (!widget.esExtraordinaria)
                      DropdownButtonFormField<TipoActividadPreventiva>(
                        initialValue: _tipoSeleccionado,
                        decoration:
                            _inputDecoration(label: 'Tipo de planificación'),
                        items: TipoActividadPreventiva.values
                            .map(
                              (tipo) => DropdownMenuItem(
                                value: tipo,
                                child: Text(tipo.etiqueta),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value == null) {
                            return;
                          }
                          setState(() {
                            _tipoSeleccionado = value;
                            if (value == TipoActividadPreventiva.actividad) {
                              _plantillaCharlaId = null;
                              _sectorCharlaController.clear();
                              _supervisoresAsignadosIds.clear();
                            }
                          });
                        },
                      ),
                    if (!widget.esExtraordinaria) const SizedBox(height: 14),
                    TextFormField(
                      controller: _nombreActividadController,
                      decoration: _inputDecoration(
                        label: 'Nombre de la actividad',
                        hint: 'Ej: Inspección de andamio en casa 12',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Ingresa el nombre de la actividad.';
                        }
                        return null;
                      },
                    ),
                    if (_tipoSeleccionado ==
                        TipoActividadPreventiva.charlaPlanificada) ...[
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        initialValue: _plantillaCharlaId,
                        decoration:
                            _inputDecoration(label: 'Plantilla de charla'),
                        items: _plantillasCharlas
                            .map(
                              (plantilla) => DropdownMenuItem(
                                value: plantilla.id,
                                child: Text(plantilla.tema),
                              ),
                            )
                            .toList(),
                        onChanged: _aplicarPlantillaCharla,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _sectorCharlaController,
                        decoration: _inputDecoration(
                          label: 'Sector o frente de trabajo',
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _descripcionActividadController,
                      minLines: 3,
                      maxLines: 5,
                      decoration: _inputDecoration(
                        label: 'Descripción',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Ingresa la descripción.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    if (!widget.esExtraordinaria)
                      DropdownButtonFormField<FrecuenciaActividadPreventiva>(
                        initialValue: _frecuenciaSeleccionada,
                        decoration:
                            _inputDecoration(label: 'Frecuencia de ejecución'),
                        items: FrecuenciaActividadPreventiva.values
                            .where(
                              (frecuencia) =>
                                  frecuencia !=
                                  FrecuenciaActividadPreventiva.extraordinaria,
                            )
                            .map(
                              (frecuencia) => DropdownMenuItem(
                                value: frecuencia,
                                child: Text(frecuencia.etiqueta),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value == null) {
                            return;
                          }
                          setState(() {
                            _frecuenciaSeleccionada = value;
                          });
                        },
                      )
                    else
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: _ResumenPill(
                          icono: Icons.flash_on_outlined,
                          texto: 'Actividad extraordinaria',
                        ),
                      ),
                    const SizedBox(height: 14),
                    InkWell(
                      onTap: () => _seleccionarFecha(
                        fechaActual: _fechaActividadInicio,
                        firstDate: widget.esExtraordinaria
                            ? DateTime(2024)
                            : _periodoInicio,
                        lastDate: widget.esExtraordinaria
                            ? DateTime(2030)
                            : _periodoFin,
                        onSelected: (fecha) {
                          setState(() {
                            _fechaActividadInicio = fecha;
                            if (_fechaActividadFin.isBefore(fecha) ||
                                widget.esExtraordinaria) {
                              _fechaActividadFin = fecha;
                            }
                          });
                        },
                      ),
                      borderRadius: BorderRadius.circular(14),
                      child: InputDecorator(
                        decoration: _inputDecoration(
                          label: widget.esExtraordinaria
                              ? 'Fecha de ejecución'
                              : 'Inicio de la actividad',
                        ),
                        child: Text(_fechaCorta(_fechaActividadInicio)),
                      ),
                    ),
                    if (!widget.esExtraordinaria) ...[
                      const SizedBox(height: 14),
                      InkWell(
                        onTap: () => _seleccionarFecha(
                          fechaActual: _fechaActividadFin,
                          firstDate: _fechaActividadInicio,
                          lastDate: _periodoFin,
                          onSelected: (fecha) {
                            setState(() {
                              _fechaActividadFin = fecha;
                            });
                          },
                        ),
                        borderRadius: BorderRadius.circular(14),
                        child: InputDecorator(
                          decoration:
                              _inputDecoration(label: 'Fin de la actividad'),
                          child: Text(_fechaCorta(_fechaActividadFin)),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _responsableActividadController,
                      decoration: _inputDecoration(
                        label: 'Responsable',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Ingresa el responsable.';
                        }
                        return null;
                      },
                    ),
                    if (_tipoSeleccionado ==
                        TipoActividadPreventiva.charlaPlanificada) ...[
                      const SizedBox(height: 14),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Supervisores asignados',
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (supervisoresDisponibles.isEmpty)
                        const _EstadoVacioCard(
                          texto:
                              'Esta obra todavía no tiene supervisores asociados.',
                        )
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: supervisoresDisponibles.map((supervisor) {
                            final seleccionado = _supervisoresAsignadosIds
                                .contains(supervisor.id);
                            return FilterChip(
                              label: Text(supervisor.nombre),
                              selected: seleccionado,
                              onSelected: (_) =>
                                  _toggleSupervisorAsignado(supervisor.id),
                            );
                          }).toList(),
                        ),
                    ],
                    const SizedBox(height: 14),
                    DropdownButtonFormField<EstadoActividadPreventiva>(
                      initialValue: _estadoSeleccionado,
                      decoration: _inputDecoration(label: 'Estado inicial'),
                      items: EstadoActividadPreventiva.values
                          .map(
                            (estado) => DropdownMenuItem(
                              value: estado,
                              child: Text(estado.etiqueta),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value == null) {
                          return;
                        }
                        setState(() {
                          _estadoSeleccionado = value;
                        });
                      },
                    ),
                    const SizedBox(height: 18),
                    widget.esExtraordinaria
                        ? ElevatedButton.icon(
                            onPressed: _guardar,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0A6784),
                              foregroundColor: Colors.white,
                              minimumSize: const Size(double.infinity, 52),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            icon: const Icon(Icons.add_task_outlined),
                            label:
                                const Text('Guardar actividad extraordinaria'),
                          )
                        : OutlinedButton.icon(
                            onPressed: _agregarActividadAlPrograma,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF0A6784),
                              side: const BorderSide(color: Color(0xFF0A6784)),
                              minimumSize: const Size(double.infinity, 50),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            icon: const Icon(Icons.playlist_add_outlined),
                            label: Text(
                              _tipoSeleccionado ==
                                      TipoActividadPreventiva.charlaPlanificada
                                  ? 'Agregar charla planificada'
                                  : 'Agregar actividad al programa',
                            ),
                          ),
                  ],
                ),
              ),
            ),
            if (!widget.esExtraordinaria) ...[
              const SizedBox(height: 18),
              _BloqueCard(
                titulo: 'Actividades cargadas',
                subtitulo:
                    'Revisa el programa antes de guardarlo. Desde aquí ya puedes validar si el periodo quedó bien distribuido.',
                child: Column(
                  children: [
                    if (_actividadesPlanificadas.isEmpty)
                      const _EstadoVacioCard(
                        texto:
                            'Todavía no agregas actividades al programa preventivo.',
                      ),
                    ..._actividadesPlanificadas.asMap().entries.map((entry) {
                      final index = entry.key;
                      final plan = entry.value;
                      final generadas = _repository.estimarCantidadActividades(
                        fechaInicio: plan.fechaInicio,
                        fechaFin: plan.fechaFin,
                        frecuencia: plan.frecuencia,
                      );

                      return _ActividadProgramadaCard(
                        plan: plan,
                        rangoTexto:
                            '${_fechaCorta(plan.fechaInicio)} al ${_fechaCorta(plan.fechaFin)}',
                        registrosGenerados: generadas,
                        onEliminar: () {
                          setState(() {
                            _actividadesPlanificadas.removeAt(index);
                          });
                        },
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              ElevatedButton.icon(
                onPressed: _guardar,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0A6784),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 54),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.save_outlined),
                label: const Text('Guardar programa'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BloqueCard extends StatelessWidget {
  const _BloqueCard({
    required this.titulo,
    required this.subtitulo,
    required this.child,
  });

  final String titulo;
  final String subtitulo;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1F1F1F),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitulo,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF6B6B6B),
              height: 1.35,
            ),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.texto,
  });

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE4E4E4)),
      ),
      child: Text(
        texto,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: Color(0xFF1F1F1F),
        ),
      ),
    );
  }
}

class _ResumenPill extends StatelessWidget {
  const _ResumenPill({
    required this.icono,
    required this.texto,
  });

  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F7F9),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 16, color: const Color(0xFF0A6784)),
          const SizedBox(width: 6),
          Text(
            texto,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF36454F),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActividadProgramadaCard extends StatelessWidget {
  const _ActividadProgramadaCard({
    required this.plan,
    required this.rangoTexto,
    required this.registrosGenerados,
    required this.onEliminar,
  });

  final ActividadPreventivaPlan plan;
  final String rangoTexto;
  final int registrosGenerados;
  final VoidCallback onEliminar;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F8F8),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE8E8E8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      plan.nombreActividad,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1F1F1F),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      plan.descripcion,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF555555),
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onEliminar,
                tooltip: 'Eliminar actividad',
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _ResumenPill(
                icono: plan.tipo == TipoActividadPreventiva.charlaPlanificada
                    ? Icons.record_voice_over_outlined
                    : Icons.task_alt_outlined,
                texto: plan.tipo.etiqueta,
              ),
              _ResumenPill(
                icono: Icons.repeat_outlined,
                texto: plan.frecuencia.etiqueta,
              ),
              _ResumenPill(
                icono: Icons.event_outlined,
                texto: rangoTexto,
              ),
              _ResumenPill(
                icono: Icons.person_outline,
                texto: plan.responsable,
              ),
              _ResumenPill(
                icono: Icons.format_list_numbered_outlined,
                texto: '$registrosGenerados ejecución(es)',
              ),
              if (plan.tipo == TipoActividadPreventiva.charlaPlanificada &&
                  plan.supervisorNombres.isNotEmpty)
                _ResumenPill(
                  icono: Icons.groups_outlined,
                  texto: plan.supervisorNombres.join(', '),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EstadoVacioCard extends StatelessWidget {
  const _EstadoVacioCard({
    required this.texto,
  });

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F7F9),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        texto,
        style: const TextStyle(
          fontSize: 14,
          color: Color(0xFF59666E),
          height: 1.35,
        ),
      ),
    );
  }
}
