import 'package:flutter/material.dart';

import '../data/ast_data.dart';
import '../data/prevencion_session.dart';
import '../models/ast_model.dart';

/// Formulario básico para crear un nuevo AST en memoria.
class NuevoAstPage extends StatefulWidget {
  const NuevoAstPage({super.key});

  @override
  State<NuevoAstPage> createState() => _NuevoAstPageState();
}

class _NuevoAstPageState extends State<NuevoAstPage> {
  final _formKey = GlobalKey<FormState>();
  final _nombreTareaController = TextEditingController();
  final _descripcionController = TextEditingController();
  final _riesgosController = TextEditingController();
  final _medidasController = TextEditingController();
  final _responsableController = TextEditingController();
  String? _responsableMedidasSeleccionado;

  late final String _idGenerado;
  DateTime _fechaSeleccionada = DateTime.now();
  EstadoAst _estadoSeleccionado = EstadoAst.pendiente;

  @override
  void initState() {
    super.initState();
    _idGenerado = AstRepository.instance.generarNuevoId();
    final usuario = PrevencionSession.instance.usuarioActivo;
    if (usuario != null) {
      _responsableController.text = usuario.nombre;
      _responsableMedidasSeleccionado = usuario.nombre;
    }
  }

  @override
  void dispose() {
    _nombreTareaController.dispose();
    _descripcionController.dispose();
    _riesgosController.dispose();
    _medidasController.dispose();
    _responsableController.dispose();
    super.dispose();
  }

  List<String> _responsablesDisponibles() {
    final session = PrevencionSession.instance;
    final obraId = session.obraActivaId;
    final usuario = session.usuarioActivo;
    final nombres = <String>{};

    if (usuario != null) {
      nombres.add(usuario.nombre);
    }

    if (obraId != null) {
      final prevencionista = session.obtenerPrevencionistaDeObra(obraId);
      if (prevencionista != null) {
        nombres.add(prevencionista.nombre);
      }

      for (final supervisor in session.obtenerSupervisoresDeObra(obraId)) {
        nombres.add(supervisor.nombre);
      }
    }

    final lista = nombres.toList()..sort();
    return lista;
  }

  Future<void> _seleccionarFecha() async {
    final fecha = await showDatePicker(
      context: context,
      initialDate: _fechaSeleccionada,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );

    if (fecha == null) {
      return;
    }

    setState(() {
      _fechaSeleccionada = fecha;
    });
  }

  void _guardar() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final session = PrevencionSession.instance;
    final obra = session.obraActiva;
    final usuario = session.usuarioActivo;

    if (obra == null || usuario == null) {
      return;
    }

    final registro = AstRegistro(
      id: _idGenerado,
      obraId: obra.id,
      obraNombre: obra.nombre,
      nombreTarea: _nombreTareaController.text.trim(),
      descripcion: _descripcionController.text.trim(),
      riesgosIdentificados: _riesgosController.text.trim(),
      medidasControl: _medidasController.text.trim(),
      responsable: _responsableController.text.trim(),
      responsableMedidasSeguridad: _responsableMedidasSeleccionado,
      fecha: _fechaSeleccionada,
      estado: _estadoSeleccionado,
      registradoPor: usuario.nombre,
    );

    Navigator.pop(context, registro);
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
        borderSide: const BorderSide(color: Color(0xFF2D6A4F), width: 1.4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final obra = PrevencionSession.instance.obraActiva;
    final responsablesDisponibles = _responsablesDisponibles();

    return Scaffold(
      backgroundColor: const Color(0xFFF6F4F7),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        title: const Text('Nuevo AST'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                'Registrar AST',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1F1F1F),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Completa el análisis antes de iniciar la tarea para dejar trazabilidad del riesgo y sus controles.',
                style: TextStyle(
                  fontSize: 15,
                  color: Color(0xFF6B6B6B),
                  height: 1.4,
                ),
              ),
              if (obra != null) ...[
                const SizedBox(height: 16),
                _ObraAstCard(texto: 'Obra activa: ${obra.nombre}'),
              ],
              const SizedBox(height: 20),
              TextFormField(
                controller: _nombreTareaController,
                decoration: _inputDecoration(
                  label: 'Nombre de la tarea',
                  hint: 'Ej: Trabajo en borde de losa',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Ingresa el nombre de la tarea.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _descripcionController,
                minLines: 3,
                maxLines: 4,
                decoration: _inputDecoration(
                  label: 'Descripción',
                  hint: 'Describe cómo se ejecutará la actividad.',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Ingresa la descripción.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _riesgosController,
                minLines: 3,
                maxLines: 5,
                decoration: _inputDecoration(
                  label: 'Riesgos identificados',
                  hint:
                      'Ej: caída de altura, golpeado por objeto, atrapamiento.',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Ingresa los riesgos identificados.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _medidasController,
                minLines: 3,
                maxLines: 5,
                decoration: _inputDecoration(
                  label: 'Medidas de control',
                  hint:
                      'Detalla las acciones preventivas que se deben aplicar.',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Ingresa las medidas de control.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _responsableController,
                decoration: _inputDecoration(
                  label: 'Responsable del AST',
                  hint: 'Nombre de quien registra o lidera el análisis',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Ingresa el responsable del AST.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _responsableMedidasSeleccionado,
                decoration: _inputDecoration(
                  label: 'Responsable de ejecutar medidas de seguridad',
                ),
                items: responsablesDisponibles
                    .map(
                      (responsable) => DropdownMenuItem(
                        value: responsable,
                        child: Text(responsable),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value == null) {
                    return;
                  }
                  setState(() {
                    _responsableMedidasSeleccionado = value;
                  });
                },
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Selecciona quién llevará a cabo las medidas.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              InkWell(
                onTap: _seleccionarFecha,
                borderRadius: BorderRadius.circular(14),
                child: InputDecorator(
                  decoration: _inputDecoration(label: 'Fecha'),
                  child: Text(
                    '${_fechaSeleccionada.day.toString().padLeft(2, '0')}/'
                    '${_fechaSeleccionada.month.toString().padLeft(2, '0')}/'
                    '${_fechaSeleccionada.year}',
                  ),
                ),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<EstadoAst>(
                initialValue: _estadoSeleccionado,
                decoration: _inputDecoration(label: 'Estado'),
                items: EstadoAst.values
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
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _guardar,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2D6A4F),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.save_outlined),
                label: const Text('Guardar AST'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ObraAstCard extends StatelessWidget {
  const _ObraAstCard({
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
