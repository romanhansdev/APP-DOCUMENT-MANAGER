import 'package:flutter/material.dart';

import '../models/casa_model.dart';
import '../models/proyecto_calidad_model.dart';
import '../repositories/casas_repository.dart';
import '../repositories/proyectos_calidad_repository.dart';
import '../services/calidad_avance_service.dart';

class ProyectoDetallePage extends StatefulWidget {
  const ProyectoDetallePage({super.key});

  @override
  State<ProyectoDetallePage> createState() => _ProyectoDetallePageState();
}

class _ProyectoDetallePageState extends State<ProyectoDetallePage> {
  final CasasRepository _casasRepository = CasasRepository.instance;
  final ProyectosCalidadRepository _proyectosRepository =
      ProyectosCalidadRepository.instance;
  final CalidadAvanceService _avanceService = CalidadAvanceService.instance;

  @override
  void initState() {
    super.initState();
    _casasRepository.addListener(_refrescar);
    _proyectosRepository.addListener(_refrescar);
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

  Future<void> _crearEtapa(ProyectoCalidadModel proyecto) async {
    final formKey = GlobalKey<FormState>();
    final nombreController = TextEditingController(
      text: 'Etapa ${proyecto.etapas.length + 1}',
    );
    final descripcionController = TextEditingController();

    final creada = await showDialog<EtapaProyectoCalidadModel>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Crear etapa'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nombreController,
                  decoration: const InputDecoration(
                    labelText: 'Nombre de la etapa',
                    hintText: 'Ej: Etapa 2',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Ingresa un nombre para la etapa.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: descripcionController,
                  decoration: const InputDecoration(
                    labelText: 'Descripción',
                    hintText: 'Ej: Casas del segundo lote',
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
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState?.validate() != true) {
                return;
              }
              final etapa = _proyectosRepository.crearEtapa(
                proyectoId: proyecto.id,
                nombre: nombreController.text,
                descripcion: descripcionController.text,
              );
              Navigator.pop(context, etapa);
            },
            child: const Text('Crear etapa'),
          ),
        ],
      ),
    );

    if (!mounted || creada == null) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${creada.nombre} creada en ${proyecto.nombre}.'),
      ),
    );
  }

  Future<void> _agregarUnidad({
    required ProyectoCalidadModel proyecto,
    EtapaProyectoCalidadModel? etapaInicial,
  }) async {
    final formKey = GlobalKey<FormState>();
    final numeroController = TextEditingController();
    final tipoController = TextEditingController(text: 'Tipo A');
    final etapas = proyecto.etapas;
    String etiquetaUnidad = 'Casa';
    var estado = EstadoGeneralCasa.pendiente;
    var etapaSeleccionada = etapaInicial ?? etapas.first;
    DateTime? fechaInicio = proyecto.fechaInicio ?? DateTime.now();

    final creada = await showDialog<CasaModel>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text('Crear unidad en ${proyecto.nombre}'),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<EtapaProyectoCalidadModel>(
                        initialValue: etapaSeleccionada,
                        decoration: const InputDecoration(
                          labelText: 'Etapa',
                          border: OutlineInputBorder(),
                        ),
                        items: etapas
                            .map(
                              (etapa) => DropdownMenuItem(
                                value: etapa,
                                child: Text(etapa.nombre),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value == null) return;
                          setDialogState(() {
                            etapaSeleccionada = value;
                          });
                        },
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        initialValue: etiquetaUnidad,
                        decoration: const InputDecoration(
                          labelText: 'Tipo de unidad',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'Casa', child: Text('Casa')),
                          DropdownMenuItem(
                            value: 'Edificio',
                            child: Text('Edificio'),
                          ),
                          DropdownMenuItem(value: 'Piso', child: Text('Piso')),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          setDialogState(() {
                            etiquetaUnidad = value;
                          });
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: numeroController,
                        decoration: InputDecoration(
                          labelText: 'Identificador',
                          hintText: etiquetaUnidad == 'Casa'
                              ? 'Ej: 81'
                              : 'Ej: Torre A / Nivel 3',
                          border: const OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Ingresa un identificador.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: tipoController,
                        decoration: const InputDecoration(
                          labelText: 'Tipo o bloque',
                          hintText: 'Ej: Tipo A / Torre Norte / Nivel 3',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Ingresa el tipo o bloque.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<EstadoGeneralCasa>(
                        initialValue: estado,
                        decoration: const InputDecoration(
                          labelText: 'Estado inicial',
                          border: OutlineInputBorder(),
                        ),
                        items: EstadoGeneralCasa.values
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
                        leading: const Icon(Icons.play_circle_outline),
                        title: const Text('Inicio de la unidad'),
                        subtitle: Text(_formatearFecha(fechaInicio)),
                        onTap: () async {
                          final fecha = await _seleccionarFecha(fechaInicio);
                          if (fecha == null) return;
                          setDialogState(() {
                            fechaInicio = fecha;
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
                    final casa = _casasRepository.agregarUnidad(
                      proyectoId: proyecto.id,
                      etapaId: etapaSeleccionada.id,
                      etiquetaUnidad: etiquetaUnidad,
                      numero: numeroController.text,
                      tipo: tipoController.text,
                      estadoGeneral: estado,
                      fechaInicio: fechaInicio,
                    );
                    Navigator.pop(context, casa);
                  },
                  child: const Text('Crear unidad'),
                ),
              ],
            );
          },
        );
      },
    );

    if (!mounted || creada == null) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content:
            Text('${creada.nombre} agregada a ${etapaSeleccionada.nombre}.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final proyectoId = ModalRoute.of(context)!.settings.arguments as String;
    final proyecto = _proyectosRepository.obtenerPorId(proyectoId);

    if (proyecto == null) {
      return const Scaffold(
        body: Center(
          child: Text('No se encontró el proyecto solicitado.'),
        ),
      );
    }

    final unidades = _casasRepository.obtenerPorProyecto(proyecto.id);
    final avancePromedio = unidades.isEmpty
        ? 0.0
        : unidades.map(_avanceService.porcentajeCasa).reduce((a, b) => a + b) /
            unidades.length;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: AppBar(
        title: Text(proyecto.nombre),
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
                  proyecto.nombre,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF22313F),
                  ),
                ),
                if (proyecto.descripcion != null &&
                    proyecto.descripcion!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    proyecto.descripcion!,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.45,
                      color: Color(0xFF66788A),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _buildMetricPill('${proyecto.etapas.length} etapas'),
                    _buildMetricPill('${unidades.length} unidades'),
                    _buildMetricPill(
                      'Avance ${avancePromedio.toStringAsFixed(1)}%',
                    ),
                    _buildMetricPill(
                      'Entrega ${_formatearFecha(proyecto.fechaEntrega)}',
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () => _crearEtapa(proyecto),
                      icon: const Icon(Icons.account_tree_outlined),
                      label: const Text('Crear etapa'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2B5876),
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
                    OutlinedButton.icon(
                      onPressed: proyecto.etapas.isEmpty
                          ? null
                          : () => _agregarUnidad(proyecto: proyecto),
                      icon: const Icon(Icons.add_home_work_outlined),
                      label: const Text('Crear unidad'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF2B5876),
                        side: const BorderSide(color: Color(0xFFB7CCDC)),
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
              ],
            ),
          ),
          const SizedBox(height: 18),
          ...proyecto.etapas.map(
            (etapa) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _buildEtapaCard(
                proyecto: proyecto,
                etapa: etapa,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEtapaCard({
    required ProyectoCalidadModel proyecto,
    required EtapaProyectoCalidadModel etapa,
  }) {
    final unidades = _casasRepository.obtenerPorProyectoYEtapa(
      proyectoId: proyecto.id,
      etapaId: etapa.id,
    );

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE1EAF2)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF274055).withValues(alpha: 0.04),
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
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF3FA),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.account_tree_outlined,
                  color: Color(0xFF2B5876),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      etapa.nombre,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF22313F),
                      ),
                    ),
                    if (etapa.descripcion != null &&
                        etapa.descripcion!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        etapa.descripcion!,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF66788A),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              _buildMetricPill('${unidades.length} unidades'),
            ],
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => _agregarUnidad(
              proyecto: proyecto,
              etapaInicial: etapa,
            ),
            icon: const Icon(Icons.add_home_work_outlined),
            label: const Text('Agregar unidad a esta etapa'),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF2B5876),
              side: const BorderSide(color: Color(0xFFB7CCDC)),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (unidades.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF6F9FC),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Text(
                'Todavía no hay unidades en esta etapa.',
                style: TextStyle(
                  fontSize: 13,
                  color: Color(0xFF66788A),
                ),
              ),
            )
          else
            ...unidades.map(
              (casa) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildCasaCard(casa),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCasaCard(CasaModel casa) {
    final avance = _avanceService.porcentajeCasa(casa);

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () {
        Navigator.pushNamed(
          context,
          '/calidad_casa_detalle',
          arguments: casa,
        );
      },
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFFF9FBFD),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE1EAF2)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF274055).withValues(alpha: 0.02),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF3FA),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    casa.etiquetaUnidad == 'Casa'
                        ? Icons.home_work_outlined
                        : Icons.apartment_outlined,
                    color: const Color(0xFF2B5876),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        casa.nombre,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF22313F),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${casa.tipo} · ${casa.estadoGeneral.etiqueta}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF66788A),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Inicio ${_formatearFecha(casa.fechaInicio)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF86A5BF),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: Color(0xFF90A5B7),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE1EAF2)),
              ),
              child: Row(
                children: [
                  _buildProgressRing(avance),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Avance de calidad',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF22313F),
                          ),
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: avance / 100,
                            minHeight: 8,
                            backgroundColor: const Color(0xFFEAF3FA),
                            valueColor: AlwaysStoppedAnimation(
                              _colorAvance(avance),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _buildStateChip(casa.estadoGeneral),
                            _buildMetricPill(
                              avance >= 100
                                  ? 'Lista para cierre'
                                  : 'Pendiente ${(100 - avance).toStringAsFixed(1)}%',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _colorAvance(double avance) {
    if (avance >= 90) return const Color(0xFF2B7A4B);
    if (avance >= 50) return const Color(0xFF2B5876);
    if (avance > 0) return const Color(0xFFA96A12);
    return const Color(0xFF90A5B7);
  }

  Widget _buildProgressRing(double avance) {
    return SizedBox(
      width: 64,
      height: 64,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 64,
            height: 64,
            child: CircularProgressIndicator(
              value: avance / 100,
              strokeWidth: 7,
              backgroundColor: const Color(0xFFEAF3FA),
              valueColor: AlwaysStoppedAnimation(_colorAvance(avance)),
            ),
          ),
          Text(
            '${avance.round()}%',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: Color(0xFF22313F),
            ),
          ),
        ],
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
          color: Color(0xFF2B5876),
        ),
      ),
    );
  }

  Widget _buildStateChip(EstadoGeneralCasa estado) {
    Color background;
    Color foreground;

    switch (estado) {
      case EstadoGeneralCasa.pendiente:
        background = const Color(0xFFE8EEF5);
        foreground = const Color(0xFF617487);
      case EstadoGeneralCasa.enProceso:
        background = const Color(0xFFFCE7C9);
        foreground = const Color(0xFFA96A12);
      case EstadoGeneralCasa.observada:
        background = const Color(0xFFF7D7D8);
        foreground = const Color(0xFFAE3E44);
      case EstadoGeneralCasa.terminada:
        background = const Color(0xFFDCEEDC);
        foreground = const Color(0xFF2B7A4B);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        estado.etiqueta,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: foreground,
        ),
      ),
    );
  }
}
