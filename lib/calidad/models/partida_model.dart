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
}
