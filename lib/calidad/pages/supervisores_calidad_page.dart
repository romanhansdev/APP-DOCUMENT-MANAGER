import 'package:flutter/material.dart';

import '../../data/app_session.dart';
import '../../data/empresas_repository.dart';
import '../models/calidad_usuario_model.dart';
import '../repositories/proyectos_calidad_repository.dart';
import '../repositories/usuarios_calidad_repository.dart';

class SupervisoresCalidadPage extends StatefulWidget {
  const SupervisoresCalidadPage({super.key});

  @override
  State<SupervisoresCalidadPage> createState() =>
      _SupervisoresCalidadPageState();
}

class _SupervisoresCalidadPageState extends State<SupervisoresCalidadPage> {
  final UsuariosCalidadRepository _usuarios =
      UsuariosCalidadRepository.instance;
  final ProyectosCalidadRepository _proyectos =
      ProyectosCalidadRepository.instance;

  @override
  void initState() {
    super.initState();
    _usuarios.addListener(_refrescar);
    _proyectos.addListener(_refrescar);
  }

  @override
  void dispose() {
    _usuarios.removeListener(_refrescar);
    _proyectos.removeListener(_refrescar);
    super.dispose();
  }

  void _refrescar() {
    if (mounted) setState(() {});
  }

  Future<void> _crearSupervisor() async {
    final empresa = AppSession.instance.empresaActiva ??
        EmpresasRepository.instance.obtenerPorId('empresa-demo-001');
    if (empresa == null) return;

    final formKey = GlobalKey<FormState>();
    final nombreController = TextEditingController();
    final emailController = TextEditingController();
    final telefonoController = TextEditingController();
    final cargoController = TextEditingController(text: 'Supervisor de obra');
    final pinController = TextEditingController(text: '2468');
    final passwordController = TextEditingController(text: 'demo1234');
    final proyectosSeleccionados = <String>{};

    final supervisor = await showDialog<UsuarioCalidad>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Crear supervisor'),
          content: Form(
            key: formKey,
            child: SizedBox(
              width: 520,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nombreController,
                      decoration: const InputDecoration(
                        labelText: 'Nombre completo',
                        hintText: 'Ej: Mauricio Díaz',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (value) {
                        if (emailController.text.trim().isNotEmpty) return;
                        setDialogState(() {
                          emailController.text = _usuarios.sugerirEmail(
                            nombre: value,
                            dominio: empresa.dominio,
                          );
                        });
                      },
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Ingresa el nombre del supervisor.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Correo de acceso',
                        hintText: 'supervisor@empresa.cl',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final correo = value?.trim() ?? '';
                        if (!correo.contains('@') || !correo.contains('.')) {
                          return 'Ingresa un correo válido.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: telefonoController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Teléfono',
                        hintText: '+56 9 1234 5678',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: cargoController,
                      decoration: const InputDecoration(
                        labelText: 'Cargo',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: pinController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'PIN módulo',
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) {
                              if ((value ?? '').trim().length < 4) {
                                return 'Mínimo 4 dígitos.';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: passwordController,
                            decoration: const InputDecoration(
                              labelText: 'Clave global',
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) {
                              if ((value ?? '').trim().length < 6) {
                                return 'Mínimo 6 caracteres.';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Proyectos asignados',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ..._proyectos.todos.map(
                      (proyecto) => CheckboxListTile(
                        value: proyectosSeleccionados.contains(proyecto.id),
                        contentPadding: EdgeInsets.zero,
                        title: Text(proyecto.nombre),
                        subtitle: Text(proyecto.descripcion ?? 'Sin detalle'),
                        onChanged: (value) {
                          setDialogState(() {
                            if (value == true) {
                              proyectosSeleccionados.add(proyecto.id);
                            } else {
                              proyectosSeleccionados.remove(proyecto.id);
                            }
                          });
                        },
                      ),
                    ),
                  ],
                ),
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
                if (formKey.currentState?.validate() != true) return;
                final creado = _usuarios.crearSupervisor(
                  nombre: nombreController.text,
                  email: emailController.text,
                  telefono: telefonoController.text,
                  cargo: cargoController.text,
                  pin: pinController.text,
                  password: passwordController.text,
                  empresaId: empresa.id,
                  proyectoIds: proyectosSeleccionados.toList(),
                );
                Navigator.pop(context, creado);
              },
              child: const Text('Crear supervisor'),
            ),
          ],
        ),
      ),
    );

    if (!mounted || supervisor == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${supervisor.nombre} creado con acceso propio.'),
      ),
    );
  }

  Future<void> _editarProyectos(UsuarioCalidad supervisor) async {
    final seleccionados = supervisor.proyectoIds.toSet();

    final guardar = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Asignar proyectos a ${supervisor.nombre}'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: _proyectos.todos
                    .map(
                      (proyecto) => CheckboxListTile(
                        value: seleccionados.contains(proyecto.id),
                        contentPadding: EdgeInsets.zero,
                        title: Text(proyecto.nombre),
                        subtitle: Text(proyecto.descripcion ?? 'Sin detalle'),
                        onChanged: (value) {
                          setDialogState(() {
                            if (value == true) {
                              seleccionados.add(proyecto.id);
                            } else {
                              seleccionados.remove(proyecto.id);
                            }
                          });
                        },
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );

    if (guardar != true) return;
    _usuarios.actualizarProyectos(
      usuarioId: supervisor.id,
      proyectoIds: seleccionados.toList(),
    );
  }

  String _proyectosAsignados(UsuarioCalidad supervisor) {
    if (supervisor.proyectoIds.isEmpty) return 'Sin proyectos asignados';
    final nombres = _proyectos.todos
        .where((proyecto) => supervisor.proyectoIds.contains(proyecto.id))
        .map((proyecto) => proyecto.nombre)
        .toList();
    return nombres.isEmpty ? 'Sin proyectos asignados' : nombres.join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final empresa = AppSession.instance.empresaActiva ??
        EmpresasRepository.instance.obtenerPorId('empresa-demo-001');
    final supervisores = empresa == null
        ? <UsuarioCalidad>[]
        : _usuarios.supervisoresPorEmpresa(empresa.id);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: AppBar(
        title: const Text('Supervisores'),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF274055),
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _crearSupervisor,
        icon: const Icon(Icons.person_add_alt_1_outlined),
        label: const Text('Crear supervisor'),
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
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Equipo de supervisión',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF22313F),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  empresa == null
                      ? 'Crea supervisores y asigna proyectos.'
                      : 'Empresa activa: ${empresa.nombre}. Cada supervisor entra con su correo y clave.',
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.45,
                    color: Color(0xFF66788A),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (supervisores.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text('Todavía no hay supervisores creados.'),
              ),
            )
          else
            ...supervisores.map(
              (supervisor) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: const Color(0xFFE1EAF2)),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: const Color(0xFFEAF3FA),
                        foregroundColor: const Color(0xFF2B5876),
                        child: Text(
                          supervisor.nombre.isEmpty
                              ? '?'
                              : supervisor.nombre.substring(0, 1),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              supervisor.nombre,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF22313F),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              supervisor.email,
                              style: const TextStyle(
                                color: Color(0xFF66788A),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _proyectosAsignados(supervisor),
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF4C6578),
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => _editarProyectos(supervisor),
                        icon: const Icon(Icons.assignment_ind_outlined),
                        label: const Text('Proyectos'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
