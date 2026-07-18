enum RolPrevencion {
  jefePrevencion,
  prevencionista,
  supervisor,
}

extension RolPrevencionX on RolPrevencion {
  String get etiqueta {
    switch (this) {
      case RolPrevencion.jefePrevencion:
        return 'Administrador';
      case RolPrevencion.prevencionista:
        return 'Prevencionista';
      case RolPrevencion.supervisor:
        return 'Supervisor';
    }
  }

  String get descripcionAcceso {
    switch (this) {
      case RolPrevencion.jefePrevencion:
        return 'Administra usuarios, monitorea obras y define el frente operativo.';
      case RolPrevencion.prevencionista:
        return 'Gestiona charlas, riesgos y seguimiento preventivo por obra.';
      case RolPrevencion.supervisor:
        return 'Registra información operativa en terreno según la obra asignada.';
    }
  }

  List<RolPrevencion> get rolesCreables {
    switch (this) {
      case RolPrevencion.jefePrevencion:
        return const [
          RolPrevencion.jefePrevencion,
          RolPrevencion.prevencionista,
          RolPrevencion.supervisor,
        ];
      case RolPrevencion.prevencionista:
        return const [];
      case RolPrevencion.supervisor:
        return const [];
    }
  }

  bool get puedeCrearUsuarios => rolesCreables.isNotEmpty;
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
