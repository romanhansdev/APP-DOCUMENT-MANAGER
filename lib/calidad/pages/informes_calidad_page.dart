import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/marca/marca.dart';
import '../../core/platform/pdf_exporter.dart';
import '../data/calidad_session.dart';
import '../data/periodo_produccion.dart';
import '../models/produccion_model.dart';
import '../repositories/cuadrillas_repository.dart';
import '../repositories/produccion_repository.dart';
import '../services/pdf_produccion_service.dart';
import '../services/produccion_excel_service.dart';
import '../widgets/shell_calidad.dart';
import '../widgets/ui_calidad.dart';

enum TipoInforme { pagoCuadrilla, pagoTrabajador, extras, resumen }

extension TipoInformeX on TipoInforme {
  String get etiqueta => switch (this) {
        TipoInforme.pagoCuadrilla => 'Pago por cuadrilla',
        TipoInforme.pagoTrabajador => 'Pago por trabajador',
        TipoInforme.extras => 'Trabajos extras con fotos',
        TipoInforme.resumen => 'Resumen general de obra',
      };

  String get detalle => switch (this) {
        TipoInforme.pagoCuadrilla =>
          'Lo que hizo cada cuadrilla, por edificio y piso, con subtotales.',
        TipoInforme.pagoTrabajador =>
          'Lo que corresponde a cada trabajador, con su % cuando la partida se reparte.',
        TipoInforme.extras =>
          'Solo extras, por trabajador, con la foto de respaldo de cada uno.',
        TipoInforme.resumen =>
          'Avance por torre, producción por partida y por cuadrilla.',
      };
}

/// Informes y reportes de Calidad: PDF de pago (por cuadrilla o trabajador), extras y resumen.
class InformesCalidadPage extends StatefulWidget {
  const InformesCalidadPage({super.key});

  @override
  State<InformesCalidadPage> createState() => _InformesCalidadPageState();
}

class _InformesCalidadPageState extends State<InformesCalidadPage> {
  final _prod = ProduccionRepository.instance;
  final _cuadrillas = CuadrillasRepository.instance;
  TipoInforme _tipo = TipoInforme.pagoCuadrilla;
  String? _obra, _torre, _cuadrilla, _trabajador;
  late DateTime _desde =
      PeriodoProduccion.quincena.rango(DateTime.now())!.desde;
  late DateTime _hasta = PeriodoProduccion.quincena
      .rango(DateTime.now())!
      .hasta
      .subtract(const Duration(days: 1));
  bool _fotosExtras = true;
  bool _manifiestos = false;
  bool _soloAprobados = false;
  bool _generando = false;

  String get _periodoTexto => '${fechaDma(_desde)} al ${fechaDma(_hasta)}';

  List<RegistroProduccion> _registros() {
    final hasta = DateTime(_hasta.year, _hasta.month, _hasta.day)
        .add(const Duration(days: 1));
    return _prod.todos.where((r) {
      if (r.fechaRegistro
              .isBefore(DateTime(_desde.year, _desde.month, _desde.day)) ||
          !r.fechaRegistro.isBefore(hasta)) {
        return false;
      }
      if (_obra != null && r.proyectoNombre != _obra) return false;
      if (_torre != null && r.torre != _torre) return false;
      if (_cuadrilla != null && r.cuadrillaId != _cuadrilla) return false;
      if (_trabajador != null &&
          !r.montosPorTrabajador.any((m) => m.trabajadorId == _trabajador)) {
        return false;
      }
      if (_soloAprobados && r.aprobacion != AprobacionProduccion.aprobado) {
        return false;
      }
      if (_tipo == TipoInforme.extras && !r.esExtra) return false;
      return true;
    }).toList();
  }

  String _nombreArchivo() {
    final f = DateTime.now();
    final base = switch (_tipo) {
      TipoInforme.pagoCuadrilla => 'Pago_por_cuadrilla',
      TipoInforme.pagoTrabajador => 'Pago_por_trabajador',
      TipoInforme.extras => 'Extras',
      TipoInforme.resumen => 'Resumen_obra',
    };
    return '${base}_${f.year}${f.month.toString().padLeft(2, '0')}${f.day.toString().padLeft(2, '0')}.pdf';
  }

  Future<Uint8List> construirPdf(List<RegistroProduccion> l) {
    final autor = CalidadSession.instance.usuarioActivo?.nombre;
    final obra = _obra ?? 'Todas las obras';
    return switch (_tipo) {
      TipoInforme.resumen => PdfProduccionService.resumenObra(
          registros: l,
          cuadrillas: _cuadrillas.todas,
          obra: obra,
          periodo: _periodoTexto,
          emitidoPor: autor),
      _ => PdfProduccionService.liquidacion(
          registros: l,
          agrupacion: _tipo == TipoInforme.pagoCuadrilla
              ? AgrupacionPago.cuadrilla
              : AgrupacionPago.trabajador,
          cuadrillas: _cuadrillas.todas,
          obra: obra,
          periodo: _periodoTexto,
          emitidoPor: autor,
          fotosExtras: _fotosExtras || _tipo == TipoInforme.extras,
          manifiestos: _manifiestos,
        ),
    };
  }

  Future<void> _pdf(List<RegistroProduccion> l) async {
    if (l.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No hay partidas con estos filtros.')));
      return;
    }
    setState(() => _generando = true);
    try {
      await exportPdfBytes(
          bytes: await construirPdf(l), filename: _nombreArchivo());
    } finally {
      if (mounted) setState(() => _generando = false);
    }
  }

  Future<void> _fecha(bool desde) async {
    final f = await showDatePicker(
      context: context,
      initialDate: desde ? _desde : _hasta,
      firstDate: DateTime(2020),
      lastDate: DateTime(DateTime.now().year + 1, 12, 31),
    );
    if (f == null) return;
    setState(() {
      if (desde) {
        _desde = f;
        if (_hasta.isBefore(f)) _hasta = f;
      } else {
        _hasta = f;
        if (_desde.isAfter(f)) _desde = f;
      }
    });
  }

  void _rapido(PeriodoProduccion p) {
    final r = p.rango(DateTime.now());
    if (r == null) return;
    setState(() {
      _desde = r.desde;
      _hasta = r.hasta.subtract(const Duration(days: 1));
    });
  }

  // Configuración ------------------------------------------------------------------------------

  Widget _campo(String k, String valor, Map<String?, String> opciones,
          ValueChanged<String?> f) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(k, style: tc(12, c: Marca.gris, w: FontWeight.w600)),
          const SizedBox(height: 5),
          PopupMenuButton<String?>(
            tooltip: '',
            onSelected: f,
            itemBuilder: (_) => [
              for (final e in opciones.entries)
                PopupMenuItem(value: e.key, child: Text(e.value))
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: Marca.linea),
                  borderRadius: BorderRadius.circular(8)),
              child: Row(children: [
                Expanded(
                    child: Text(valor,
                        overflow: TextOverflow.ellipsis, style: tc(13.5))),
                const Icon(Icons.expand_more_rounded,
                    size: 18, color: Marca.gris),
              ]),
            ),
          ),
        ],
      );

  Widget _botonFecha(String k, DateTime f, bool desde) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(k, style: tc(12, c: Marca.gris, w: FontWeight.w600)),
        const SizedBox(height: 5),
        InkWell(
          onTap: () => _fecha(desde),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: Marca.linea),
                borderRadius: BorderRadius.circular(8)),
            child: Row(children: [
              const Icon(Icons.event_outlined, size: 16, color: Marca.gris),
              const SizedBox(width: 6),
              Expanded(child: Text(fechaDma(f), style: tc(13.5, num: true))),
            ]),
          ),
        ),
      ]);

  Widget _configuracion(List<RegistroProduccion> l) {
    final todos = _prod.todos;
    final trabajadores = <String, String>{
      for (final r in todos)
        for (final m in r.montosPorTrabajador) m.trabajadorId: m.nombre
    };
    Widget par(Widget a, Widget b) =>
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: a),
          const SizedBox(width: 10),
          Expanded(child: b)
        ]);
    Widget interruptor(String t, bool v, ValueChanged<bool> f, {String? sub}) =>
        Material(
          type: MaterialType.transparency,
          child: SwitchListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text(t, style: tc(13.5)),
            subtitle:
                sub == null ? null : Text(sub, style: tc(11.5, c: Marca.gris)),
            value: v,
            activeTrackColor: Marca.naranja,
            activeThumbColor: Colors.white,
            onChanged: (x) => setState(() => f(x)),
          ),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SeccionUi(
        titulo: 'Tipo de reporte',
        icono: Icons.description_outlined,
        relleno: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: Column(children: [
          for (final t in TipoInforme.values)
            InkWell(
              key: ValueKey('tipo-${t.name}'),
              borderRadius: BorderRadius.circular(8),
              onTap: () => setState(() => _tipo = t),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
                decoration: BoxDecoration(
                    color: t == _tipo
                        ? Marca.naranja.withValues(alpha: .08)
                        : null,
                    borderRadius: BorderRadius.circular(8)),
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                          t == _tipo
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_off_rounded,
                          size: 19,
                          color: t == _tipo ? Marca.naranja : Marca.gris),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(t.etiqueta,
                                  style: tc(13.5,
                                      w: t == _tipo
                                          ? FontWeight.w700
                                          : FontWeight.w500)),
                              if (t == _tipo)
                                Text(t.detalle, style: tc(11.5, c: Marca.gris)),
                            ]),
                      ),
                    ]),
              ),
            ),
        ]),
      ),
      const SizedBox(height: 16),
      SeccionUi(
        titulo: 'Filtros',
        icono: Icons.tune_rounded,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Wrap(spacing: 6, children: [
            for (final (p, t) in const [
              (PeriodoProduccion.semana, 'Esta semana'),
              (PeriodoProduccion.quincena, 'Esta quincena'),
              (PeriodoProduccion.mes, 'Este mes')
            ])
              ActionChip(label: Text(t), onPressed: () => _rapido(p)),
          ]),
          const SizedBox(height: 10),
          par(_botonFecha('Desde', _desde, true),
              _botonFecha('Hasta', _hasta, false)),
          const SizedBox(height: 12),
          par(
            _campo(
                'Obra',
                _obra ?? 'Todas',
                {
                  null: 'Todas',
                  for (final r in todos) r.proyectoNombre: r.proyectoNombre
                },
                (v) => setState(() => _obra = v)),
            _campo(
                'Torre',
                _torre == null ? 'Todas' : 'Torre $_torre',
                {
                  null: 'Todas',
                  for (final r in todos)
                    if (r.torre.isNotEmpty) r.torre: 'Torre ${r.torre}'
                },
                (v) => setState(() => _torre = v)),
          ),
          const SizedBox(height: 12),
          par(
            _campo(
                'Cuadrilla',
                _cuadrillas.porId(_cuadrilla)?.nombre ?? 'Todas',
                {
                  null: 'Todas',
                  for (final c in _cuadrillas.todas) c.id: c.nombre
                },
                (v) => setState(() => _cuadrilla = v)),
            _campo(
                'Trabajador',
                trabajadores[_trabajador] ?? 'Todos',
                {null: 'Todos', ...trabajadores},
                (v) => setState(() => _trabajador = v)),
          ),
          const SizedBox(height: 6),
          if (_tipo != TipoInforme.resumen) ...[
            if (_tipo != TipoInforme.extras)
              interruptor('Incluir fotos de los extras', _fotosExtras,
                  (v) => _fotosExtras = v),
            interruptor('Incluir manifiestos firmados', _manifiestos,
                (v) => _manifiestos = v),
          ],
          interruptor('Solo partidas aprobadas', _soloAprobados,
              (v) => _soloAprobados = v,
              sub: 'Para pagar solo lo que Calidad ya aprobó.'),
        ]),
      ),
      const SizedBox(height: 16),
      FilledButton.icon(
        key: const ValueKey('generar-pdf'),
        onPressed: _generando ? null : () => _pdf(l),
        style: FilledButton.styleFrom(
          backgroundColor: Marca.naranja,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 17),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        icon: _generando
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white))
            : const Icon(Icons.picture_as_pdf_outlined),
        label: const Text('Generar y descargar PDF',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
      ),
      const SizedBox(height: 10),
      botonBordeUi(
          'Exportar a Excel',
          Icons.table_view_outlined,
          () => ProduccionExcelService.exportar(l,
              titulo: _obra ?? 'Todas las obras'),
          c: verdeUi),
    ]);
  }

  // Vista previa -------------------------------------------------------------------------------

  Widget _vistaPrevia(List<RegistroProduccion> l) {
    Widget kpi(String k, String v, {bool fuerte = false}) => Expanded(
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: fuerte ? Marca.navy : fondoTablaUi,
                borderRadius: BorderRadius.circular(6)),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(k,
                  style: tc(10,
                      c: fuerte ? Colors.white70 : Marca.gris,
                      w: FontWeight.w600)),
              const SizedBox(height: 3),
              FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(v,
                      style: tc(16,
                          w: FontWeight.w800,
                          num: true,
                          c: fuerte ? Colors.white : Marca.tinta))),
            ]),
          ),
        );
    Widget caja(String t, Widget hijo, {String? derecha}) => Container(
          decoration: BoxDecoration(
              border: Border.all(color: Marca.linea),
              borderRadius: BorderRadius.circular(8)),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: const BoxDecoration(
                  color: Marca.navy,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(7))),
              child: Row(children: [
                Expanded(
                    child: Text(t,
                        style: tc(11.5, w: FontWeight.w800, c: Colors.white))),
                if (derecha != null)
                  Text(derecha,
                      style: tc(12,
                          w: FontWeight.w800, c: Colors.white, num: true)),
              ]),
            ),
            Padding(padding: const EdgeInsets.all(10), child: hijo),
          ]),
        );
    TableRow fila(List<String> c,
            {bool enc = false,
            bool total = false,
            Set<int> der = const {},
            bool extra = false}) =>
        TableRow(
          decoration: BoxDecoration(
            color: enc
                ? fondoTablaUi
                : (total
                    ? Marca.navy.withValues(alpha: .05)
                    : (extra ? Marca.naranja.withValues(alpha: .05) : null)),
            border: const Border(bottom: BorderSide(color: Marca.linea)),
          ),
          children: [
            for (final (i, x) in c.indexed)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                child: Text(x,
                    textAlign:
                        der.contains(i) ? TextAlign.right : TextAlign.left,
                    style: tc(11,
                        w: enc || total ? FontWeight.w700 : FontWeight.w500,
                        c: enc ? Marca.gris : Marca.tinta,
                        num: true)),
              ),
          ],
        );

    final total = l.fold<int>(0, (s, r) => s + r.montoClp);
    final cuerpo = <Widget>[];
    if (_tipo == TipoInforme.resumen) {
      final r = ResumenObra.de(l, _cuadrillas.todas);
      cuerpo.addAll([
        Row(children: [
          kpi('Unidades', '${r.unidades}'),
          const SizedBox(width: 8),
          kpi('Partidas', '${l.length}'),
          const SizedBox(width: 8),
          kpi('Trabajadores', '${r.trabajadores}'),
          const SizedBox(width: 8),
          kpi('Avance', '${(r.avance * 100).round()}%'),
          const SizedBox(width: 8),
          kpi('Producción', clp(total), fuerte: true),
        ]),
        const SizedBox(height: 14),
        caja(
          'AVANCE POR TORRE',
          Table(columnWidths: const {
            0: FlexColumnWidth(2),
            3: FlexColumnWidth(2),
            4: FlexColumnWidth(1.6)
          }, children: [
            fila(['Torre', 'Unidades', 'Partidas', 'Avance', 'Monto'],
                enc: true, der: {1, 2, 3, 4}),
            for (final t in r.torres)
              fila([
                t.nombre,
                '${t.unidades}',
                '${t.partidas}',
                '${(t.avance * 100).round()}%',
                clp(t.monto)
              ], der: {
                1,
                2,
                3,
                4
              }),
          ]),
        ),
        const SizedBox(height: 12),
        caja(
          'PRODUCCIÓN POR PARTIDA',
          Column(children: [
            for (final p in r.partidas)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: [
                  SizedBox(
                      width: 170,
                      child: Text(p.nombre,
                          overflow: TextOverflow.ellipsis, style: tc(11))),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: LinearProgressIndicator(
                        value: p.fraccion,
                        minHeight: 8,
                        backgroundColor: Marca.linea,
                        color: p.nombre == 'Trabajos extras'
                            ? Marca.naranja
                            : Marca.navy,
                      ),
                    ),
                  ),
                  SizedBox(
                      width: 90,
                      child: Text(clp(p.monto),
                          textAlign: TextAlign.right,
                          style: tc(11, w: FontWeight.w700, num: true))),
                ]),
              ),
          ]),
        ),
      ]);
    } else {
      final agrupacion = _tipo == TipoInforme.pagoCuadrilla
          ? AgrupacionPago.cuadrilla
          : AgrupacionPago.trabajador;
      final grupos =
          PdfProduccionService.agruparPago(l, agrupacion, _cuadrillas.todas);
      final conTrab = agrupacion == AgrupacionPago.cuadrilla;
      cuerpo.addAll([
        Row(children: [
          kpi('Partidas', '${l.length}'),
          const SizedBox(width: 8),
          kpi(conTrab ? 'Cuadrillas' : 'Trabajadores', '${grupos.length}'),
          const SizedBox(width: 8),
          kpi('Extras',
              clp(l.where((r) => r.esExtra).fold(0, (s, r) => s + r.montoClp))),
          const SizedBox(width: 8),
          kpi('Total a pagar', clp(total), fuerte: true),
        ]),
        const SizedBox(height: 14),
        for (final g in grupos) ...[
          caja(
            g.subtitulo.isEmpty ? g.titulo : '${g.titulo} · ${g.subtitulo}',
            Builder(builder: (context) {
              final bloques = <String, List<LineaPago>>{};
              for (final x in g.lineas) {
                bloques
                    .putIfAbsent(
                      [
                        if (x.r.esRecintoComun)
                          'Recintos comunes'
                        else
                          (x.r.torre.isEmpty
                              ? 'Sin torre'
                              : 'Edificio ${x.r.torre}'),
                        if (x.r.piso.isNotEmpty) 'Piso ${x.r.piso}',
                      ].join(' · '),
                      () => [],
                    )
                    .add(x);
              }
              return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final e in bloques.entries) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 4, bottom: 4),
                        child: Text(e.key,
                            style:
                                tc(11, w: FontWeight.w800, c: Marca.naranja)),
                      ),
                      Table(columnWidths: const {
                        0: FlexColumnWidth(1),
                        1: FlexColumnWidth(2.6),
                        2: FlexColumnWidth(.9),
                        3: FlexColumnWidth(2),
                        4: FlexColumnWidth(1.3)
                      }, children: [
                        fila([
                          'Depto.',
                          'Partida',
                          'Tipo',
                          conTrab ? 'Trabajadores' : '%',
                          'Monto'
                        ], enc: true, der: conTrab ? {4} : {3, 4}),
                        for (final x in e.value)
                          fila(
                            [
                              x.r.unidad,
                              x.r.partida,
                              x.r.esExtra ? 'Extra' : 'Contrato',
                              conTrab ? x.trabajadores : '${x.porcentaje}%',
                              clp(x.monto)
                            ],
                            der: conTrab ? {4} : {3, 4},
                            extra: x.r.esExtra,
                          ),
                        fila(
                            [
                              '',
                              'Subtotal',
                              '',
                              '',
                              clp(e.value.fold(0, (s, x) => s + x.monto))
                            ],
                            total: true,
                            der: {4}),
                      ]),
                    ],
                  ]);
            }),
            derecha: clp(g.total),
          ),
          const SizedBox(height: 12),
        ],
      ]);
    }

    return Container(
      decoration: BoxDecoration(
          color: const Color(0xFFE6E8EF),
          borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          padding: const EdgeInsets.fromLTRB(18, 12, 14, 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(bottom: BorderSide(color: Marca.linea)),
            borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
          ),
          child: Row(children: [
            const Icon(Icons.visibility_outlined, size: 18, color: Marca.gris),
            const SizedBox(width: 8),
            Text('Vista previa', style: tc(14, w: FontWeight.w700)),
            const SizedBox(width: 12),
            Expanded(
              child: Text('${l.length} partidas · ${clp(total)}',
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tc(12.5, c: Marca.gris, num: true)),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Container(
            padding: const EdgeInsets.all(26),
            decoration: BoxDecoration(color: Colors.white, boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: .10),
                  blurRadius: 18,
                  offset: const Offset(0, 6))
            ]),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              switch (_tipo) {
                                TipoInforme.pagoCuadrilla =>
                                  'LIQUIDACIÓN DE PRODUCCIÓN POR CUADRILLA',
                                TipoInforme.pagoTrabajador =>
                                  'LIQUIDACIÓN DE PRODUCCIÓN POR TRABAJADOR',
                                TipoInforme.extras => 'TRABAJOS EXTRAS',
                                TipoInforme.resumen =>
                                  'INFORME DE AVANCE Y PRODUCCIÓN',
                              },
                              style: tc(16, w: FontWeight.w800, c: Marca.navy),
                            ),
                            const SizedBox(height: 4),
                            Text(
                                'Obra: ${_obra ?? 'Todas las obras'} · Período: $_periodoTexto',
                                style: tc(11.5, c: textoSuaveUi)),
                          ]),
                    ),
                    Text('Emitido ${fechaDma(DateTime.now())}',
                        style: tc(11, w: FontWeight.w600)),
                  ]),
                  Container(
                      margin: const EdgeInsets.symmetric(vertical: 14),
                      height: 3,
                      color: Marca.naranja),
                  if (l.isEmpty)
                    Padding(
                        padding: const EdgeInsets.all(30),
                        child: Text('No hay partidas con estos filtros.',
                            textAlign: TextAlign.center,
                            style: tc(13, c: Marca.gris)))
                  else
                    ...cuerpo,
                  if ((_fotosExtras || _tipo == TipoInforme.extras) &&
                      _tipo != TipoInforme.resumen &&
                      l.any((r) => r.esExtra)) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Anexo: ${l.where((r) => r.esExtra && r.evidenciaExtra != null).length} de ${l.where((r) => r.esExtra).length} extras con foto de respaldo.',
                      style: tc(11, c: Marca.gris),
                    ),
                  ],
                ]),
          ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_prod, _cuadrillas]),
      builder: (context, _) {
        final l = _registros();
        return ShellCalidad(
          activo: 'Informes y reportes',
          migas: const ['Calidad', 'Informes y reportes'],
          child: LayoutBuilder(builder: (context, c) {
            final angosto = c.maxWidth < 900;
            return SingleChildScrollView(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const CabeceraUi(
                      icono: Icons.insert_chart_outlined_rounded,
                      titulo: 'Informes y reportes',
                      subtitulo:
                          'Pagos por cuadrilla o trabajador, extras con fotos y resumen de obra, listos para enviar o imprimir.',
                      solape: false,
                    ),
                    Padding(
                      padding: EdgeInsets.all(angosto ? 14 : 28),
                      child: angosto
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                  _configuracion(l),
                                  const SizedBox(height: 18),
                                  _vistaPrevia(l)
                                ])
                          : Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                  SizedBox(
                                      width: 340, child: _configuracion(l)),
                                  const SizedBox(width: 22),
                                  Expanded(child: _vistaPrevia(l)),
                                ]),
                    ),
                  ]),
            );
          }),
        );
      },
    );
  }
}
