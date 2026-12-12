class EquipoProduccion {
  const EquipoProduccion({
    required this.id,
    required this.nombre,
    required this.trabajadorIds,
    this.obra,
  });

  final String id;
  final String nombre;
  final List<String> trabajadorIds;
  final String? obra;

  Map<String, dynamic> toJson() => {
        'id': id,
        'nombre': nombre,
        'trabajadorIds': trabajadorIds,
        'obra': obra,
      };

  factory EquipoProduccion.fromJson(Map<String, dynamic> json) {
    return EquipoProduccion(
      id: (json['id'] ?? '').toString(),
      nombre: (json['nombre'] ?? '').toString(),
      trabajadorIds: ((json['trabajadorIds'] as List?) ?? const [])
          .map((id) => id.toString())
          .toList(),
      obra: json['obra']?.toString(),
    );
  }
}
