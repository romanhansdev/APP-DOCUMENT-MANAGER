import 'package:document_manager/core/config/demo_credenciales.dart';
import 'package:flutter/foundation.dart';

enum RolRrhh {
  administrador,
  supervisorObra,
}

extension RolRrhhX on RolRrhh {
  String get etiqueta {
    switch (this) {
      case RolRrhh.administrador:
        return 'Administrador RR.HH.';
      case RolRrhh.supervisorObra:
        return 'Supervisor de obra';
    }
  }
}

class UsuarioRrhh {
  const UsuarioRrhh({
    required this.id,
    required this.nombre,
    required this.username,
    required this.pin,
    required this.rol,
    this.activo = true,
  });

  final String id;
  final String nombre;
  final String username;
  final String pin;
  final RolRrhh rol;
  final bool activo;
}

class RrhhSession extends ChangeNotifier {
  RrhhSession._internal();

  static final RrhhSession instance = RrhhSession._internal();

  final List<UsuarioRrhh> _usuarios = const [
    UsuarioRrhh(
      id: 'rrhh-admin-001',
      nombre: 'Paula Rojas',
      username: 'projas',
      pin: kDemoPin,
      rol: RolRrhh.administrador,
    ),
    UsuarioRrhh(
      id: 'rrhh-sup-001',
      nombre: 'Nicolas Vera',
      username: 'nvera',
      pin: kDemoPin,
      rol: RolRrhh.supervisorObra,
    ),
  ];

  UsuarioRrhh? _usuarioActivo;

  List<UsuarioRrhh> get usuariosDemo => List.unmodifiable(_usuarios);

  UsuarioRrhh? get usuarioActivo => _usuarioActivo;

  bool get tieneSesion => _usuarioActivo != null;

  bool get esAdministrador => _usuarioActivo?.rol == RolRrhh.administrador;

  bool get esSupervisorObra => _usuarioActivo?.rol == RolRrhh.supervisorObra;

  String? iniciarSesion({
    required String username,
    required String pin,
  }) {
    final usuarioNormalizado = username.trim().toLowerCase();
    final clave = pin.trim();

    if (usuarioNormalizado.isEmpty) {
      return 'Ingresa el usuario de RR.HH.';
    }
    if (clave.isEmpty) {
      return 'Ingresa el pin de acceso.';
    }

    final usuario = _usuarios.cast<UsuarioRrhh?>().firstWhere(
          (item) =>
              item != null &&
              item.activo &&
              item.username.toLowerCase() == usuarioNormalizado &&
              claveCoincide(item.pin, clave),
          orElse: () => null,
        );

    if (usuario == null) {
      return 'Usuario o pin inválido para RR.HH.';
    }

    _usuarioActivo = usuario;
    notifyListeners();
    return null;
  }

  void seleccionarUsuario(UsuarioRrhh usuario) {
    _usuarioActivo = usuario;
    notifyListeners();
  }

  void cerrarSesion() {
    _usuarioActivo = null;
    notifyListeners();
  }
}
