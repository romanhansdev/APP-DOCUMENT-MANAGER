import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../data/models/resumen_avance_model.dart';

class ResumenAvanceWidget extends StatelessWidget {
  const ResumenAvanceWidget({
    super.key,
    required this.resumen,
  });

  final List<ResumenAvanceModel> resumen;

  Color _colorPorcentaje(int porcentaje) {
    if (porcentaje < 30) {
      return Colors.red;
    }
    if (porcentaje < 70) {
      return Colors.amber;
    }
    return Colors.green;
  }

  @override
  Widget build(BuildContext context) {
    final formatter = DateFormat('dd/MM/yyyy', 'es_CL');

    return SizedBox(
      height: 132,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        itemCount: resumen.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final item = resumen[index];
          final color = _colorPorcentaje(item.porcentaje);

          return SizedBox(
            width: 210,
            child: Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.nombre,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Text(
                          '${item.porcentaje}%',
                          style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    LinearProgressIndicator(
                      value: item.porcentaje / 100,
                      color: color,
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    const Spacer(),
                    Text(
                      '${formatter.format(item.fechaInicio)} - ${formatter.format(item.fechaTermino)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
