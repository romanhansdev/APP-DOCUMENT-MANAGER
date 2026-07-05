import 'package:flutter/material.dart';

enum AvanceEstado {
  sinDatos('sin_datos', 'Sin datos'),
  porHacer('por_hacer', 'Por hacer'),
  enProceso('en_proceso', 'En proceso'),
  realizado('realizado', 'Realizado');

  const AvanceEstado(this.value, this.label);

  final String value;
  final String label;

  static AvanceEstado fromJson(String? value) {
    return AvanceEstado.values.firstWhere(
      (estado) => estado.value == value,
      orElse: () => AvanceEstado.porHacer,
    );
  }

  Color get color {
    switch (this) {
      case AvanceEstado.sinDatos:
        return Colors.grey;
      case AvanceEstado.realizado:
        return Colors.green;
      case AvanceEstado.enProceso:
        return Colors.amber;
      case AvanceEstado.porHacer:
        return Colors.red;
    }
  }
}
