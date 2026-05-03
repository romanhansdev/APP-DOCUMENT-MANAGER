import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/prevencion_session.dart';
import '../data/programa_preventivo_data.dart';
import '../models/programa_preventivo_model.dart';
import 'actividad_preventiva_detalle_page.dart';
import 'nueva_actividad_preventiva_page.dart';

enum FiltroActividadPreventiva {
  todas,
  pendientes,
  enProceso,
  realizadas,
}

enum VistaProgramaPreventivo {
  diario,
  semanal,
  mensual,
}

/// Vista operativa del programa preventivo para terreno.
class ProgramaPreventivoPage extends StatefulWidget {
  const ProgramaPreventivoPage({super.key});

  @override
  State<ProgramaPreventivoPage> createState() => _ProgramaPreventivoPageState();
}

class _ProgramaPreventivoPageState extends State<ProgramaPreventivoPage> {
  final ProgramaPreventivoRepository _repository =
      ProgramaPreventivoRepository.instance;
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');

  FiltroActividadPreventiva _filtro = FiltroActividadPreventiva.todas;
  VistaProgramaPreventivo _vista = VistaProgramaPreventivo.diario;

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

  List<ActividadPreventiva> _base() {
    final obraId = PrevencionSession.instance.obraActivaId;
    if (obraId == null) {
      return _repository.todas;
    }

    return _repository.obtenerPorObra(obraId);
  }

  DateTime _inicioSemana(DateTime fecha) {
    final base = DateTime(fecha.year, fecha.month, fecha.day);
    return base.subtract(Duration(days: base.weekday - 1));
  }

  List<ActividadPreventiva> _baseVista() {
    final base = _base();
    final hoy = DateTime.now();
    final dia = DateTime(hoy.year, hoy.month, hoy.day);

    return switch (_vista) {
      VistaProgramaPreventivo.diario => _repository.obtenerPorRango(
          inicio: dia,
          fin: dia,
          obraId: PrevencionSession.instance.obraActivaId,
        ),
      VistaProgramaPreventivo.semanal => _repository.obtenerPorRango(
          inicio: _inicioSemana(hoy),
          fin: _inicioSemana(hoy).add(const Duration(days: 6)),
          obraId: PrevencionSession.instance.obraActivaId,
        ),
      VistaProgramaPreventivo.mensual => base
          .where(
            (item) =>
                item.fechaProgramada.month == hoy.month &&
                item.fechaProgramada.year == hoy.year,
          )
          .toList(),
    };
  }

  List<ActividadPreventiva> _filtradas() {
    final base = _baseVista();
    return switch (_filtro) {
      FiltroActividadPreventiva.todas => base,
      FiltroActividadPreventiva.pendientes => base
          .where((item) => item.estado == EstadoActividadPreventiva.pendiente)
          .toList(),
      FiltroActividadPreventiva.enProceso => base
          .where((item) => item.estado == EstadoActividadPreventiva.enProceso)
          .toList(),
      FiltroActividadPreventiva.realizadas => base
          .where((item) => item.estado == EstadoActividadPreventiva.terminada)
          .toList(),
    };
  }

  Future<void> _abrirNuevoPrograma() async {
    final resultado = await Navigator.push<ResultadoProgramaMensual>(
      context,
      MaterialPageRoute(
        builder: (_) => const NuevaActividadPreventivaPage(),
      ),
    );

    if (resultado == null || !mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          resultado.charlasGeneradas > 0
              ? 'Programa registrado con ${resultado.actividadesGeneradas} actividad(es) y ${resultado.charlasGeneradas} charla(s).'
              : 'Programa registrado con ${resultado.actividadesGeneradas} actividad(es).',
        ),
      ),
    );
  }

  Future<void> _abrirActividadExtraordinaria() async {
    final resultado = await Navigator.push<ResultadoProgramaMensual>(
      context,
      MaterialPageRoute(
        builder: (_) => const NuevaActividadPreventivaPage(
          esExtraordinaria: true,
        ),
      ),
    );

    if (resultado == null || !mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          resultado.charlasGeneradas > 0
              ? 'Actividad extraordinaria registrada y ${resultado.charlasGeneradas} charla(s) cargada(s).'
              : 'Actividad extraordinaria registrada correctamente.',
        ),
      ),
    );
  }

  void _actualizarEstado(
    ActividadPreventiva actividad,
    EstadoActividadPreventiva estado,
  ) {
    _repository.actualizarEstadoActividad(actividad.id, estado);
  }

  Color _colorEstado(EstadoActividadPreventiva estado) {
    switch (estado) {
      case EstadoActividadPreventiva.pendiente:
        return const Color(0xFFE67E22);
      case EstadoActividadPreventiva.enProceso:
        return const Color(0xFF2980B9);
      case EstadoActividadPreventiva.terminada:
        return const Color(0xFF2E9E62);
    }
  }

  String _tituloVista() {
    final hoy = DateTime.now();
    return switch (_vista) {
      VistaProgramaPreventivo.diario =>
        'Lo que toca hoy (${_dateFormat.format(hoy)})',
      VistaProgramaPreventivo.semanal => 'Programa de esta semana',
      VistaProgramaPreventivo.mensual =>
        'Programa mensual de ${_nombreMes(hoy.month)} ${hoy.year}',
    };
  }

  String _descripcionVista() {
    return switch (_vista) {
      VistaProgramaPreventivo.diario =>
        'Aquí se muestran las actividades que corresponde ejecutar hoy en obra.',
      VistaProgramaPreventivo.semanal =>
        'Aquí se concentran todas las actividades que deben ejecutarse durante la semana.',
      VistaProgramaPreventivo.mensual =>
        'Aquí ves todo lo que quedó programado dentro del mes actual, incluidas actividades extraordinarias del período.',
    };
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

  @override
  Widget build(BuildContext context) {
    final obra = PrevencionSession.instance.obraActiva;
    final actividadesVista = _baseVista();
    final actividades = _filtradas();
    final base = _base();
    final hoy = DateTime.now();
    final totalHoy = _repository
        .obtenerPorRango(
          inicio: DateTime(hoy.year, hoy.month, hoy.day),
          fin: DateTime(hoy.year, hoy.month, hoy.day),
          obraId: PrevencionSession.instance.obraActivaId,
        )
        .length;
    final totalSemana = _repository
        .obtenerPorRango(
          inicio: _inicioSemana(hoy),
          fin: _inicioSemana(hoy).add(const Duration(days: 6)),
          obraId: PrevencionSession.instance.obraActivaId,
        )
        .length;
    final totalMes = base
        .where(
          (item) =>
              item.fechaProgramada.month == hoy.month &&
              item.fechaProgramada.year == hoy.year,
        )
        .length;
    final extraordinarias = base.where((item) => item.esExtraordinaria).length;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F4F7),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        title: const Text('Programa Preventivo'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          children: [
            const Text(
              'Programa Preventivo',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1F1F1F),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Planifica por periodo, revisa qué toca ejecutar hoy, esta semana o este mes, y actualiza los estados directamente desde terreno.',
              style: TextStyle(
                fontSize: 15,
                color: Color(0xFF6B6B6B),
                height: 1.4,
              ),
            ),
            if (obra != null) ...[
              const SizedBox(height: 14),
              _ProgramaInfoCard(texto: 'Obra activa: ${obra.nombre}'),
            ],
            const SizedBox(height: 18),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _ResumenProgramaCard(
                  titulo: 'Programa diario',
                  valor: totalHoy.toString(),
                  color: const Color(0xFF2455A6),
                  seleccionado: _vista == VistaProgramaPreventivo.diario,
                  onTap: () => setState(() {
                    _vista = VistaProgramaPreventivo.diario;
                  }),
                ),
                _ResumenProgramaCard(
                  titulo: 'Programa semanal',
                  valor: totalSemana.toString(),
                  color: const Color(0xFFE67E22),
                  seleccionado: _vista == VistaProgramaPreventivo.semanal,
                  onTap: () => setState(() {
                    _vista = VistaProgramaPreventivo.semanal;
                  }),
                ),
                _ResumenProgramaCard(
                  titulo: 'Programa mensual',
                  valor: totalMes.toString(),
                  color: const Color(0xFF0A6784),
                  seleccionado: _vista == VistaProgramaPreventivo.mensual,
                  onTap: () => setState(() {
                    _vista = VistaProgramaPreventivo.mensual;
                  }),
                ),
                _ResumenProgramaCard(
                  titulo: 'Extraordinarias',
                  valor: extraordinarias.toString(),
                  color: const Color(0xFF7B3FA3),
                  onTap: _abrirActividadExtraordinaria,
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _abrirNuevoPrograma,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0A6784),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: const Icon(Icons.calendar_month_outlined),
                    label: const Text('Nuevo programa'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _abrirActividadExtraordinaria,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF7B3FA3),
                      side: const BorderSide(color: Color(0xFF7B3FA3)),
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: const Icon(Icons.add_task_outlined),
                    label: const Text('Extraordinaria'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _tituloVista(),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1F1F1F),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _descripcionVista(),
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF6B6B6B),
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _ProgramaPill(
                        texto: '${actividadesVista.length} actividad(es)',
                        icono: Icons.playlist_add_check_circle_outlined,
                      ),
                      _ProgramaPill(
                        texto:
                            '${actividadesVista.where((item) => item.estado == EstadoActividadPreventiva.pendiente).length} pendientes',
                        icono: Icons.pending_actions_outlined,
                      ),
                      _ProgramaPill(
                        texto:
                            '${actividadesVista.where((item) => item.estado == EstadoActividadPreventiva.enProceso).length} en proceso',
                        icono: Icons.autorenew_outlined,
                      ),
                      _ProgramaPill(
                        texto:
                            '${actividadesVista.where((item) => item.estado == EstadoActividadPreventiva.terminada).length} realizadas',
                        icono: Icons.verified_outlined,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FiltroProgramaChip(
                    label: 'Todas',
                    seleccionado: _filtro == FiltroActividadPreventiva.todas,
                    onTap: () => setState(() {
                      _filtro = FiltroActividadPreventiva.todas;
                    }),
                  ),
                  _FiltroProgramaChip(
                    label: 'Pendientes',
                    seleccionado:
                        _filtro == FiltroActividadPreventiva.pendientes,
                    onTap: () => setState(() {
                      _filtro = FiltroActividadPreventiva.pendientes;
                    }),
                  ),
                  _FiltroProgramaChip(
                    label: 'En proceso',
                    seleccionado:
                        _filtro == FiltroActividadPreventiva.enProceso,
                    onTap: () => setState(() {
                      _filtro = FiltroActividadPreventiva.enProceso;
                    }),
                  ),
                  _FiltroProgramaChip(
                    label: 'Realizadas',
                    seleccionado:
                        _filtro == FiltroActividadPreventiva.realizadas,
                    onTap: () => setState(() {
                      _filtro = FiltroActividadPreventiva.realizadas;
                    }),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            if (actividades.isEmpty)
              const _ProgramaVacioCard(
                texto:
                    'No hay actividades para esta vista. Puedes cargar un programa o registrar una actividad extraordinaria.',
              )
            else
              ...actividades.map(
                (actividad) => Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  child: Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(22),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ActividadPreventivaDetallePage(
                              actividadId: actividad.id,
                            ),
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF3F3F3),
                                          borderRadius:
                                              BorderRadius.circular(99),
                                        ),
                                        child: Text(
                                          actividad.id,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF5A5A5A),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        actividad.nombreActividad,
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF1F1F1F),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        actividad.descripcion,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          color: Color(0xFF444444),
                                          height: 1.4,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        actividad.esExtraordinaria
                                            ? 'Actividad extraordinaria'
                                            : '${actividad.frecuenciaSegura.etiqueta} · ${actividad.programaMensualNombreSeguro}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: actividad.esExtraordinaria
                                              ? const Color(0xFF7B3FA3)
                                              : const Color(0xFF0A6784),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _colorEstado(
                                      actividad.estado,
                                    ).withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    actividad.estado.etiqueta,
                                    style: TextStyle(
                                      color: _colorEstado(actividad.estado),
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _ProgramaPill(
                                  texto: actividad.responsable,
                                  icono: Icons.person_outline,
                                ),
                                _ProgramaPill(
                                  texto: actividad.tipoSeguro.etiqueta,
                                  icono: actividad.esCharlaPlanificada
                                      ? Icons.record_voice_over_outlined
                                      : Icons.task_alt_outlined,
                                ),
                                _ProgramaPill(
                                  texto: _dateFormat
                                      .format(actividad.fechaProgramada),
                                  icono: Icons.event_outlined,
                                ),
                                if (actividad.esCharlaPlanificada &&
                                    actividad.supervisorNombres.isNotEmpty)
                                  _ProgramaPill(
                                    texto:
                                        actividad.supervisorNombres.join(', '),
                                    icono: Icons.groups_outlined,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              'Actualizar estado',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1F1F1F),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _EstadoAccionChip(
                                  label: 'Pendiente',
                                  seleccionado: actividad.estado ==
                                      EstadoActividadPreventiva.pendiente,
                                  color: const Color(0xFFE67E22),
                                  onTap: () => _actualizarEstado(
                                    actividad,
                                    EstadoActividadPreventiva.pendiente,
                                  ),
                                ),
                                _EstadoAccionChip(
                                  label: 'En proceso',
                                  seleccionado: actividad.estado ==
                                      EstadoActividadPreventiva.enProceso,
                                  color: const Color(0xFF2980B9),
                                  onTap: () => _actualizarEstado(
                                    actividad,
                                    EstadoActividadPreventiva.enProceso,
                                  ),
                                ),
                                _EstadoAccionChip(
                                  label: 'Realizada',
                                  seleccionado: actividad.estado ==
                                      EstadoActividadPreventiva.terminada,
                                  color: const Color(0xFF2E9E62),
                                  onTap: () => _actualizarEstado(
                                    actividad,
                                    EstadoActividadPreventiva.terminada,
                                  ),
                                ),
                              ],
                            ),
                          ],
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

class _ResumenProgramaCard extends StatelessWidget {
  const _ResumenProgramaCard({
    required this.titulo,
    required this.valor,
    required this.color,
    required this.onTap,
    this.seleccionado = false,
  });

  final String titulo;
  final String valor;
  final Color color;
  final VoidCallback onTap;
  final bool seleccionado;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 170,
      child: Material(
        color: seleccionado ? color.withValues(alpha: 0.12) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  valor,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF6B6B6B),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FiltroProgramaChip extends StatelessWidget {
  const _FiltroProgramaChip({
    required this.label,
    required this.seleccionado,
    required this.onTap,
  });

  final String label;
  final bool seleccionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: seleccionado,
        onSelected: (_) => onTap(),
        selectedColor: const Color(0xFF0A6784),
        backgroundColor: Colors.white,
        side: BorderSide(
          color:
              seleccionado ? const Color(0xFF0A6784) : const Color(0xFFE2E2E2),
        ),
        labelStyle: TextStyle(
          color: seleccionado ? Colors.white : const Color(0xFF444444),
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _EstadoAccionChip extends StatelessWidget {
  const _EstadoAccionChip({
    required this.label,
    required this.seleccionado,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool seleccionado;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: seleccionado,
      onSelected: (_) => onTap(),
      selectedColor: color,
      backgroundColor: Colors.white,
      side: BorderSide(color: color.withValues(alpha: 0.4)),
      labelStyle: TextStyle(
        color: seleccionado ? Colors.white : color,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _ProgramaPill extends StatelessWidget {
  const _ProgramaPill({
    required this.texto,
    required this.icono,
  });

  final String texto;
  final IconData icono;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F3F3),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 16, color: const Color(0xFF666666)),
          const SizedBox(width: 6),
          Text(
            texto,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF4A4A4A),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgramaInfoCard extends StatelessWidget {
  const _ProgramaInfoCard({
    required this.texto,
  });

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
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

class _ProgramaVacioCard extends StatelessWidget {
  const _ProgramaVacioCard({
    required this.texto,
  });

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        texto,
        style: const TextStyle(
          fontSize: 14,
          color: Color(0xFF555555),
          height: 1.4,
        ),
      ),
    );
  }
}
