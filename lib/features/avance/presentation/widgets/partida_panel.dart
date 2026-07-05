import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/models/avance_estado.dart';
import '../../data/models/departamento_model.dart';
import '../../data/models/partida_model.dart';
import '../providers/avance_providers.dart';

class PartidaPanel extends ConsumerWidget {
  const PartidaPanel({
    super.key,
    required this.departamento,
    required this.partidas,
  });

  final DepartamentoModel departamento;
  final List<PartidaModel> partidas;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final avanceAsync = ref.watch(avanceDeptoProvider(departamento.id));
    final formatter = DateFormat('dd/MM/yyyy', 'es_CL');

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.45,
      maxChildSize: 0.92,
      minChildSize: 0.28,
      builder: (context, scrollController) {
        return avanceAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _PanelError(
            mensaje: error.toString(),
            onRetry: () => ref
                .read(avanceDeptoProvider(departamento.id).notifier)
                .cargar(),
          ),
          data: (avances) {
            final realizados = avances
                .where((avance) => avance.estado == AvanceEstado.realizado)
                .length;
            final porcentaje =
                partidas.isEmpty ? 0.0 : realizados / partidas.length;

            return ListView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.black26,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Depto ${departamento.numero} - Piso ${departamento.piso}',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: porcentaje,
                  minHeight: 10,
                  borderRadius: BorderRadius.circular(10),
                ),
                const SizedBox(height: 8),
                Text('${(porcentaje * 100).round()}% de partidas realizadas'),
                const SizedBox(height: 18),
                for (final partida in partidas)
                  _PartidaTile(
                    partida: partida,
                    fecha:
                        '${formatter.format(partida.fechaInicio)} - ${formatter.format(partida.fechaTermino)}',
                    estado: avances
                            .where((avance) => avance.partidaId == partida.id)
                            .map((avance) => avance.estado)
                            .firstOrNull ??
                        AvanceEstado.sinDatos,
                    onChanged: (estado) async {
                      try {
                        await ref
                            .read(avanceDeptoProvider(departamento.id).notifier)
                            .actualizarEstado(partida.id, estado);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Avance actualizado'),
                            ),
                          );
                        }
                      } catch (error) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('No se pudo guardar: $error'),
                            ),
                          );
                        }
                      }
                    },
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

class _PartidaTile extends StatelessWidget {
  const _PartidaTile({
    required this.partida,
    required this.fecha,
    required this.estado,
    required this.onChanged,
  });

  final PartidaModel partida;
  final String fecha;
  final AvanceEstado estado;
  final ValueChanged<AvanceEstado> onChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: estado.color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    partida.nombre,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(fecha, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 10),
            SegmentedButton<AvanceEstado>(
              segments: const [
                ButtonSegment(
                  value: AvanceEstado.sinDatos,
                  label: Text('Sin datos'),
                ),
                ButtonSegment(
                  value: AvanceEstado.porHacer,
                  label: Text('Por hacer'),
                ),
                ButtonSegment(
                  value: AvanceEstado.enProceso,
                  label: Text('En proceso'),
                ),
                ButtonSegment(
                  value: AvanceEstado.realizado,
                  label: Text('Realizado'),
                ),
              ],
              selected: {estado},
              showSelectedIcon: false,
              onSelectionChanged: (selection) => onChanged(selection.first),
            ),
          ],
        ),
      ),
    );
  }
}

class _PanelError extends StatelessWidget {
  const _PanelError({
    required this.mensaje,
    required this.onRetry,
  });

  final String mensaje;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Card(
        margin: const EdgeInsets.all(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'No se pudo cargar el avance',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(mensaje, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: onRetry,
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
