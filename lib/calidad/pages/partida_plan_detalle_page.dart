import 'package:flutter/material.dart';

import '../models/calidad_usuario_model.dart';
import '../models/casa_model.dart';
import '../models/plan_partida_casa_model.dart';
import '../models/partida_model.dart';
import '../repositories/casas_repository.dart';
import '../repositories/partidas_repository.dart';
import '../repositories/plan_partidas_casa_repository.dart';
import '../repositories/usuarios_calidad_repository.dart';

class PartidaPlanDetalleArgs {
  const PartidaPlanDetalleArgs({
    required this.casaId,
    required this.partidaId,
  });

  final String casaId;
  final String partidaId;
}

class PartidaPlanDetallePage extends StatefulWidget {
  const PartidaPlanDetallePage({super.key});

  @override
  State<PartidaPlanDetallePage> createState() => _PartidaPlanDetallePageState();
}

class _PartidaPlanDetallePageState extends State<PartidaPlanDetallePage> {
  final CasasRepository _casasRepository = CasasRepository.instance;
  final PartidasRepository _partidasRepository = PartidasRepository.instance;
  final PlanPartidasCasaRepository _planRepository =
      PlanPartidasCasaRepository.instance;
  final UsuariosCalidadRepository _usuariosCalidadRepository =
      UsuariosCalidadRepository.instance;

  @override
  void initState() {
    super.initState();
    _casasRepository.addListener(_refrescar);
    _planRepository.addListener(_refrescar);
  }

  @override
  void dispose() {
    _casasRepository.removeListener(_refrescar);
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

  bool _esMismoDia(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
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

  List<UsuarioCalidad> _supervisoresPlataforma() {
    return _usuariosCalidadRepository.todos
        .where(
          (usuario) => usuario.activo && usuario.rol == RolCalidad.supervisor,
        )
        .toList(growable: false);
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

  Color _colorEstado(EstadoPlanPartidaCasa estado) {
    switch (estado) {
      case EstadoPlanPartidaCasa.pendiente:
        return const Color(0xFF90A5B7);
      case EstadoPlanPartidaCasa.enProceso:
        return const Color(0xFFA96A12);
      case EstadoPlanPartidaCasa.observada:
        return const Color(0xFFAE3E44);
      case EstadoPlanPartidaCasa.terminada:
        return const Color(0xFF2B7A4B);
    }
  }

  Future<void> _editarPlan({
    required CasaModel casa,
    required PartidaCalidadModel partida,
    required PlanPartidaCasaModel plan,
  }) async {
    final ordenController = TextEditingController(text: plan.orden.toString());
    final maestroController = TextEditingController(
      text: (plan.responsableUsuarioId ?? '').trim().isEmpty
          ? (plan.responsable ?? '')
          : '',
    );
    var fechaInicio = plan.fechaInicio;
    var fechaTermino = plan.fechaTermino;
    var estado = plan.estado;
    final supervisores = _supervisoresPlataforma();
    var responsableEsSupervisor =
        (plan.responsableUsuarioId ?? '').trim().isNotEmpty ||
            (plan.responsable ?? '').trim().isEmpty;
    UsuarioCalidad? supervisorSeleccionado =
        supervisores.cast<UsuarioCalidad?>().firstWhere(
              (usuario) => usuario?.id == plan.responsableUsuarioId,
              orElse: () => supervisores.isNotEmpty ? supervisores.first : null,
            );

    final guardado = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Plan de ${partida.nombre}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: ordenController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Orden de corrida',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<EstadoPlanPartidaCasa>(
                  initialValue: estado,
                  decoration: const InputDecoration(
                    labelText: 'Estado',
                    border: OutlineInputBorder(),
                  ),
                  items: EstadoPlanPartidaCasa.values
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
                      estado = value;
                    });
                  },
                ),
                const SizedBox(height: 14),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event_available_outlined),
                  title: const Text('Inicio'),
                  subtitle: Text(_formatearFecha(fechaInicio)),
                  onTap: () async {
                    final fecha = await _seleccionarFecha(fechaInicio);
                    if (fecha == null) return;
                    setDialogState(() {
                      fechaInicio = fecha;
                    });
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.flag_outlined),
                  title: const Text('Termino'),
                  subtitle: Text(_formatearFecha(fechaTermino)),
                  onTap: () async {
                    final fecha = await _seleccionarFecha(fechaTermino);
                    if (fecha == null) return;
                    setDialogState(() {
                      fechaTermino = fecha;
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
                  TextField(
                    controller: maestroController,
                    decoration: const InputDecoration(
                      labelText: 'Nombre del maestro',
                      border: OutlineInputBorder(),
                    ),
                  ),
                if (casa.fechaEntrega != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF6F9FC),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      'Entrega de la casa: ${_formatearFecha(casa.fechaEntrega)}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF66788A),
                      ),
                    ),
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
                final orden =
                    int.tryParse(ordenController.text.trim()) ?? plan.orden;
                if (responsableEsSupervisor && supervisorSeleccionado == null) {
                  return;
                }
                if (!responsableEsSupervisor &&
                    maestroController.text.trim().isEmpty) {
                  return;
                }
                _planRepository.guardarPlan(
                  casaId: casa.id,
                  partidaId: partida.id,
                  orden: orden,
                  estado: estado,
                  fechaInicio: fechaInicio,
                  fechaTermino: fechaTermino,
                  responsable: responsableEsSupervisor
                      ? supervisorSeleccionado?.nombre
                      : maestroController.text.trim(),
                  responsableUsuarioId: responsableEsSupervisor
                      ? supervisorSeleccionado?.id
                      : null,
                );
                Navigator.pop(context, true);
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );

    if (!mounted || guardado != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Plan de la partida actualizado.')),
    );
  }

  Future<void> _gestionarTarea({
    required CasaModel casa,
    required PartidaCalidadModel partida,
    TareaDiariaPartidaModel? tarea,
  }) async {
    final descripcionController =
        TextEditingController(text: tarea?.descripcion ?? '');
    var fechaInicio = tarea?.fecha ?? DateTime.now();
    var fechaTermino = tarea?.fechaTermino ?? tarea?.fecha ?? DateTime.now();

    final guardada = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(tarea == null ? 'Nueva tarea diaria' : 'Editar tarea'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: descripcionController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Tarea',
                    hintText: 'Ej: Aplicar segunda mano en dormitorio 2',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.today_outlined),
                  title: const Text('Fecha de partida'),
                  subtitle: Text(_formatearFecha(fechaInicio)),
                  onTap: () async {
                    final seleccion = await _seleccionarFecha(fechaInicio);
                    if (seleccion == null) return;
                    setDialogState(() {
                      fechaInicio = seleccion;
                      if (fechaTermino.isBefore(fechaInicio)) {
                        fechaTermino = fechaInicio;
                      }
                    });
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event_available_outlined),
                  title: const Text('Fecha de término'),
                  subtitle: Text(_formatearFecha(fechaTermino)),
                  onTap: () async {
                    final seleccion = await _seleccionarFecha(fechaTermino);
                    if (seleccion == null) return;
                    setDialogState(() {
                      fechaTermino = seleccion.isBefore(fechaInicio)
                          ? fechaInicio
                          : seleccion;
                    });
                  },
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
                if (descripcionController.text.trim().isEmpty) {
                  return;
                }
                if (tarea == null) {
                  _planRepository.agregarTarea(
                    casaId: casa.id,
                    partidaId: partida.id,
                    descripcion: descripcionController.text,
                    fecha: fechaInicio,
                    fechaTermino: fechaTermino,
                  );
                } else {
                  _planRepository.editarTarea(
                    casaId: casa.id,
                    partidaId: partida.id,
                    tareaId: tarea.id,
                    descripcion: descripcionController.text,
                    fecha: fechaInicio,
                    fechaTermino: fechaTermino,
                  );
                }
                Navigator.pop(context, true);
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );

    if (!mounted || guardada != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Tarea diaria actualizada.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final args =
        ModalRoute.of(context)!.settings.arguments as PartidaPlanDetalleArgs;
    final casa = _casasRepository.obtenerPorId(args.casaId);
    final partida = _partidasRepository.obtenerPorId(args.partidaId);

    if (casa == null || partida == null) {
      return const Scaffold(
        body: Center(child: Text('No se encontro la partida solicitada.')),
      );
    }

    final planesCasa = _planRepository.obtenerPlanesPorCasa(
      casaId: casa.id,
      partidaIds: casa.partidaIds,
    );
    final plan = _planRepository.obtenerOcrearPlan(
      casaId: casa.id,
      partidaId: partida.id,
      ordenPorDefecto: casa.partidaIds.indexOf(partida.id) + 1,
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: AppBar(
        title: Text(partida.nombre),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF274055),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: const LinearGradient(
                colors: [
                  Color(0xFFEEF5FB),
                  Color(0xFFD9E9F6),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${casa.nombre} · ${partida.nombre}',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF22313F),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  partida.descripcion.isEmpty
                      ? 'Planifica fechas, corrida y tareas diarias de esta partida.'
                      : partida.descripcion,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.45,
                    color: Color(0xFF66788A),
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _buildPill('Orden ${plan.orden}'),
                    _buildPill('Inicio ${_formatearFecha(plan.fechaInicio)}'),
                    _buildPill('Fin ${_formatearFecha(plan.fechaTermino)}'),
                    if ((plan.responsable ?? '').trim().isNotEmpty)
                      _buildPill('Resp. ${_etiquetaResponsable(plan)}'),
                    _buildPill('Entrega ${_formatearFecha(casa.fechaEntrega)}'),
                  ],
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => _editarPlan(
                    casa: casa,
                    partida: partida,
                    plan: plan,
                  ),
                  icon: const Icon(Icons.edit_calendar_outlined),
                  label: const Text('Editar plan'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2B5876),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _buildTimelineCard(
            casa: casa,
            partidaSeleccionadaId: partida.id,
            planesCasa: planesCasa,
          ),
          const SizedBox(height: 18),
          _buildTareasCard(
            casa: casa,
            partida: partida,
            plan: plan,
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineCard({
    required CasaModel casa,
    required String partidaSeleccionadaId,
    required List<PlanPartidaCasaModel> planesCasa,
  }) {
    return Container(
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
            'Corrida de partidas',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Color(0xFF22313F),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Vista tipo plan para ${casa.nombre}, con el orden en que sale cada partida.',
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF66788A),
            ),
          ),
          const SizedBox(height: 16),
          ...planesCasa.map(
            (plan) {
              final partida = _partidasRepository.obtenerPorId(plan.partidaId);
              if (partida == null) {
                return const SizedBox.shrink();
              }
              final seleccionada = plan.partidaId == partidaSeleccionadaId;
              final progreso = plan.porcentajeTareas / 100;

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: seleccionada
                      ? const Color(0xFFF2F8FD)
                      : const Color(0xFFF9FBFD),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: seleccionada
                        ? const Color(0xFF9EC4E2)
                        : const Color(0xFFE1EAF2),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: _colorEstado(plan.estado)
                                .withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${plan.orden}',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: _colorEstado(plan.estado),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            partida.nombre,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF22313F),
                            ),
                          ),
                        ),
                        Text(
                          plan.estado.etiqueta,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _colorEstado(plan.estado),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: progreso == 0 ? 0.02 : progreso,
                        minHeight: 10,
                        backgroundColor: const Color(0xFFEAF3FA),
                        valueColor: AlwaysStoppedAnimation<Color>(
                            _colorEstado(plan.estado)),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Inicio ${_formatearFecha(plan.fechaInicio)} · Fin ${_formatearFecha(plan.fechaTermino)} · ${plan.tareasDiarias.where((t) => t.completada).length}/${plan.tareasDiarias.length} tareas',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF66788A),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTareasCard({
    required CasaModel casa,
    required PartidaCalidadModel partida,
    required PlanPartidaCasaModel plan,
  }) {
    final tareas = [...plan.tareasDiarias]
      ..sort((a, b) => a.fecha.compareTo(b.fecha));

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE1EAF2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Tareas diarias',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF22313F),
                  ),
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _gestionarTarea(
                  casa: casa,
                  partida: partida,
                ),
                icon: const Icon(Icons.add_task_outlined),
                label: const Text('Nueva tarea'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2B5876),
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Define el trabajo diario de esta partida y marca el avance real.',
            style: TextStyle(
              fontSize: 13,
              color: Color(0xFF66788A),
            ),
          ),
          const SizedBox(height: 16),
          if (tareas.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF6F9FC),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Text(
                'Todavia no hay tareas cargadas para esta partida.',
                style: TextStyle(
                  fontSize: 13,
                  color: Color(0xFF66788A),
                ),
              ),
            )
          else
            ...tareas.map(
              (tarea) => Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FBFD),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE1EAF2)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Checkbox(
                      value: tarea.completada,
                      onChanged: (value) {
                        _planRepository.cambiarEstadoTarea(
                          casaId: casa.id,
                          partidaId: partida.id,
                          tareaId: tarea.id,
                          completada: value ?? false,
                        );
                      },
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tarea.descripcion,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: tarea.completada
                                  ? const Color(0xFF66788A)
                                  : const Color(0xFF22313F),
                              decoration: tarea.completada
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            tarea.fechaTermino != null &&
                                    !_esMismoDia(
                                        tarea.fecha, tarea.fechaTermino!)
                                ? 'Inicio: ${_formatearFecha(tarea.fecha)} · Fin: ${_formatearFecha(tarea.fechaTermino)}'
                                : 'Fecha: ${_formatearFecha(tarea.fecha)}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF66788A),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Editar tarea',
                      onPressed: () => _gestionarTarea(
                        casa: casa,
                        partida: partida,
                        tarea: tarea,
                      ),
                      icon: const Icon(
                        Icons.edit_outlined,
                        color: Color(0xFF2B5876),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Eliminar tarea',
                      onPressed: () {
                        _planRepository.eliminarTarea(
                          casaId: casa.id,
                          partidaId: partida.id,
                          tareaId: tarea.id,
                        );
                      },
                      icon: const Icon(
                        Icons.delete_outline,
                        color: Color(0xFFAE3E44),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPill(String texto) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        texto,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Color(0xFF2B5876),
        ),
      ),
    );
  }
}
