import 'package:flutter/material.dart';

import '../data/calidad_session.dart';
import '../models/casa_model.dart';
import '../models/proyecto_calidad_model.dart';
import '../repositories/casas_repository.dart';
import '../repositories/proyectos_calidad_repository.dart';
import '../services/calidad_avance_service.dart';

class CasasPage extends StatefulWidget {
  const CasasPage({super.key});

  @override
  State<CasasPage> createState() => _CasasPageState();
}

class _CasasPageState extends State<CasasPage> {
  final CasasRepository _casasRepository = CasasRepository.instance;
  final ProyectosCalidadRepository _proyectosRepository =
      ProyectosCalidadRepository.instance;
  final CalidadAvanceService _avanceService = CalidadAvanceService.instance;
  bool _solicitudInicialProcesada = false;

  @override
  void initState() {
    super.initState();
    _casasRepository.addListener(_refrescar);
    _proyectosRepository.addListener(_refrescar);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_solicitudInicialProcesada) {
      return;
    }
    _solicitudInicialProcesada = true;

    final args = ModalRoute.of(context)?.settings.arguments;
    if (args == 'crear_proyecto') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _crearProyecto();
        }
      });
    }
  }

  @override
  void dispose() {
    _casasRepository.removeListener(_refrescar);
    _proyectosRepository.removeListener(_refrescar);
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

  int _totalPorEstado(EstadoGeneralCasa estado) {
    return _casasVisibles()
        .where((casa) => casa.estadoGeneral == estado)
        .length;
  }

  List<ProyectoCalidadModel> _proyectosVisibles() {
    final session = CalidadSession.instance;
    final usuario = session.usuarioActivo;
    final proyectos = _proyectosRepository.todos;
    if (usuario == null || session.esAdministrador) {
      return proyectos;
    }
    return proyectos
        .where((proyecto) => usuario.proyectoIds.contains(proyecto.id))
        .toList();
  }

  List<CasaModel> _casasVisibles() {
    final proyectoIds =
        _proyectosVisibles().map((proyecto) => proyecto.id).toSet();
    return _casasRepository.todas
        .where((casa) => proyectoIds.contains(casa.proyectoId))
        .toList();
  }

  Future<void> _crearProyecto() async {
    final session = CalidadSession.instance;
    if (!session.puedeCrearProyectos) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('No tienes permiso para crear proyectos.')),
      );
      return;
    }

    final formKey = GlobalKey<FormState>();
    final nombreController = TextEditingController();
    final descripcionController = TextEditingController();
    DateTime? fechaInicio;
    DateTime? fechaEntrega;

    final creado = await showDialog<ProyectoCalidadModel>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Crear proyecto'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nombreController,
                    decoration: const InputDecoration(
                      labelText: 'Nombre del proyecto',
                      hintText: 'Ej: Condominio Vista Norte',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Ingresa un nombre para el proyecto.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: descripcionController,
                    decoration: const InputDecoration(
                      labelText: 'Descripción',
                      hintText: 'Ej: Etapa 1, bloque norte, viviendas piloto',
                      border: OutlineInputBorder(),
                    ),
                    minLines: 2,
                    maxLines: 3,
                  ),
                  const SizedBox(height: 14),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.play_circle_outline),
                    title: const Text('Inicio del proyecto'),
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
                    title: const Text('Entrega del proyecto'),
                    subtitle: Text(_formatearFecha(fechaEntrega)),
                    onTap: () async {
                      final fecha = await _seleccionarFecha(fechaEntrega);
                      if (fecha == null) return;
                      setDialogState(() {
                        fechaEntrega = fecha;
                      });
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
                final proyecto = _proyectosRepository.crearProyecto(
                  nombre: nombreController.text,
                  descripcion: descripcionController.text,
                  fechaInicio: fechaInicio,
                  fechaEntrega: fechaEntrega,
                );
                if (session.esSupervisor) {
                  session.asignarProyectoAlUsuarioActivo(proyecto.id);
                }
                Navigator.pop(context, proyecto);
              },
              child: const Text('Crear proyecto'),
            ),
          ],
        ),
      ),
    );

    if (!mounted || creado == null) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${creado.nombre} creado correctamente.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final casas = _casasVisibles();
    final proyectos = _proyectosVisibles();
    final avancePromedio = _avanceService.porcentajeGeneral();

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F9),
      appBar: AppBar(
        title: const Text('Proyectos'),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1F2E4D),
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
                  Color(0xFFEEF0F7),
                  Color(0xFFDDE2EF),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Proyectos',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1B1D2E),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Aquí ves solo el listado de proyectos. Al entrar a cada uno encuentras sus etapas y unidades.',
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.45,
                    color: Color(0xFF6B7084),
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _buildMetricPill('${proyectos.length} proyectos'),
                    _buildMetricPill('${casas.length} unidades'),
                    _buildMetricPill(
                      'En proceso ${_totalPorEstado(EstadoGeneralCasa.enProceso)}',
                    ),
                    _buildMetricPill(
                      'Avance ${avancePromedio.toStringAsFixed(1)}%',
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (CalidadSession.instance.puedeCrearProyectos)
                  ElevatedButton.icon(
                    onPressed: _crearProyecto,
                    icon: const Icon(Icons.add_business_outlined),
                    label: const Text('Crear proyecto'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1F2E4D),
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
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (proyectos.isEmpty)
            const Padding(
              padding: EdgeInsets.all(28),
              child: Center(
                child: Text('No tienes proyectos asignados todavía.'),
              ),
            )
          else
            ...proyectos.map(
              (proyecto) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _buildProyectoCard(proyecto),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildProyectoCard(ProyectoCalidadModel proyecto) {
    final unidades = _casasRepository.obtenerPorProyecto(proyecto.id);
    final etapas = proyecto.etapas;
    final avance = unidades.isEmpty
        ? 0.0
        : unidades.map(_avanceService.porcentajeCasa).reduce((a, b) => a + b) /
            unidades.length;

    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: () {
        Navigator.pushNamed(
          context,
          '/calidad_proyecto_detalle',
          arguments: proyecto.id,
        );
      },
      child: Container(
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF0F7),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.domain_outlined,
                    color: Color(0xFF1F2E4D),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        proyecto.nombre,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1B1D2E),
                        ),
                      ),
                      if (proyecto.descripcion != null &&
                          proyecto.descripcion!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          proyecto.descripcion!,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF6B7084),
                          ),
                        ),
                      ],
                      if (proyecto.fechaInicio != null ||
                          proyecto.fechaEntrega != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Inicio ${_formatearFecha(proyecto.fechaInicio)} · Entrega ${_formatearFecha(proyecto.fechaEntrega)}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF6B7084),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: Color(0xFF8A8FA3),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _buildMetricPill('${etapas.length} etapas'),
                _buildMetricPill('${unidades.length} unidades'),
                _buildMetricPill('Avance ${avance.toStringAsFixed(1)}%'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricPill(String texto) {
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
}
