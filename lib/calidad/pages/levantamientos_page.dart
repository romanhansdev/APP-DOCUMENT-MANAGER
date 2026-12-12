import 'package:flutter/material.dart';

import '../../core/marca/marca.dart';
import '../../core/marca/ui_marca.dart';
import '../models/observacion_model.dart';
import '../repositories/observaciones_repository.dart';
import '../widgets/foto_evidencia.dart';
import 'hoja_levantamiento_page.dart';

/// Todas las observaciones de Calidad, con filtro por estado, para entrar a su hoja de levantamiento.
class LevantamientosPage extends StatefulWidget {
  const LevantamientosPage({super.key});

  @override
  State<LevantamientosPage> createState() => _LevantamientosPageState();
}

enum _Filtro { porAprobar, abiertas, aprobadas, todas }

class _LevantamientosPageState extends State<LevantamientosPage> {
  _Filtro _filtro = _Filtro.porAprobar;

  bool _pasa(ObservacionCalidad o) => switch (_filtro) {
        _Filtro.porAprobar => o.porAprobar,
        _Filtro.abiertas => o.estado != EstadoObservacion.levantada,
        _Filtro.aprobadas => o.aprobada,
        _Filtro.todas => true,
      };

  @override
  Widget build(BuildContext context) {
    final repo = ObservacionesRepository.instance;
    return ListenableBuilder(
      listenable: repo,
      builder: (context, _) {
        final todas = repo.todas;
        final l = todas.where(_pasa).toList();
        String n(_Filtro f) => '${todas.where((o) => switch (f) {
              _Filtro.porAprobar => o.porAprobar,
              _Filtro.abiertas => o.estado != EstadoObservacion.levantada,
              _Filtro.aprobadas => o.aprobada,
              _Filtro.todas => true,
            }).length}';
        return PaginaMarca(
          titulo: 'Hojas de levantamiento',
          subtitulo: 'Observaciones de calidad y su corrección',
          children: [
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final (f, t) in [
                (_Filtro.porAprobar, 'Por aprobar'),
                (_Filtro.abiertas, 'Abiertas'),
                (_Filtro.aprobadas, 'Aprobadas'),
                (_Filtro.todas, 'Todas'),
              ])
                ChoiceChip(
                  label: Text('$t (${n(f)})'),
                  selected: _filtro == f,
                  onSelected: (_) => setState(() => _filtro = f),
                ),
            ]),
            const SizedBox(height: 14),
            if (l.isEmpty)
              const AvisoMarca('No hay observaciones en este filtro.',
                  color: Marca.navy),
            for (final o in l)
              FilaMarca(
                icono: o.aprobada
                    ? Icons.verified_outlined
                    : Icons.report_outlined,
                titulo: o.descripcion,
                detalle:
                    '${o.casaNombre} · ${o.partidaNombre}${o.responsableNombre == null ? '' : ' · ${o.responsableNombre}'}',
                color: o.aprobada
                    ? verdeCalidad
                    : o.porAprobar
                        ? Marca.naranja
                        : Marca.error,
                onTap: () => HojaLevantamientoPage.abrir(context, o.id),
              ),
          ],
        );
      },
    );
  }
}
