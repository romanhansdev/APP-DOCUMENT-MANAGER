import 'package:flutter/material.dart';

import '../../data/trabajadores_data.dart';
import '../models/calidad_usuario_model.dart';
import '../models/casa_model.dart';
import '../models/plan_partida_casa_model.dart';
import '../models/partida_model.dart';
import '../repositories/casas_repository.dart';
import '../repositories/espacios_calidad_repository.dart';
import '../repositories/observaciones_repository.dart';
import '../repositories/plan_partidas_casa_repository.dart';
import '../repositories/partidas_repository.dart';
import '../repositories/usuarios_calidad_repository.dart';
import 'calidad_espacios_page.dart';
import 'partida_plan_detalle_page.dart';

/// =======================================
/// PANTALLA: DETALLE DE CASA
/// =======================================
///
/// Esta pantalla recibe una vivienda seleccionada
/// y muestra las opciones disponibles dentro de esa casa.
///
/// Flujo:
/// Calidad -> Casas -> Casa especifica -> Plano / Observaciones
///
class CasaDetallePage extends StatefulWidget {
  const CasaDetallePage({super.key});

  @override
  State<CasaDetallePage> createState() => _CasaDetallePageState();
}

class _CasaDetallePageState extends State<CasaDetallePage> {
  final CasasRepository _casasRepository = CasasRepository.instance;
  final EspaciosCalidadRepository _espaciosRepository =
      EspaciosCalidadRepository.instance;
  final ObservacionesRepository _observacionesRepository =
      ObservacionesRepository.instance;
  final PartidasRepository _partidasRepository = PartidasRepository.instance;
  final PlanPartidasCasaRepository _planRepository =
      PlanPartidasCasaRepository.instance;
  final UsuariosCalidadRepository _usuariosCalidadRepository =
      UsuariosCalidadRepository.instance;

  @override
  void initState() {
    super.initState();
    _casasRepository.addListener(_refrescar);
    _espaciosRepository.addListener(_refrescar);
    _observacionesRepository.addListener(_refrescar);
    _planRepository.addListener(_refrescar);
  }

  @override
  void dispose() {
    _casasRepository.removeListener(_refrescar);
    _espaciosRepository.removeListener(_refrescar);
    _observacionesRepository.removeListener(_refrescar);
    _planRepository.removeListener(_refrescar);
    super.dispose();
  }

  void _refrescar() {
    if (mounted) {
      setState(() {});
    }
  }

  String _formatearFecha(DateTime? fecha) {
    if (fecha == null) return 'Sin fecha';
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

  Future<void> _editarNombreUnidad(CasaModel casa) async {
    final controller = TextEditingController(text: casa.nombre);
    final formKey = GlobalKey<FormState>();

    final guardado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Editar nombre'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Nombre visible',
              hintText: 'Ej: Piso Depto 101',
              border: OutlineInputBorder(),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Ingresa un nombre para la unidad.';
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState?.validate() != true) {
                return;
              }
              final actualizado = _casasRepository.renombrarUnidad(
                casaId: casa.id,
                nombre: controller.text,
              );
              Navigator.pop(context, actualizado);
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );

    if (!mounted || guardado != true) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Nombre actualizado correctamente.')),
    );
  }

  String _nombreCompletoTrabajador(Map<String, dynamic> trabajador) {
    final nombres = (trabajador['nombres'] ?? '').toString().trim();
    final apellidos = (trabajador['apellidos'] ?? '').toString().trim();
    return '$nombres $apellidos'.trim();
  }

  List<UsuarioCalidad> _supervisoresPlataforma() {
    return _usuariosCalidadRepository.todos
        .where(
          (usuario) => usuario.activo && usuario.rol == RolCalidad.supervisor,
        )
        .toList(growable: false);
  }

  List<String> _maestrosSugeridos() {
    final nombres = TrabajadoresData.obtenerTrabajadores()
        .where((trabajador) {
          final estado = (trabajador['estado'] ?? '').toString().trim();
          final cargo = (trabajador['cargo'] ?? '').toString().toLowerCase();
          return estado != 'Finiquitado' && cargo.contains('maestro');
        })
        .map(_nombreCompletoTrabajador)
        .where((nombre) => nombre.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    return nombres;
  }

  String _etiquetaResponsable(PlanPartidaCasaModel plan) {
    final nombre = (plan.responsable ?? '').trim();
    if (nombre.isEmpty) {
      return '';
    }
    return (plan.responsableUsuarioId ?? '').trim().isNotEmpty
        ? '@$nombre'
        : nombre;
  }

  Widget _buildPartidaAcciones({
    required CasaModel casa,
    required PartidaCalidadModel partida,
    required PlanPartidaCasaModel plan,
    required bool compacta,
  }) {
    final acciones = [
      if (plan.estado != EstadoPlanPartidaCasa.terminada)
        IconButton(
          tooltip: 'Dar termino',
          onPressed: () => _darTerminoPartida(
            casa: casa,
            partida: partida,
          ),
          icon: const Icon(
            Icons.check_circle_outline,
            color: Color(0xFF2B7A4B),
          ),
        ),
      Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: _colorEstadoPlan(plan.estado),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          plan.estado.etiqueta,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: _textoEstadoPlan(plan.estado),
          ),
        ),
      ),
      IconButton(
        tooltip: 'Abrir plan',
        onPressed: () => _abrirPlanPartida(
          casa: casa,
          partida: partida,
        ),
        icon: const Icon(
          Icons.timeline_outlined,
          color: Color(0xFF1F2E4D),
        ),
      ),
      IconButton(
        tooltip: 'Editar partida',
        onPressed: () => _editarPartida(
          casa: casa,
          partida: partida,
        ),
        icon: const Icon(
          Icons.edit_outlined,
          color: Color(0xFF1F2E4D),
        ),
      ),
      IconButton(
        tooltip: 'Eliminar partida',
        onPressed: () => _eliminarPartida(
          casa: casa,
          partida: partida,
        ),
        icon: const Icon(
          Icons.delete_outline,
          color: Color(0xFFAE3E44),
        ),
      ),
    ];

    if (!compacta) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: acciones,
      );
    }

    return Wrap(
      spacing: 4,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: acciones,
    );
  }

  Color _colorEstadoPlan(EstadoPlanPartidaCasa estado) {
    switch (estado) {
      case EstadoPlanPartidaCasa.pendiente:
        return const Color(0xFFE8EEF5);
      case EstadoPlanPartidaCasa.enProceso:
        return const Color(0xFFFCE7C9);
      case EstadoPlanPartidaCasa.observada:
        return const Color(0xFFF7D7D8);
      case EstadoPlanPartidaCasa.terminada:
        return const Color(0xFFDCEEDC);
    }
  }

  Color _textoEstadoPlan(EstadoPlanPartidaCasa estado) {
    switch (estado) {
      case EstadoPlanPartidaCasa.pendiente:
        return const Color(0xFF617487);
      case EstadoPlanPartidaCasa.enProceso:
        return const Color(0xFFA96A12);
      case EstadoPlanPartidaCasa.observada:
        return const Color(0xFFAE3E44);
      case EstadoPlanPartidaCasa.terminada:
        return const Color(0xFF2B7A4B);
    }
  }

  void _abrirPlanPartida({
    required CasaModel casa,
    required PartidaCalidadModel partida,
  }) {
    Navigator.pushNamed(
      context,
      '/calidad_partida_plan',
      arguments: PartidaPlanDetalleArgs(
        casaId: casa.id,
        partidaId: partida.id,
      ),
    );
  }

  void _abrirEspacios({
    required CasaModel casa,
    PartidaCalidadModel? partida,
  }) {
    Navigator.pushNamed(
      context,
      '/calidad_espacios',
      arguments: CalidadEspaciosArgs(
        casa: casa,
        partidaIdPreferida: partida?.id,
      ),
    );
  }

  Future<void> _darTerminoPartida({
    required CasaModel casa,
    required PartidaCalidadModel partida,
  }) async {
    final plan = _planRepository.obtenerOcrearPlan(
      casaId: casa.id,
      partidaId: partida.id,
      ordenPorDefecto: casa.partidaIds.indexOf(partida.id) + 1,
    );

    if (plan.estado == EstadoPlanPartidaCasa.terminada) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${partida.nombre} ya estaba terminada.'),
        ),
      );
      return;
    }

    final ahora = DateTime.now();
    _planRepository.guardarPlan(
      casaId: casa.id,
      partidaId: partida.id,
      orden: plan.orden,
      estado: EstadoPlanPartidaCasa.terminada,
      fechaInicio: plan.fechaInicio ?? ahora,
      fechaTermino: ahora,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${partida.nombre} marcada como terminada.'),
      ),
    );
  }

  Future<void> _crearPartida(CasaModel casa) async {
    final formKey = GlobalKey<FormState>();
    final nombreController = TextEditingController();
    final descripcionController = TextEditingController();
    final supervisores = _supervisoresPlataforma();
    final maestrosSugeridos = _maestrosSugeridos();
    final maestroController = TextEditingController();
    var fechaInicio = DateTime.now();
    var fechaTermino = DateTime.now();
    var responsableEsSupervisor = supervisores.isNotEmpty;
    UsuarioCalidad? supervisorSeleccionado =
        supervisores.isNotEmpty ? supervisores.first : null;

    final creada = await showDialog<PartidaCalidadModel>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Crear partida para ${casa.nombre}'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nombreController,
                    decoration: const InputDecoration(
                      labelText: 'Nombre de la partida',
                      hintText: 'Ej: Ceramica muro bano',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      final nombre = value?.trim() ?? '';
                      if (nombre.isEmpty) {
                        return 'Ingresa un nombre para la partida.';
                      }
                      final repetida = casa.partidaIds
                          .map(_partidasRepository.obtenerPorId)
                          .whereType<PartidaCalidadModel>()
                          .any(
                            (partida) =>
                                partida.nombre.trim().toLowerCase() ==
                                nombre.toLowerCase(),
                          );
                      if (repetida) {
                        return 'Esa partida ya existe en esta unidad.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: descripcionController,
                    decoration: const InputDecoration(
                      labelText: 'Descripcion',
                      hintText: 'Que se revisa en esta partida',
                      border: OutlineInputBorder(),
                    ),
                    minLines: 2,
                    maxLines: 3,
                  ),
                  const SizedBox(height: 14),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.event_available_outlined),
                    title: const Text('Fecha de inicio'),
                    subtitle: Text(_formatearFecha(fechaInicio)),
                    onTap: () async {
                      final fecha = await _seleccionarFecha(fechaInicio);
                      if (fecha == null) return;
                      setDialogState(() {
                        fechaInicio = fecha;
                        if (fechaTermino.isBefore(fechaInicio)) {
                          fechaTermino = fechaInicio;
                        }
                      });
                    },
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.event_outlined),
                    title: const Text('Fecha de término'),
                    subtitle: Text(_formatearFecha(fechaTermino)),
                    onTap: () async {
                      final fecha = await _seleccionarFecha(fechaTermino);
                      if (fecha == null) return;
                      setDialogState(() {
                        fechaTermino =
                            fecha.isBefore(fechaInicio) ? fechaInicio : fecha;
                      });
                    },
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<bool>(
                    initialValue: responsableEsSupervisor,
                    decoration: const InputDecoration(
                      labelText: 'Tipo de responsable',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: true,
                        child: Text('Supervisor de plataforma'),
                      ),
                      DropdownMenuItem(
                        value: false,
                        child: Text('Maestro / otro nombre'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      setDialogState(() {
                        responsableEsSupervisor = value;
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  if (responsableEsSupervisor)
                    DropdownButtonFormField<UsuarioCalidad>(
                      initialValue: supervisorSeleccionado,
                      decoration: const InputDecoration(
                        labelText: 'Supervisor etiquetado',
                        border: OutlineInputBorder(),
                      ),
                      items: supervisores
                          .map(
                            (usuario) => DropdownMenuItem(
                              value: usuario,
                              child: Text('@${usuario.nombre}'),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value == null) return;
                        setDialogState(() {
                          supervisorSeleccionado = value;
                        });
                      },
                    )
                  else
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextFormField(
                          controller: maestroController,
                          decoration: const InputDecoration(
                            labelText: 'Nombre del maestro',
                            hintText: 'Ej: Juan Soto',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        if (maestrosSugeridos.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: maestrosSugeridos
                                .take(8)
                                .map(
                                  (nombre) => ActionChip(
                                    label: Text(nombre),
                                    onPressed: () {
                                      setDialogState(() {
                                        maestroController.text = nombre;
                                      });
                                    },
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                      ],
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
                if (responsableEsSupervisor && supervisorSeleccionado == null) {
                  return;
                }
                if (!responsableEsSupervisor &&
                    maestroController.text.trim().isEmpty) {
                  return;
                }
                final partida = _partidasRepository.crearPartida(
                  nombre: nombreController.text,
                  descripcion: descripcionController.text,
                );
                _casasRepository.agregarPartidaACasa(
                  casaId: casa.id,
                  partidaId: partida.id,
                );
                final partidaIdsActualizados = [
                  ...casa.partidaIds,
                  partida.id,
                ];
                _planRepository.sincronizarPartidasCasa(
                  casaId: casa.id,
                  partidaIds: partidaIdsActualizados,
                );
                _planRepository.guardarPlan(
                  casaId: casa.id,
                  partidaId: partida.id,
                  orden: partidaIdsActualizados.length,
                  estado: EstadoPlanPartidaCasa.pendiente,
                  fechaInicio: fechaInicio,
                  fechaTermino: fechaTermino,
                  responsable: responsableEsSupervisor
                      ? supervisorSeleccionado?.nombre
                      : maestroController.text.trim(),
                  responsableUsuarioId: responsableEsSupervisor
                      ? supervisorSeleccionado?.id
                      : null,
                );
                Navigator.pop(context, partida);
              },
              child: const Text('Crear partida'),
            ),
          ],
        ),
      ),
    );

    if (!mounted || creada == null) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${creada.nombre} agregada a ${casa.nombre}.'),
      ),
    );
  }

  Future<void> _editarPartida({
    required CasaModel casa,
    required PartidaCalidadModel partida,
  }) async {
    final formKey = GlobalKey<FormState>();
    final nombreController = TextEditingController(text: partida.nombre);
    final descripcionController =
        TextEditingController(text: partida.descripcion);
    final asignacionesOriginales =
        _casasRepository.totalAsignacionesPartida(partida.id);

    final guardada = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Editar partida ${partida.nombre}'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nombreController,
                  decoration: const InputDecoration(
                    labelText: 'Nombre de la partida',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    final nombre = value?.trim() ?? '';
                    if (nombre.isEmpty) {
                      return 'Ingresa un nombre para la partida.';
                    }
                    final repetida = casa.partidaIds
                        .where((partidaId) => partidaId != partida.id)
                        .map(_partidasRepository.obtenerPorId)
                        .whereType<PartidaCalidadModel>()
                        .any(
                          (existente) =>
                              existente.nombre.trim().toLowerCase() ==
                              nombre.toLowerCase(),
                        );
                    if (repetida) {
                      return 'Ya existe otra partida con ese nombre.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: descripcionController,
                  decoration: const InputDecoration(
                    labelText: 'Descripcion',
                    border: OutlineInputBorder(),
                  ),
                  minLines: 2,
                  maxLines: 3,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState?.validate() != true) {
                return;
              }

              final nombre = nombreController.text.trim();
              final descripcion = descripcionController.text.trim();

              if (asignacionesOriginales > 1) {
                final nuevaPartida = _partidasRepository.crearPartida(
                  nombre: nombre,
                  descripcion: descripcion,
                );
                _casasRepository.reemplazarPartidaEnCasa(
                  casaId: casa.id,
                  partidaIdAnterior: partida.id,
                  partidaIdNueva: nuevaPartida.id,
                );
                _planRepository.duplicarPlanParaPartida(
                  casaId: casa.id,
                  partidaIdOrigen: partida.id,
                  partidaIdNuevo: nuevaPartida.id,
                );
                final casaActualizada = _casasRepository.obtenerPorId(casa.id);
                if (casaActualizada != null) {
                  _planRepository.sincronizarPartidasCasa(
                    casaId: casa.id,
                    partidaIds: casaActualizada.partidaIds,
                  );
                }
              } else {
                _partidasRepository.actualizarPartida(
                  partidaId: partida.id,
                  nombre: nombre,
                  descripcion: descripcion,
                );
              }

              Navigator.pop(context, true);
            },
            child: const Text('Guardar cambios'),
          ),
        ],
      ),
    );

    if (!mounted || guardada != true) return;

    setState(() {});
    final mensaje = asignacionesOriginales > 1
        ? 'Se creo una version editable de la partida solo para ${casa.nombre}.'
        : 'Partida actualizada correctamente.';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje)),
    );
  }

  Future<void> _eliminarPartida({
    required CasaModel casa,
    required PartidaCalidadModel partida,
  }) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar partida'),
        content: Text('Se quitara ${partida.nombre} de ${casa.nombre}.'),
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

    final eliminada = _casasRepository.quitarPartidaDeCasa(
      casaId: casa.id,
      partidaId: partida.id,
    );
    if (!eliminada || !mounted) return;

    final casaActualizada = _casasRepository.obtenerPorId(casa.id);
    if (casaActualizada != null) {
      _planRepository.sincronizarPartidasCasa(
        casaId: casa.id,
        partidaIds: casaActualizada.partidaIds,
      );
    }

    if (!_casasRepository.partidaEstaAsignada(partida.id)) {
      _partidasRepository.eliminarPorId(partida.id);
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${partida.nombre} eliminada de ${casa.nombre}.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final casaArgumento =
        ModalRoute.of(context)!.settings.arguments as CasaModel;
    final casa =
        _casasRepository.obtenerPorId(casaArgumento.id) ?? casaArgumento;
    final partidas = casa.partidaIds
        .map(_partidasRepository.obtenerPorId)
        .whereType<PartidaCalidadModel>()
        .toList();
    final totalEspacios = _espaciosRepository.totalEspaciosPorCasa(casa.id);
    final totalObservaciones =
        _observacionesRepository.obtenerPorCasa(casa.id).length;

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F9),
      appBar: AppBar(
        title: Text(casa.nombre),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1F2E4D),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: const LinearGradient(
                colors: [
                  Color(0xFFEEF0F7),
                  Color(0xFFDDE2EF),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF1F2E4D).withValues(alpha: 0.08),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        casa.nombre,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1B1D2E),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: () => _editarNombreUnidad(casa),
                      icon: const Icon(Icons.edit_outlined),
                      tooltip: 'Editar nombre',
                      color: const Color(0xFF1F2E4D),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.74),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${casa.tipo} · ${casa.estadoGeneral.etiqueta}',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF6B7084),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'La unidad puede revisarse por nivel, espacio y partida, con observaciones fotograficas y cierre documental.',
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.45,
                    color: Color(0xFF1B1D2E),
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _buildMetricPill('${partidas.length} partidas'),
                    _buildMetricPill('$totalEspacios espacios'),
                    _buildMetricPill('$totalObservaciones observaciones'),
                    _buildMetricPill(
                      'Inicio ${_formatearFecha(casa.fechaInicio)}',
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 15),
          _buildOptionCard(
            context: context,
            titulo: 'Observaciones',
            subtitulo:
                'Registra, revisa, levanta e imprime observaciones de esta vivienda.',
            icono: Icons.camera_alt_outlined,
            ruta: '/calidad_observaciones',
            casa: casa,
          ),
          const SizedBox(height: 15),
          _buildOptionCard(
            context: context,
            titulo: 'Niveles y espacios',
            subtitulo:
                'Primero elige el nivel y recinto de la casa, luego evalua la partida dentro de ese espacio.',
            icono: Icons.layers_outlined,
            ruta: '/calidad_espacios',
            casa: casa,
          ),
          const SizedBox(height: 15),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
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
                LayoutBuilder(
                  builder: (context, constraints) {
                    final compacta = constraints.maxWidth < 520;
                    if (!compacta) {
                      return Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Partidas de calidad',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1B1D2E),
                              ),
                            ),
                          ),
                          ElevatedButton.icon(
                            onPressed: () => _crearPartida(casa),
                            icon: const Icon(Icons.add_task_outlined),
                            label: const Text('Crear partida'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF1F2E4D),
                              foregroundColor: Colors.white,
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
                      );
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Partidas de calidad',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1B1D2E),
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () => _crearPartida(casa),
                            icon: const Icon(Icons.add_task_outlined),
                            label: const Text('Crear partida'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF1F2E4D),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 8),
                const Text(
                  'Agrega nuevas partidas para esta unidad y elimina las que ya no correspondan.',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: Color(0xFF6B7084),
                  ),
                ),
                const SizedBox(height: 16),
                if (partidas.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF6F9FC),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Text(
                      'Todavia no hay partidas creadas para esta unidad.',
                      style: TextStyle(
                        fontSize: 13,
                        color: Color(0xFF6B7084),
                      ),
                    ),
                  )
                else
                  ...partidas.map(
                    (partida) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Builder(
                        builder: (context) {
                          final plan = _planRepository.obtenerOcrearPlan(
                            casaId: casa.id,
                            partidaId: partida.id,
                            ordenPorDefecto:
                                casa.partidaIds.indexOf(partida.id) + 1,
                          );
                          return LayoutBuilder(
                            builder: (context, constraints) {
                              final compacta = constraints.maxWidth < 640;
                              return InkWell(
                                borderRadius: BorderRadius.circular(18),
                                onTap: () => _abrirEspacios(
                                  casa: casa,
                                  partida: partida,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF9FBFD),
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color: const Color(0xFFE1E4EE),
                                    ),
                                  ),
                                  child: compacta
                                      ? Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Container(
                                                  padding:
                                                      const EdgeInsets.all(10),
                                                  decoration: BoxDecoration(
                                                    color:
                                                        const Color(0xFFEEF0F7),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            14),
                                                  ),
                                                  child: Text(
                                                    partida.codigo,
                                                    style: const TextStyle(
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: Color(0xFF1F2E4D),
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 14),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        partida.nombre,
                                                        style: const TextStyle(
                                                          fontSize: 15,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          color:
                                                              Color(0xFF1B1D2E),
                                                        ),
                                                      ),
                                                      const SizedBox(height: 4),
                                                      Text(
                                                        partida.descripcion
                                                                .isEmpty
                                                            ? 'Sin descripcion adicional.'
                                                            : partida
                                                                .descripcion,
                                                        style: const TextStyle(
                                                          fontSize: 13,
                                                          color:
                                                              Color(0xFF6B7084),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 10),
                                            Wrap(
                                              spacing: 8,
                                              runSpacing: 8,
                                              children: [
                                                _buildInlinePill(
                                                  'Orden ${plan.orden}',
                                                ),
                                                _buildInlinePill(
                                                  'Inicio ${_formatearFecha(plan.fechaInicio)}',
                                                ),
                                                _buildInlinePill(
                                                  'Fin ${_formatearFecha(plan.fechaTermino)}',
                                                ),
                                                if ((plan.responsable ?? '')
                                                    .trim()
                                                    .isNotEmpty)
                                                  _buildInlinePill(
                                                    'Resp. ${_etiquetaResponsable(plan)}',
                                                  ),
                                              ],
                                            ),
                                            const SizedBox(height: 12),
                                            _buildPartidaAcciones(
                                              casa: casa,
                                              partida: partida,
                                              plan: plan,
                                              compacta: true,
                                            ),
                                          ],
                                        )
                                      : Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.all(10),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFEEF0F7),
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                              ),
                                              child: Text(
                                                partida.codigo,
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: Color(0xFF1F2E4D),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 14),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    partida.nombre,
                                                    style: const TextStyle(
                                                      fontSize: 15,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: Color(0xFF1B1D2E),
                                                    ),
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    partida.descripcion.isEmpty
                                                        ? 'Sin descripcion adicional.'
                                                        : partida.descripcion,
                                                    style: const TextStyle(
                                                      fontSize: 13,
                                                      color: Color(0xFF6B7084),
                                                    ),
                                                  ),
                                                  const SizedBox(height: 8),
                                                  Wrap(
                                                    spacing: 8,
                                                    runSpacing: 8,
                                                    children: [
                                                      _buildInlinePill(
                                                        'Orden ${plan.orden}',
                                                      ),
                                                      _buildInlinePill(
                                                        'Inicio ${_formatearFecha(plan.fechaInicio)}',
                                                      ),
                                                      _buildInlinePill(
                                                        'Fin ${_formatearFecha(plan.fechaTermino)}',
                                                      ),
                                                      if ((plan.responsable ??
                                                              '')
                                                          .trim()
                                                          .isNotEmpty)
                                                        _buildInlinePill(
                                                          'Resp. ${_etiquetaResponsable(plan)}',
                                                        ),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            _buildPartidaAcciones(
                                              casa: casa,
                                              partida: partida,
                                              plan: plan,
                                              compacta: false,
                                            ),
                                          ],
                                        ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 15),
        ],
      ),
    );
  }

  Widget _buildOptionCard({
    required BuildContext context,
    required String titulo,
    required String subtitulo,
    required IconData icono,
    required String ruta,
    required CasaModel casa,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: () {
        Navigator.pushNamed(
          context,
          ruta,
          arguments: casa,
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFE1E4EE)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1F2E4D).withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFEEF0F7),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                icono,
                color: const Color(0xFF1F2E4D),
                size: 24,
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1B1D2E),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitulo,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.35,
                      color: Color(0xFF6B7084),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            const Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: Color(0xFF8A8FA3),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _buildMetricPill(String texto) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.64),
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

  static Widget _buildInlinePill(String texto) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF0F7),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        texto,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: Color(0xFF1F2E4D),
        ),
      ),
    );
  }
}
