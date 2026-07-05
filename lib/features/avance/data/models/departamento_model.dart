import 'package:flutter/material.dart';

class DepartamentoModel {
  const DepartamentoModel({
    required this.id,
    required this.numero,
    required this.piso,
    required this.proyectoId,
    required this.poligono,
  });

  final int id;
  final String numero;
  final int piso;
  final int proyectoId;
  final List<Offset> poligono;

  factory DepartamentoModel.fromJson(Map<String, dynamic> json) {
    final poligonoJson = json['poligono'];
    final poligono = poligonoJson is List
        ? poligonoJson.map((punto) {
            final data = punto as Map<String, dynamic>;
            return Offset(
              (data['x'] as num).toDouble(),
              (data['y'] as num).toDouble(),
            );
          }).toList()
        : _poligonoDesdeRectangulo(json);

    return DepartamentoModel(
      id: (json['id'] as num).toInt(),
      numero: json['numero'].toString(),
      piso: (json['piso'] as num).toInt(),
      proyectoId: (json['proyectoId'] ?? json['proyecto_id'] as num).toInt(),
      poligono: poligono,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'numero': numero,
      'piso': piso,
      'proyectoId': proyectoId,
      'poligono': poligono
          .map((punto) => {
                'x': punto.dx,
                'y': punto.dy,
              })
          .toList(),
    };
  }

  static List<Offset> _poligonoDesdeRectangulo(Map<String, dynamic> json) {
    final x = (json['x'] as num?)?.toDouble() ?? 0;
    final y = (json['y'] as num?)?.toDouble() ?? 0;
    final width = (json['width'] as num?)?.toDouble() ?? 0;
    final height = (json['height'] as num?)?.toDouble() ?? 0;
    return [
      Offset(x, y),
      Offset(x + width, y),
      Offset(x + width, y + height),
      Offset(x, y + height),
    ];
  }
}
