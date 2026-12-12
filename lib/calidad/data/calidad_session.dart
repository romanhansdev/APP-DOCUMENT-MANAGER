import 'package:flutter/foundation.dart';

import '../../data/app_session.dart';
import '../models/calidad_usuario_model.dart';
import '../repositories/usuarios_calidad_repository.dart';

class CalidadSession extends ChangeNotifier {
  CalidadSession._internal();

  static final CalidadSession instance = CalidadSession._internal();

  final UsuariosCalidadRepository _usuariosRepository =
      UsuariosCalidadRepository.instance;

  UsuarioCalidad? _usuarioActivo;

  List<UsuarioCalidad> get usuariosDemo {
    const idsDemo = {'cal-admin-001', 'cal-sup-001'};
    return List<UsuarioCalidad>.unmodifiable(
      _usuariosRepository.todos
          .where((usuario) => idsDemo.contains(usuario.id)),
    );
  }

  UsuarioCalidad? get usuarioActivo =>
      _usuarioActivo ?? AppSession.instance.usuarioCalidad;

  bool get tieneSesion => usuarioActivo != null;

  bool get esAdministrador => usuarioActivo?.rol == RolCalidad.administrador;

  bool get esSupervisor => usuarioActivo?.rol == RolCalidad.supervisor;

  bool get puedeCrearProyectos => esAdministrador || esSupervisor;

  void asignarProyectoAlUsuarioActivo(String proyectoId) {
    final usuario = usuarioActivo;
    if (usuario == null || usuario.proyectoIds.contains(proyectoId)) return;

    final proyectosActualizados = [...usuario.proyectoIds, proyectoId];
    _usuariosRepository.actualizarProyectos(
      usuarioId: usuario.id,
      proyectoIds: proyectosActualizados,
    );

    final usuarioActualizado = usuario.copyWith(
      proyectoIds: proyectosActualizados,
    );
    _usuarioActivo = usuarioActualizado;
    AppSession.instance.sincronizarUsuarioCalidad(usuarioActualizado);
    notifyListeners();
  }

  String? iniciarSesion({
    required String username,
    required String pin,
  }) {
    final usuarioNormalizado = username.trim().toLowerCase();
    final clave = pin.trim();

    if (usuarioNormalizado.isEmpty) {
      return 'Ingresa el usuario de Calidad.';
    }
    if (clave.isEmpty) {
      return 'Ingresa el pin de acceso.';
    }

    final usuario = _usuariosRepository.autenticarModuloCalidad(
      usuarioOEmail: usuarioNormalizado,
      pin: clave,
    );

    if (usuario == null) {
      return 'Usuario o pin inválido para el módulo de Calidad.';
    }

    _usuarioActivo = usuario;
    AppSession.instance.sincronizarUsuarioCalidad(usuario);
    notifyListeners();
    return null;
  }

  void seleccionarUsuario(UsuarioCalidad usuario) {
    _usuarioActivo = usuario;
    AppSession.instance.sincronizarUsuarioCalidad(usuario);
    notifyListeners();
  }

  void cerrarSesion() {
    _usuarioActivo = null;
    AppSession.instance.cerrarSesion();
    notifyListeners();
  }
}
