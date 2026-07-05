import 'package:flutter/material.dart';

import '../../data/models/avance_estado.dart';
import '../../data/models/avance_partida_model.dart';
import '../../data/models/departamento_model.dart';

Color colorDepartamento(List<AvancePartidaModel>? avances) {
  if (avances == null || avances.isEmpty) {
    return Colors.grey.withValues(alpha: 0.3);
  }
  if (avances.any((avance) => avance.estado == AvanceEstado.porHacer)) {
    return Colors.red.withValues(alpha: 0.45);
  }
  if (avances.any((avance) => avance.estado == AvanceEstado.enProceso)) {
    return Colors.amber.withValues(alpha: 0.45);
  }
  return Colors.green.withValues(alpha: 0.45);
}

class DepartamentoOverlay extends StatelessWidget {
  const DepartamentoOverlay({
    super.key,
    required this.departamento,
    required this.avances,
    required this.onTap,
  });

  final DepartamentoModel departamento;
  final List<AvancePartidaModel>? avances;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: colorDepartamento(avances),
            border: Border.all(color: Colors.white, width: 1.5),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Text(
                departamento.numero,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  shadows: [
                    Shadow(
                      color: Colors.black54,
                      blurRadius: 4,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
