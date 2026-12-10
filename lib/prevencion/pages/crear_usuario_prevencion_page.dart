import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/prevencion_session.dart';
import '../models/obra_prevencion_model.dart';
import '../models/usuario_prevencion_model.dart';

class CrearUsuarioPrevencionPage extends StatefulWidget {
  const CrearUsuarioPrevencionPage({super.key});

  @override
  State<CrearUsuarioPrevencionPage> createState() =>
      _CrearUsuarioPrevencionPageState();
}

class _CrearUsuarioPrevencionPageState
    extends State<CrearUsuarioPrevencionPage> {
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _usernameController = TextEditingController();
  final _pinController = TextEditingController();

  late final PrevencionSession _session;
  late final List<ObraPrevencion> _obrasDisponibles;
  late final List<RolPrevencion> _rolesDisponibles;
  RolPrevencion? _rolObjetivo;
  final Set<String> _obrasSeleccionadas = <String>{};

  void _seleccionarRol(RolPrevencion rol) {
    setState(() {
      _rolObjetivo = rol;
      if (rol == RolPrevencion.supervisor && _obrasSeleccionadas.length > 1) {
        final primeraObra = _obrasSeleccionadas.first;
        _obrasSeleccionadas
          ..clear()
          ..add(primeraObra);
      }
    });
  }

  void _seleccionarObra(ObraPrevencion obra, bool value) {
    setState(() {
      if (_rolObjetivo == RolPrevencion.supervisor) {
        _obrasSeleccionadas
          ..clear()
          ..add(obra.id);
        return;
      }

      if (value) {
        _obrasSeleccionadas.add(obra.id);
      } else {
        _obrasSeleccionadas.remove(obra.id);
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _session = PrevencionSession.instance;
    _rolesDisponibles = _session.rolesCreablesPorUsuarioActivo;
    _rolObjetivo = _rolesDisponibles.isEmpty ? null : _rolesDisponibles.first;
    _obrasDisponibles = _session.obrasDisponiblesParaCrearUsuarios;

    final obraActiva = _session.obraActiva;
    if (obraActiva != null) {
      _obrasSeleccionadas.add(obraActiva.id);
    } else if (_obrasDisponibles.isNotEmpty) {
      _obrasSeleccionadas.add(_obrasDisponibles.first.id);
    }
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _usernameController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final rolObjetivo = _rolObjetivo;
    if (rolObjetivo == null) {
      return;
    }

    final resultado = _session.crearUsuarioPrevencion(
      nombre: _nombreController.text,
      username: _usernameController.text,
      pin: _pinController.text,
      rol: rolObjetivo,
      obraIds: _obrasSeleccionadas.toList(),
    );

    if (resultado.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(resultado.error!)),
      );
      return;
    }

    if (!mounted || resultado.usuario == null) {
      return;
    }

    Navigator.pop(context, resultado.usuario);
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
        borderSide: const BorderSide(color: Color(0xFF1B1D2E), width: 1.4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final usuarioActivo = _session.usuarioActivo;
    final rolObjetivo = _rolObjetivo;

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F9),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        title: const Text('Nuevo usuario de Prevención'),
      ),
      body: SafeArea(
        child: rolObjetivo == null || usuarioActivo == null
            ? const Center(
                child: Text('Tu perfil no puede crear usuarios.'),
              )
            : Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Text(
                      'Crear ${rolObjetivo.etiqueta.toLowerCase()}',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1B1D2E),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _descripcionCreacion(
                        creador: usuarioActivo.rol,
                        rolObjetivo: rolObjetivo,
                      ),
                      style: const TextStyle(
                        fontSize: 15,
                        color: Color(0xFF6B7084),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (_rolesDisponibles.length > 1) ...[
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0xFFE1E4EE)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Rol del nuevo usuario',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1B1D2E),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: _rolesDisponibles.map((rol) {
                                return ChoiceChip(
                                  label: Text(rol.etiqueta),
                                  selected: _rolObjetivo == rol,
                                  onSelected: (_) {
                                    _seleccionarRol(rol);
                                  },
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFE1E4EE)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Datos de acceso',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1B1D2E),
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _nombreController,
                            textCapitalization: TextCapitalization.words,
                            decoration: _inputDecoration(
                              label: 'Nombre completo',
                              hint: 'Ej: Camila Soto',
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Ingresa el nombre del usuario.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _usernameController,
                            autocorrect: false,
                            decoration: _inputDecoration(
                              label: 'Usuario',
                              hint: 'Ej: csoto',
                            ),
                            validator: (value) {
                              final texto = value?.trim() ?? '';
                              if (texto.isEmpty) {
                                return 'Ingresa un nombre de usuario.';
                              }
                              if (texto.length < 4) {
                                return 'Debe tener al menos 4 caracteres.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _pinController,
                            obscureText: true,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(4),
                            ],
                            decoration: _inputDecoration(
                              label: 'Clave corta',
                              hint: '4 dígitos',
                            ),
                            validator: (value) {
                              if (!PrevencionSession.esPinValido(
                                value?.trim() ?? '',
                              )) {
                                return 'La clave debe tener 4 dígitos.';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFE1E4EE)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Asignación de obras',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1B1D2E),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            rolObjetivo == RolPrevencion.prevencionista
                                ? 'Las obras seleccionadas quedarán reasignadas al nuevo prevencionista.'
                                : rolObjetivo == RolPrevencion.supervisor
                                    ? 'Selecciona la obra única donde este supervisor podrá operar.'
                                    : 'El administrador tendrá visibilidad sobre las obras seleccionadas.',
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF6B7084),
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: _obrasDisponibles.map((obra) {
                              final selected =
                                  _obrasSeleccionadas.contains(obra.id);
                              return FilterChip(
                                label: Text(obra.nombre),
                                selected: selected,
                                onSelected: (value) {
                                  _seleccionarObra(obra, value);
                                },
                              );
                            }).toList(),
                          ),
                          if (rolObjetivo == RolPrevencion.supervisor)
                            const Padding(
                              padding: EdgeInsets.only(top: 10),
                              child: Text(
                                'Cada supervisor queda asociado a una sola obra.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF6B7084),
                                ),
                              ),
                            ),
                          if (_obrasSeleccionadas.isEmpty)
                            const Padding(
                              padding: EdgeInsets.only(top: 10),
                              child: Text(
                                'Debes seleccionar al menos una obra.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFFD94B4B),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: _obrasSeleccionadas.isEmpty ? null : _guardar,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1B1D2E),
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: const Icon(Icons.save_outlined),
                      label: Text('Crear ${rolObjetivo.etiqueta}'),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  String _descripcionCreacion({
    required RolPrevencion creador,
    required RolPrevencion rolObjetivo,
  }) {
    if (creador == RolPrevencion.jefePrevencion) {
      return 'Este acceso quedará asociado a una o más obras según el rol definido por el administrador.';
    }

    return 'Este acceso quedará listo para registrar información operativa dentro de las obras asignadas.';
  }
}
