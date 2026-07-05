class ResumenAvanceModel {
  const ResumenAvanceModel({
    required this.partidaId,
    required this.nombre,
    required this.fechaInicio,
    required this.fechaTermino,
    required this.porcentaje,
  });

  final int partidaId;
  final String nombre;
  final DateTime fechaInicio;
  final DateTime fechaTermino;
  final int porcentaje;

  factory ResumenAvanceModel.fromJson(Map<String, dynamic> json) {
    return ResumenAvanceModel(
      partidaId: (json['partidaId'] ?? json['partida_id'] as num).toInt(),
      nombre: json['nombre'].toString(),
      fechaInicio: DateTime.parse(
        (json['fechaInicio'] ?? json['fecha_inicio']).toString(),
      ),
      fechaTermino: DateTime.parse(
        (json['fechaTermino'] ?? json['fecha_termino']).toString(),
      ),
      porcentaje: (json['porcentaje'] as num).round(),
    );
  }
}
