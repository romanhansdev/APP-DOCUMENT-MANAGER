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
    required this.email,
    required this.password,
    required this.empresaId,
    required this.pin,
    required this.rol,
    this.telefono,
    this.cargo,
    this.proyectoIds = const [],
    this.activo = true,
  });

  final String id;
  final String nombre;
  final String username;
  final String email;
  final String password;
  final String empresaId;
  final String pin;
  final RolCalidad rol;
  final String? telefono;
  final String? cargo;
  final List<String> proyectoIds;
  final bool activo;

  UsuarioCalidad copyWith({
    String? id,
    String? nombre,
    String? username,
    String? email,
    String? password,
    String? empresaId,
    String? pin,
    RolCalidad? rol,
    String? telefono,
    String? cargo,
    List<String>? proyectoIds,
    bool? activo,
  }) {
    return UsuarioCalidad(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      username: username ?? this.username,
      email: email ?? this.email,
      password: password ?? this.password,
      empresaId: empresaId ?? this.empresaId,
      pin: pin ?? this.pin,
      rol: rol ?? this.rol,
      telefono: telefono ?? this.telefono,
      cargo: cargo ?? this.cargo,
      proyectoIds: proyectoIds ?? this.proyectoIds,
      activo: activo ?? this.activo,
    );
  }
}
