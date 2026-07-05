import 'avance_estado.dart';

class AvancePartidaModel {
  const AvancePartidaModel({
    required this.id,
    required this.departamentoId,
    required this.partidaId,
    required this.estado,
    required this.updatedAt,
    this.observacion,
  });

  final int id;
  final int departamentoId;
  final int partidaId;
  final AvanceEstado estado;
  final DateTime updatedAt;
  final String? observacion;

  factory AvancePartidaModel.fromJson(Map<String, dynamic> json) {
    return AvancePartidaModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      departamentoId:
          (json['departamentoId'] ?? json['departamento_id'] as num).toInt(),
      partidaId: (json['partidaId'] ?? json['partida_id'] as num).toInt(),
      estado: AvanceEstado.fromJson(json['estado']?.toString()),
      updatedAt: DateTime.tryParse(
            (json['updatedAt'] ?? json['updated_at'] ?? '').toString(),
          ) ??
          DateTime.now(),
      observacion: json['observacion']?.toString(),
    );
  }

  AvancePartidaModel copyWith({
    AvanceEstado? estado,
    String? observacion,
  }) {
    return AvancePartidaModel(
      id: id,
      departamentoId: departamentoId,
      partidaId: partidaId,
      estado: estado ?? this.estado,
      updatedAt: DateTime.now(),
      observacion: observacion ?? this.observacion,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'departamentoId': departamentoId,
      'partidaId': partidaId,
      'estado': estado.value,
      'updatedAt': updatedAt.toIso8601String(),
      'observacion': observacion,
    };
  }
}
