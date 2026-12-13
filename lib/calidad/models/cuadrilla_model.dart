/// Cuadrilla (equipo) de trabajadores de una obra. Se sincroniza como `calidad/cuadrillas`.
class MiembroCuadrilla {
  const MiembroCuadrilla({required this.trabajadorId, required this.nombre});
  final String trabajadorId;
  final String nombre;

  Map<String, dynamic> aJson() =>
      {'trabajadorId': trabajadorId, 'nombre': nombre};

  static MiembroCuadrilla? desdeJson(Object? j) {
    if (j is! Map) return null;
    final id = (j['trabajadorId'] ?? '').toString();
    if (id.isEmpty) return null;
    return MiembroCuadrilla(
        trabajadorId: id, nombre: (j['nombre'] ?? '').toString());
  }
}

class Cuadrilla {
  const Cuadrilla({
    required this.id,
    required this.proyectoId,
    required this.nombre,
    required this.fechaCreacion,
    this.miembros = const [],
    this.activa = true,
  });

  final String id;
  final String proyectoId;
  final String nombre;
  final List<MiembroCuadrilla> miembros;
  final bool activa;
  final DateTime fechaCreacion;

  bool incluye(String trabajadorId) =>
      miembros.any((m) => m.trabajadorId == trabajadorId);

  Cuadrilla copyWith(
          {String? nombre, List<MiembroCuadrilla>? miembros, bool? activa}) =>
      Cuadrilla(
        id: id,
        proyectoId: proyectoId,
        nombre: nombre ?? this.nombre,
        miembros: miembros ?? this.miembros,
        activa: activa ?? this.activa,
        fechaCreacion: fechaCreacion,
      );
}
