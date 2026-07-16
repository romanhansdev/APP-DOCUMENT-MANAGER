import 'package:flutter/foundation.dart';

import '../calidad/models/calidad_usuario_model.dart';
import '../calidad/repositories/usuarios_calidad_repository.dart';
import '../models/empresa_model.dart';
import 'empresas_repository.dart';

class AppSession extends ChangeNotifier {
  AppSession._internal();

  static final AppSession instance = AppSession._internal();

  final UsuariosCalidadRepository _usuariosCalidad =
      UsuariosCalidadRepository.instance;
  final EmpresasRepository _empresas = EmpresasRepository.instance;

  UsuarioCalidad? _usuarioCalidad;
  EmpresaModel? _empresaActiva;

  UsuarioCalidad? get usuarioCalidad => _usuarioCalidad;

  EmpresaModel? get empresaActiva => _empresaActiva;

  bool get tieneSesion => _usuarioCalidad != null;

  bool get esAdministradorEmpresa =>
      _usuarioCalidad?.rol == RolCalidad.administrador;

  String? iniciarSesion({
    required String email,
    required String password,
  }) {
    final correo = email.trim().toLowerCase();
    final clave = password.trim();

    if (correo.isEmpty) {
      return 'Ingresa tu correo.';
    }
    if (clave.isEmpty) {
      return 'Ingresa tu clave.';
    }

    final usuario = _usuariosCalidad.autenticarPorCorreo(
      email: correo,
      password: clave,
    );

    if (usuario == null) {
      return 'Correo o clave inválidos.';
    }

    final empresa = _empresas.obtenerPorId(usuario.empresaId);
    if (empresa == null || !empresa.activa) {
      return 'La empresa asociada no está activa.';
    }

    _usuarioCalidad = usuario;
    _empresaActiva = empresa;
    notifyListeners();
    return null;
  }

  void sincronizarUsuarioCalidad(UsuarioCalidad usuario) {
    _usuarioCalidad = usuario;
    _empresaActiva = _empresas.obtenerPorId(usuario.empresaId);
    notifyListeners();
  }

  void cerrarSesion() {
    _usuarioCalidad = null;
    _empresaActiva = null;
    notifyListeners();
  }
}
