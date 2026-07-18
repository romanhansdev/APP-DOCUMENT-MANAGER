import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/charlas_seguridad_catalogo_data.dart';
import '../data/charlas_seguridad_data.dart';
import '../data/prevencion_session.dart';
import '../models/charla_seguridad_catalogo_model.dart';
import '../models/charla_seguridad_model.dart';
import '../models/usuario_prevencion_model.dart';

class CargarCharlasDiariasPage extends StatefulWidget {
  const CargarCharlasDiariasPage({super.key});

  @override
  State<CargarCharlasDiariasPage> createState() =>
      _CargarCharlasDiariasPageState();
}

class _CargarCharlasDiariasPageState extends State<CargarCharlasDiariasPage> {
  final _sectorController = TextEditingController(text: 'Frente principal');
  final _repository = CharlasSeguridadRepository.instance;
  final _catalogo = CharlasSeguridadCatalogoRepository.instance;
  final _dateFormat = DateFormat('dd/MM/yyyy');

  PlantillaCharlaSeguridad? _plantillaSeleccionada;
  UsuarioPrevencion? _supervisorSeleccionado;
  DateTime _fechaSeleccionada = DateTime.now();
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _plantillaSeleccionada =
        _catalogo.todas.isEmpty ? null : _catalogo.todas.first;
    final obra = PrevencionSession.instance.obraActiva;
    if (obra != null) {
      final supervisores =
          PrevencionSession.instance.obtenerSupervisoresDeObra(obra.id);
      _supervisorSeleccionado =
          supervisores.isEmpty ? null : supervisores.first;
    }
  }

  @override
  void dispose() {
    _sectorController.dispose();
    super.dispose();
  }

  Future<void> _seleccionarFecha() async {
    final fecha = await showDatePicker(
      context: context,
      initialDate: _fechaSeleccionada,
      firstDate: DateTime(DateTime.now().year - 1),
      lastDate: DateTime(DateTime.now().year + 1, 12, 31),
    );

    if (fecha == null) {
      return;
    }

    setState(() {
      _fechaSeleccionada = fecha;
    });
  }

  CharlaSeguridad _buildCharla({
    required String id,
    required DateTime fecha,
    required PlantillaCharlaSeguridad plantilla,
    required UsuarioPrevencion supervisor,
  }) {
    final session = PrevencionSession.instance;
    final obra = session.obraActiva!;
    final usuario = session.usuarioActivo!;
    final programaId =
        'PM-${fecha.year}-${fecha.month.toString().padLeft(2, '0')}-${obra.id}';

    return CharlaSeguridad(
      id: id,
      obraId: obra.id,
      obraNombre: obra.nombre,
      registradoPor: usuario.nombre,
      supervisorId: supervisor.id,
      plantillaId: plantilla.id,
      categoria: plantilla.categoria,
      supervisor: supervisor.nombre,
      sector: _sectorController.text.trim().isEmpty
          ? 'Frente principal'
          : _sectorController.text.trim(),
      tema: plantilla.tema,
      objetivo: plantilla.objetivo,
      acuerdos: plantilla.acuerdos,
      asistentes: const [],
      riesgosClaves: List<String>.from(plantilla.riesgosClaves),
      referenciasNormativas: List<String>.from(plantilla.referenciasNormativas),
      fuentesApoyo: plantilla.fuentes
          .map((fuente) => '${fuente.entidad}: ${fuente.titulo}')
          .toList(),
      evidenciaPath: null,
      fotoPersonalPath: null,
      fotoRegistroFirmadoPath: null,
      fecha: fecha,
      generadaDesdePrograma: true,
      programaMensualId: programaId,
      programaMensualNombre:
          'Programa mensual ${fecha.month.toString().padLeft(2, '0')} - ${obra.nombre}',
      estado: EstadoCharla.pendiente,
    );
  }

  Future<void> _guardarCharla() async {
    final plantilla = _plantillaSeleccionada;
    final supervisor = _supervisorSeleccionado;
    final obra = PrevencionSession.instance.obraActiva;

    if (plantilla == null || supervisor == null || obra == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecciona plantilla, obra y supervisor.'),
        ),
      );
      return;
    }

    setState(() {
      _guardando = true;
    });

    try {
      final charla = _buildCharla(
        id: _repository.generarNuevoId(),
        fecha: _fechaSeleccionada,
        plantilla: plantilla,
        supervisor: supervisor,
      );
      _repository.agregarCharla(charla);

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Charla diaria cargada correctamente.')),
      );
      setState(() {});
    } finally {
      if (mounted) {
        setState(() {
          _guardando = false;
        });
      }
    }
  }

  Future<void> _cargarMesLaboral() async {
    final plantilla = _plantillaSeleccionada;
    final supervisor = _supervisorSeleccionado;
    final obra = PrevencionSession.instance.obraActiva;

    if (plantilla == null || supervisor == null || obra == null) {
      return;
    }

    final inicio = DateTime(_fechaSeleccionada.year, _fechaSeleccionada.month);
    final fin = DateTime(_fechaSeleccionada.year, _fechaSeleccionada.month + 1);
    final fechas = <DateTime>[];

    for (var fecha = inicio;
        fecha.isBefore(fin);
        fecha = fecha.add(const Duration(days: 1))) {
      if (fecha.weekday <= DateTime.friday) {
        fechas.add(fecha);
      }
      if (fechas.length == 20) {
        break;
      }
    }

    final ids = _repository.generarNuevosIds(fechas.length);
    final charlas = <CharlaSeguridad>[];
    for (var index = 0; index < fechas.length; index++) {
      charlas.add(
        _buildCharla(
          id: ids[index],
          fecha: fechas[index],
          plantilla: plantilla,
          supervisor: supervisor,
        ),
      );
    }

    _repository.agregarCharlas(charlas);
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Se cargaron ${charlas.length} charlas del mes.')),
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final session = PrevencionSession.instance;
    final usuario = session.usuarioActivo;
    final obra = session.obraActiva;

    if (usuario == null || usuario.rol == RolPrevencion.supervisor) {
      return const Scaffold(
        body: Center(
          child: Text(
              'Solo el Administrador o Prevencionista puede cargar charlas.'),
        ),
      );
    }

    if (obra == null) {
      return const Scaffold(
        body: Center(child: Text('Selecciona una obra para cargar charlas.')),
      );
    }

    final supervisores = session.obtenerSupervisoresDeObra(obra.id);
    final cargadasMes = _repository.contarCharlasDelMes(
      obraId: obra.id,
      mes: _fechaSeleccionada.month,
      anio: _fechaSeleccionada.year,
    );
    final faltantes = (20 - cargadasMes).clamp(0, 20);
    final cumple = faltantes == 0;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F4F7),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        title: const Text('Cargar Charlas Diarias'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Programa mensual - ${obra.nombre}',
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1F1F1F),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Carga las charlas que el supervisor ejecutará en terreno. Cada obra debe completar al menos 20 charlas mensuales.',
              style: TextStyle(
                  fontSize: 15, color: Color(0xFF6B6B6B), height: 1.4),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color:
                    cumple ? const Color(0xFFEAF7EF) : const Color(0xFFFFF4E6),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: cumple
                      ? const Color(0xFFB9E3C7)
                      : const Color(0xFFFFD7A3),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    cumple
                        ? Icons.verified_outlined
                        : Icons.warning_amber_rounded,
                    color: cumple
                        ? const Color(0xFF2E9E62)
                        : const Color(0xFFE67E22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      cumple
                          ? 'Mes cumplido: $cargadasMes/20 charlas cargadas.'
                          : 'Mes incompleto: $cargadasMes/20 charlas cargadas. Faltan $faltantes.',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            DropdownButtonFormField<PlantillaCharlaSeguridad>(
              initialValue: _plantillaSeleccionada,
              decoration: const InputDecoration(
                labelText: 'Charla del catálogo',
                filled: true,
                fillColor: Colors.white,
              ),
              items: _catalogo.todas
                  .map(
                    (plantilla) => DropdownMenuItem(
                      value: plantilla,
                      child: Text(plantilla.tema),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                setState(() {
                  _plantillaSeleccionada = value;
                });
              },
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<UsuarioPrevencion>(
              initialValue: _supervisorSeleccionado,
              decoration: const InputDecoration(
                labelText: 'Supervisor que ejecutará',
                filled: true,
                fillColor: Colors.white,
              ),
              items: supervisores
                  .map(
                    (supervisor) => DropdownMenuItem(
                      value: supervisor,
                      child: Text(supervisor.nombre),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                setState(() {
                  _supervisorSeleccionado = value;
                });
              },
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _sectorController,
              decoration: const InputDecoration(
                labelText: 'Sector o frente',
                filled: true,
                fillColor: Colors.white,
              ),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: _seleccionarFecha,
              icon: const Icon(Icons.calendar_month_outlined),
              label: Text('Fecha: ${_dateFormat.format(_fechaSeleccionada)}'),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: _guardando ? null : _guardarCharla,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF8E44AD),
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 50),
              ),
              icon: const Icon(Icons.add_task_outlined),
              label: const Text('Cargar charla diaria'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _cargarMesLaboral,
              icon: const Icon(Icons.event_available_outlined),
              label: const Text('Cargar 20 días hábiles del mes'),
            ),
          ],
        ),
      ),
    );
  }
}
