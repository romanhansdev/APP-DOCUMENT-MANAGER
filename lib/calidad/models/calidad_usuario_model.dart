enum RolCalidad {
  administrador,
  supervisor,
}

extension RolCalidadX on RolCalidad {
  String get etiqueta {
    switch (this) {
      case RolCalidad.administrador:
        return 'Administrador de calidad';
      case RolCalidad.supervisor:
        return 'Supervisor';
    }
  }
}

class UsuarioCalidad {
  const UsuarioCalidad({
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
  final RolCalidad rol;
  final bool activo;
}
