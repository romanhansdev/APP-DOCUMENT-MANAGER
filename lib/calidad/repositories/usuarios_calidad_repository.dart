import '../models/calidad_usuario_model.dart';

class UsuariosCalidadRepository {
  UsuariosCalidadRepository._internal();

  static final UsuariosCalidadRepository instance =
      UsuariosCalidadRepository._internal();

  final List<UsuarioCalidad> _usuarios = const [
    UsuarioCalidad(
      id: 'cal-admin-001',
      nombre: 'Camila Torres',
      username: 'ctorres',
      pin: '1234',
      rol: RolCalidad.administrador,
    ),
    UsuarioCalidad(
      id: 'cal-sup-001',
      nombre: 'Mauricio Díaz',
      username: 'mdiaz',
      pin: '4321',
      rol: RolCalidad.supervisor,
    ),
  ];

  List<UsuarioCalidad> get todos => List.unmodifiable(_usuarios);

  UsuarioCalidad get usuarioDemoPrincipal => _usuarios.last;
}
