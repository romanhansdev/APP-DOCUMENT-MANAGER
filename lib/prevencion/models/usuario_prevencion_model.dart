enum RolPrevencion {
  jefePrevencion,
  prevencionista,
  supervisor,
}

extension RolPrevencionX on RolPrevencion {
  String get etiqueta {
    switch (this) {
      case RolPrevencion.jefePrevencion:
        return 'Jefe de prevención';
      case RolPrevencion.prevencionista:
        return 'Prevencionista';
      case RolPrevencion.supervisor:
        return 'Supervisor';
    }
  }

  String get descripcionAcceso {
    switch (this) {
      case RolPrevencion.jefePrevencion:
        return 'Administra prevencionistas, monitorea obras y define el frente operativo.';
      case RolPrevencion.prevencionista:
        return 'Gestiona la operación preventiva en obra y crea supervisores asociados.';
      case RolPrevencion.supervisor:
        return 'Registra información operativa en terreno según la obra asignada.';
    }
  }

  RolPrevencion? get rolCreable {
    switch (this) {
      case RolPrevencion.jefePrevencion:
        return RolPrevencion.prevencionista;
      case RolPrevencion.prevencionista:
        return RolPrevencion.supervisor;
      case RolPrevencion.supervisor:
        return null;
    }
  }

  bool get puedeCrearUsuarios => rolCreable != null;
}

class UsuarioPrevencion {
  final String id;
  final String nombre;
  final String username;
  final String pin;
  final RolPrevencion rol;
  final List<String> obraIds;
  final String? creadoPorId;
  final bool activo;

  UsuarioPrevencion({
    required this.id,
    required this.nombre,
    required this.username,
    required this.pin,
    required this.rol,
    required this.obraIds,
    this.creadoPorId,
    this.activo = true,
  });

  String get obraPrincipalId => obraIds.isEmpty ? '' : obraIds.first;

  UsuarioPrevencion copyWith({
    String? id,
    String? nombre,
    String? username,
    String? pin,
    RolPrevencion? rol,
    List<String>? obraIds,
    String? creadoPorId,
    bool? activo,
  }) {
    return UsuarioPrevencion(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      username: username ?? this.username,
      pin: pin ?? this.pin,
      rol: rol ?? this.rol,
      obraIds: obraIds ?? this.obraIds,
      creadoPorId: creadoPorId ?? this.creadoPorId,
      activo: activo ?? this.activo,
    );
  }
}
