class EtapaProyectoCalidadModel {
  const EtapaProyectoCalidadModel({
    required this.id,
    required this.nombre,
    this.descripcion,
  });

  final String id;
  final String nombre;
  final String? descripcion;

  EtapaProyectoCalidadModel copyWith({
    String? id,
    String? nombre,
    String? descripcion,
  }) {
    return EtapaProyectoCalidadModel(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      descripcion: descripcion ?? this.descripcion,
    );
  }
}

class ProyectoCalidadModel {
  const ProyectoCalidadModel({
    required this.id,
    required this.nombre,
    this.etapas = const [],
    this.descripcion,
    this.fechaInicio,
    this.fechaEntrega,
  });

  final String id;
  final String nombre;
  final List<EtapaProyectoCalidadModel> etapas;
  final String? descripcion;
  final DateTime? fechaInicio;
  final DateTime? fechaEntrega;

  ProyectoCalidadModel copyWith({
    String? id,
    String? nombre,
    List<EtapaProyectoCalidadModel>? etapas,
    String? descripcion,
    DateTime? fechaInicio,
    DateTime? fechaEntrega,
  }) {
    return ProyectoCalidadModel(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      etapas: etapas ?? this.etapas,
      descripcion: descripcion ?? this.descripcion,
      fechaInicio: fechaInicio ?? this.fechaInicio,
      fechaEntrega: fechaEntrega ?? this.fechaEntrega,
    );
  }
}
