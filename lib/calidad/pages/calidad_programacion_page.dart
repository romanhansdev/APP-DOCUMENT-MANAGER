import 'package:flutter/material.dart';

import '../models/casa_model.dart';
import '../models/plan_partida_casa_model.dart';
import '../repositories/casas_repository.dart';
import '../repositories/partidas_repository.dart';
import '../repositories/plan_partidas_casa_repository.dart';
import 'calidad_planilla_programacion_page.dart';
import 'partida_plan_detalle_page.dart';

enum VistaProgramacionCalidad {
  hoy,
  semana,
  mes,
}

extension VistaProgramacionCalidadX on VistaProgramacionCalidad {
  String get etiqueta {
    switch (this) {
      case VistaProgramacionCalidad.hoy:
        return 'Hoy';
      case VistaProgramacionCalidad.semana:
        return 'Semana';
      case VistaProgramacionCalidad.mes:
        return 'Mes';
    }
  }
}

class CalidadProgramacionPage extends StatefulWidget {
  const CalidadProgramacionPage({super.key});

  @override
  State<CalidadProgramacionPage> createState() =>
      _CalidadProgramacionPageState();
}

class _CalidadProgramacionPageState extends State<CalidadProgramacionPage> {
  final CasasRepository _casasRepository = CasasRepository.instance;
  final PartidasRepository _partidasRepository = PartidasRepository.instance;
  final PlanPartidasCasaRepository _planRepository =
      PlanPartidasCasaRepository.instance;

  VistaProgramacionCalidad _vista = VistaProgramacionCalidad.hoy;
  CasaModel? _casaSeleccionada;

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

  bool _estaEnVista(PlanPartidaCasaModel plan) {
    final ahora = DateTime.now();
    final inicioHoy = DateTime(ahora.year, ahora.month, ahora.day);
    final finHoy = inicioHoy.add(const Duration(days: 1));
    final inicioSemana =
        inicioHoy.subtract(Duration(days: inicioHoy.weekday - 1));
    final finSemana = inicioSemana.add(const Duration(days: 7));
    final inicioMes = DateTime(ahora.year, ahora.month, 1);
    final finMes = DateTime(ahora.year, ahora.month + 1, 1);

    final inicio = plan.fechaInicio;
    final fin = plan.fechaTermino ?? plan.fechaInicio;
    if (inicio == null) return false;

    switch (_vista) {
      case VistaProgramacionCalidad.hoy:
        return !inicio.isAfter(finHoy) && !(fin?.isBefore(inicioHoy) ?? false);
      case VistaProgramacionCalidad.semana:
        return !inicio.isAfter(finSemana) &&
            !(fin?.isBefore(inicioSemana) ?? false);
      case VistaProgramacionCalidad.mes:
        return !inicio.isAfter(finMes) && !(fin?.isBefore(inicioMes) ?? false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final casas = _casasRepository.todas;
    final casaActiva =
        _casaSeleccionada ?? (casas.isNotEmpty ? casas.first : null);
    final planesCasa = casaActiva == null
        ? <PlanPartidaCasaModel>[]
        : _planRepository.obtenerPlanesPorCasa(
            casaId: casaActiva.id,
            partidaIds: casaActiva.partidaIds,
          );
    final planesFiltrados = casaActiva == null
        ? <PlanPartidaCasaModel>[]
        : planesCasa.where(_estaEnVista).toList();
    final tareasHoy = _planRepository
        .obtenerTareasPorFecha(DateTime.now())
        .where((item) => casaActiva == null || item.casaId == casaActiva.id)
        .toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: AppBar(
        title: const Text('Programación'),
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
                const Text(
                  'Plan de corrida',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF22313F),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Mira el orden de las partidas, sus fechas, entrega de casa y las tareas diarias de cada frente.',
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.45,
                    color: Color(0xFF66788A),
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: VistaProgramacionCalidad.values
                      .map(
                        (vista) => ChoiceChip(
                          label: Text(vista.etiqueta),
                          selected: _vista == vista,
                          onSelected: (_) {
                            setState(() {
                              _vista = vista;
                            });
                          },
                          selectedColor: const Color(0xFFD8EAF8),
                          labelStyle: TextStyle(
                            color: _vista == vista
                                ? const Color(0xFF1E4C6B)
                                : const Color(0xFF536576),
                            fontWeight: FontWeight.w600,
                          ),
                          side: const BorderSide(color: Color(0xFFD6E3EF)),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pushNamed(
                      context,
                      '/calidad_planilla_programacion',
                      arguments: PlanillaProgramacionArgs(
                        casaId: casaActiva?.id,
                      ),
                    );
                  },
                  icon: const Icon(Icons.playlist_add_outlined),
                  label: const Text('Agregar programación'),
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
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFE1EAF2)),
            ),
            child: DropdownButtonFormField<CasaModel?>(
              initialValue: _casaSeleccionada,
              decoration: InputDecoration(
                labelText: 'Casa del plan',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                filled: true,
                fillColor: const Color(0xFFF8FBFE),
              ),
              items: casas
                  .map(
                    (casa) => DropdownMenuItem<CasaModel?>(
                      value: casa,
                      child: Text(casa.nombre),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                setState(() {
                  _casaSeleccionada = value;
                });
              },
            ),
          ),
          const SizedBox(height: 18),
          if (casaActiva == null)
            _buildEmptyState('No hay casas creadas para programar.')
          else ...[
            _buildResumenCasa(casaActiva, planesCasa, tareasHoy.length),
            const SizedBox(height: 18),
            _buildGraficoCorrida(casaActiva, planesCasa),
            const SizedBox(height: 18),
            _buildTareasHoy(casaActiva, tareasHoy),
            const SizedBox(height: 18),
            _buildListaVentana(casaActiva, planesFiltrados),
          ],
        ],
      ),
    );
  }

  Widget _buildResumenCasa(
    CasaModel casa,
    List<PlanPartidaCasaModel> planes,
    int totalTareasHoy,
  ) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE1EAF2)),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          _buildInfoPill(casa.nombre),
          _buildInfoPill('Entrega ${_formatearFecha(casa.fechaEntrega)}'),
          _buildInfoPill('${planes.length} partidas en corrida'),
          _buildInfoPill('$totalTareasHoy tarea(s) hoy'),
        ],
      ),
    );
  }

  Widget _buildGraficoCorrida(
    CasaModel casa,
    List<PlanPartidaCasaModel> planes,
  ) {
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
            'Gráfico de corrida',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Color(0xFF22313F),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Orden visual de salida de partidas para ${casa.nombre}.',
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF66788A),
            ),
          ),
          const SizedBox(height: 16),
          if (planes.isEmpty)
            const Text(
              'Todavia no hay partidas planificadas para esta casa.',
              style: TextStyle(
                fontSize: 13,
                color: Color(0xFF66788A),
              ),
            )
          else
            ...planes.map(
              (plan) {
                final partida =
                    _partidasRepository.obtenerPorId(plan.partidaId);
                if (partida == null) return const SizedBox.shrink();
                final progreso = plan.porcentajeTareas / 100;
                return InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () {
                    Navigator.pushNamed(
                      context,
                      '/calidad_partida_plan',
                      arguments: PartidaPlanDetalleArgs(
                        casaId: casa.id,
                        partidaId: plan.partidaId,
                      ),
                    );
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9FBFD),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFE1EAF2)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 30,
                              height: 30,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: _colorEstado(plan.estado)
                                    .withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(999),
                              ),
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
                              _colorEstado(plan.estado),
                            ),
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
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildTareasHoy(
    CasaModel casa,
    List<({String casaId, String partidaId, TareaDiariaPartidaModel tarea})>
        tareas,
  ) {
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
            'Tareas del día',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Color(0xFF22313F),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Trabajo diario programado hoy para ${casa.nombre}.',
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF66788A),
            ),
          ),
          const SizedBox(height: 16),
          if (tareas.isEmpty)
            const Text(
              'No hay tareas diarias cargadas para hoy.',
              style: TextStyle(
                fontSize: 13,
                color: Color(0xFF66788A),
              ),
            )
          else
            ...tareas.map(
              (item) {
                final partida =
                    _partidasRepository.obtenerPorId(item.partidaId);
                if (partida == null) return const SizedBox.shrink();
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9FBFD),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE1EAF2)),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        item.tarea.completada
                            ? Icons.check_circle_outline
                            : Icons.radio_button_unchecked,
                        color: item.tarea.completada
                            ? const Color(0xFF2B7A4B)
                            : const Color(0xFF90A5B7),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.tarea.descripcion,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF22313F),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              partida.nombre,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF66788A),
                              ),
                            ),
                          ],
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

  Widget _buildListaVentana(
    CasaModel casa,
    List<PlanPartidaCasaModel> planes,
  ) {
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
          Text(
            'Ventana ${_vista.etiqueta.toLowerCase()}',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Color(0xFF22313F),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Partidas que caen dentro del rango seleccionado.',
            style: TextStyle(
              fontSize: 13,
              color: Color(0xFF66788A),
            ),
          ),
          const SizedBox(height: 16),
          if (planes.isEmpty)
            _buildEmptyState('No hay partidas en esta ventana de tiempo.')
          else
            ...planes.map(
              (plan) {
                final partida =
                    _partidasRepository.obtenerPorId(plan.partidaId);
                if (partida == null) return const SizedBox.shrink();
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9FBFD),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE1EAF2)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              partida.nombre,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF22313F),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Orden ${plan.orden} · ${_formatearFecha(plan.fechaInicio)} a ${_formatearFecha(plan.fechaTermino)}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF66788A),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Abrir plan',
                        onPressed: () {
                          Navigator.pushNamed(
                            context,
                            '/calidad_partida_plan',
                            arguments: PartidaPlanDetalleArgs(
                              casaId: casa.id,
                              partidaId: plan.partidaId,
                            ),
                          );
                        },
                        icon: const Icon(
                          Icons.arrow_forward_ios,
                          size: 18,
                          color: Color(0xFF90A5B7),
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

  Widget _buildInfoPill(String texto) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF3FA),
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

  Widget _buildEmptyState(String texto) {
    return Container(
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE1EAF2)),
      ),
      child: Text(
        texto,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: Color(0xFF66788A),
        ),
      ),
    );
  }
}
