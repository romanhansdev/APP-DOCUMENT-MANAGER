class PartidaModel {
  const PartidaModel({
    required this.id,
    required this.nombre,
    required this.fechaInicio,
    required this.fechaTermino,
    required this.proyectoId,
  });

  final int id;
  final String nombre;
  final DateTime fechaInicio;
  final DateTime fechaTermino;
  final int proyectoId;

  int get duracionDias => fechaTermino.difference(fechaInicio).inDays + 1;

  bool get plazoVencido {
    final finDelDia = DateTime(
      fechaTermino.year,
      fechaTermino.month,
      fechaTermino.day,
      23,
      59,
      59,
    );
    return DateTime.now().isAfter(finDelDia);
  }

  factory PartidaModel.fromJson(Map<String, dynamic> json) {
    return PartidaModel(
      id: (json['id'] as num).toInt(),
      nombre: json['nombre'].toString(),
      fechaInicio: DateTime.parse(
        (json['fechaInicio'] ?? json['fecha_inicio']).toString(),
      ),
      fechaTermino: DateTime.parse(
        (json['fechaTermino'] ?? json['fecha_termino']).toString(),
      ),
      proyectoId: (json['proyectoId'] ?? json['proyecto_id'] as num).toInt(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nombre': nombre,
      'fechaInicio': fechaInicio.toIso8601String().split('T').first,
      'fechaTermino': fechaTermino.toIso8601String().split('T').first,
      'proyectoId': proyectoId,
    };
  }
}
