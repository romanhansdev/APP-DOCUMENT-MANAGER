class PlanoModel {
  const PlanoModel({
    required this.id,
    required this.proyectoId,
    required this.piso,
    required this.nombre,
    required this.imageUrl,
  });

  final int id;
  final int proyectoId;
  final int piso;
  final String nombre;
  final String imageUrl;

  factory PlanoModel.fromJson(Map<String, dynamic> json) {
    return PlanoModel(
      id: (json['id'] as num).toInt(),
      proyectoId: (json['proyectoId'] ?? json['proyecto_id'] as num).toInt(),
      piso: (json['piso'] as num).toInt(),
      nombre: (json['nombre'] ?? 'Piso ${json['piso']}').toString(),
      imageUrl: (json['imageUrl'] ?? json['image_url']).toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'proyectoId': proyectoId,
      'piso': piso,
      'nombre': nombre,
      'imageUrl': imageUrl,
    };
  }
}
