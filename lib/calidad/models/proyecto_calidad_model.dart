class ProyectoCalidadModel {
  const ProyectoCalidadModel({
    required this.id,
    required this.nombre,
    this.descripcion,
    this.fechaInicio,
    this.fechaEntrega,
  });

  final String id;
  final String nombre;
  final String? descripcion;
  final DateTime? fechaInicio;
  final DateTime? fechaEntrega;

  ProyectoCalidadModel copyWith({
    String? id,
    String? nombre,
    String? descripcion,
    DateTime? fechaInicio,
    DateTime? fechaEntrega,
  }) {
    return ProyectoCalidadModel(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      descripcion: descripcion ?? this.descripcion,
      fechaInicio: fechaInicio ?? this.fechaInicio,
      fechaEntrega: fechaEntrega ?? this.fechaEntrega,
    );
  }
}
