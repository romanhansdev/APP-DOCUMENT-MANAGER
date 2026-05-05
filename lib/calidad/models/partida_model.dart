class PartidaCalidadModel {
  const PartidaCalidadModel({
    required this.id,
    required this.codigo,
    required this.nombre,
    required this.descripcion,
    this.activa = true,
  });

  final String id;
  final String codigo;
  final String nombre;
  final String descripcion;
  final bool activa;

  PartidaCalidadModel copyWith({
    String? id,
    String? codigo,
    String? nombre,
    String? descripcion,
    bool? activa,
  }) {
    return PartidaCalidadModel(
      id: id ?? this.id,
      codigo: codigo ?? this.codigo,
      nombre: nombre ?? this.nombre,
      descripcion: descripcion ?? this.descripcion,
      activa: activa ?? this.activa,
    );
  }
}
