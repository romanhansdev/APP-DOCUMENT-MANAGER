import 'package:flutter/material.dart';

import '../../core/marca/marca.dart';
import '../data/periodo_produccion.dart';
import '../models/produccion_model.dart';
import '../repositories/produccion_repository.dart';
import '../widgets/shell_calidad.dart';
import '../widgets/ui_calidad.dart';
import 'entrega_partida_page.dart';
import 'panel_produccion_page.dart' show aprobacionUi, tipoUi, ubicacionDe;

enum _Vista { porAprobar, sinManifiesto, entregadas, todas }

extension on _Vista {
  String get etiqueta => switch (this) {
        _Vista.porAprobar => 'Por aprobar',
        _Vista.sinManifiesto => 'Sin manifiesto',
        _Vista.entregadas => 'Entregadas',
        _Vista.todas => 'Todas',
      };

  bool incluye(RegistroProduccion r) => switch (this) {
        _Vista.porAprobar => r.porAprobar,
        _Vista.sinManifiesto => r.entregado && r.manifiesto == null,
        _Vista.entregadas => r.entregado,
        _Vista.todas => true,
      };
}

/// Entregas y manifiestos: lo entregado, lo que falta aprobar y lo que no tiene manifiesto firmado.
class EntregasPage extends StatefulWidget {
  const EntregasPage({super.key});

  @override
  State<EntregasPage> createState() => _EntregasPageState();
}

class _EntregasPageState extends State<EntregasPage> {
  _Vista _vista = _Vista.porAprobar;

  @override
  Widget build(BuildContext context) {
    final repo = ProduccionRepository.instance;
    return ListenableBuilder(
      listenable: repo,
      builder: (context, _) {
        final todos = repo.todos;
        final l = todos.where(_vista.incluye).toList()
          ..sort((a, b) => (b.fechaEntrega ?? b.fechaRegistro)
              .compareTo(a.fechaEntrega ?? a.fechaRegistro));
        return ShellCalidad(
          activo: 'Entregas y manifiestos',
          migas: const ['Calidad', 'Entregas y manifiestos'],
          child: LayoutBuilder(builder: (context, c) {
            final angosto = c.maxWidth < 760;
            return SingleChildScrollView(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const CabeceraUi(
                      icono: Icons.assignment_turned_in_outlined,
                      titulo: 'Entregas y manifiestos',
                      subtitulo:
                          'Partidas entregadas con foto, manifiestos firmados y aprobaciones pendientes.',
                      solape: false,
                    ),
                    Padding(
                      padding: EdgeInsets.all(angosto ? 14 : 28),
                      child: Container(
                        decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Marca.linea)),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child:
                                    Wrap(spacing: 6, runSpacing: 6, children: [
                                  for (final v in _Vista.values)
                                    ChoiceChip(
                                      label: Text(
                                          '${v.etiqueta} ${todos.where(v.incluye).length}'),
                                      selected: v == _vista,
                                      onSelected: (_) =>
                                          setState(() => _vista = v),
                                    ),
                                ]),
                              ),
                              if (l.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.all(32),
                                  child: Text('No hay partidas en esta vista.',
                                      textAlign: TextAlign.center,
                                      style: tc(14, c: Marca.gris)),
                                ),
                              for (final r in l)
                                InkWell(
                                  onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (_) => EntregaPartidaPage(
                                              registroId: r.id))),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 18, vertical: 13),
                                    decoration: const BoxDecoration(
                                        border: Border(
                                            top: BorderSide(
                                                color: Marca.linea))),
                                    child: Row(children: [
                                      Expanded(
                                        child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Wrap(
                                                  spacing: 8,
                                                  crossAxisAlignment:
                                                      WrapCrossAlignment.center,
                                                  children: [
                                                    Text(r.unidad,
                                                        style: tc(14.5,
                                                            w: FontWeight
                                                                .w700)),
                                                    tipoUi(r.esExtra),
                                                  ]),
                                              const SizedBox(height: 2),
                                              Text(
                                                  [
                                                    r.partida,
                                                    ubicacionDe(r),
                                                    r.trabajadorNombre
                                                  ]
                                                      .where(
                                                          (s) => s.isNotEmpty)
                                                      .join(' · '),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style:
                                                      tc(12.5, c: Marca.gris)),
                                            ]),
                                      ),
                                      if (!angosto) ...[
                                        SizedBox(
                                          width: 130,
                                          child: Text(
                                              r.fechaEntrega == null
                                                  ? 'Sin entregar'
                                                  : 'Entregó ${fechaDma(r.fechaEntrega!)}',
                                              style: tc(12.5, c: Marca.gris)),
                                        ),
                                        SizedBox(
                                          width: 120,
                                          child: Row(children: [
                                            Icon(
                                                r.manifiesto == null
                                                    ? Icons.description_outlined
                                                    : Icons.task_rounded,
                                                size: 16,
                                                color: r.manifiesto == null
                                                    ? Marca.gris
                                                    : verdeUi),
                                            const SizedBox(width: 6),
                                            Text(
                                                r.manifiesto == null
                                                    ? 'Sin manifiesto'
                                                    : 'Manifiesto',
                                                style: tc(12.5,
                                                    c: r.manifiesto == null
                                                        ? Marca.gris
                                                        : verdeUi)),
                                          ]),
                                        ),
                                      ],
                                      SizedBox(
                                          width: angosto ? 92 : 110,
                                          child: Align(
                                              alignment: Alignment.centerLeft,
                                              child: aprobacionUi(r))),
                                      SizedBox(
                                          width: 90,
                                          child: Text(clp(r.montoClp),
                                              textAlign: TextAlign.right,
                                              style: tc(14,
                                                  w: FontWeight.w700,
                                                  num: true))),
                                      const Icon(Icons.chevron_right_rounded,
                                          color: Marca.gris),
                                    ]),
                                  ),
                                ),
                            ]),
                      ),
                    ),
                  ]),
            );
          }),
        );
      },
    );
  }
}
