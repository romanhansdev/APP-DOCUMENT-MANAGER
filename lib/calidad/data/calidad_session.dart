import 'package:flutter/foundation.dart';

import '../models/calidad_usuario_model.dart';
import '../repositories/usuarios_calidad_repository.dart';

class CalidadSession extends ChangeNotifier {
  CalidadSession._internal();

  static final CalidadSession instance = CalidadSession._internal();

  final UsuariosCalidadRepository _usuariosRepository =
      UsuariosCalidadRepository.instance;

  UsuarioCalidad? _usuarioActivo;

  List<UsuarioCalidad> get usuariosDemo =>
      List<UsuarioCalidad>.unmodifiable(_usuariosRepository.todos);

  UsuarioCalidad? get usuarioActivo => _usuarioActivo;

  bool get tieneSesion => _usuarioActivo != null;

  bool get esAdministrador => _usuarioActivo?.rol == RolCalidad.administrador;

  bool get esSupervisor => _usuarioActivo?.rol == RolCalidad.supervisor;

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

    final usuario =
        _usuariosRepository.todos.cast<UsuarioCalidad?>().firstWhere(
              (item) =>
                  item != null &&
                  item.activo &&
                  item.username.toLowerCase() == usuarioNormalizado &&
                  item.pin == clave,
              orElse: () => null,
            );

    if (usuario == null) {
      return 'Usuario o pin inválido para el módulo de Calidad.';
    }

    _usuarioActivo = usuario;
    notifyListeners();
    return null;
  }

  void seleccionarUsuario(UsuarioCalidad usuario) {
    _usuarioActivo = usuario;
    notifyListeners();
  }

  void cerrarSesion() {
    _usuarioActivo = null;
    notifyListeners();
  }
}
