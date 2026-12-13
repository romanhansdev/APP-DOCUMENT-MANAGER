import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/marca/marca.dart';
import '../../core/marca/ui_marca.dart';
import '../data/calidad_session.dart';
import '../data/periodo_produccion.dart';
import '../data/trabajadores_calidad.dart';
import '../models/produccion_model.dart';
import '../repositories/cuadrillas_repository.dart';
import '../repositories/produccion_repository.dart';
import '../repositories/proyectos_calidad_repository.dart';
import '../services/produccion_excel_service.dart';
import '../widgets/shell_calidad.dart';
import '../widgets/ui_calidad.dart';
import 'entrega_partida_page.dart';

export '../widgets/ui_calidad.dart' show clp;

enum _Pestana { todos, pendientes, enProceso, porAprobar, aprobados }

extension on _Pestana {
  String get etiqueta => switch (this) {
        _Pestana.todos => 'Todos',
        _Pestana.pendientes => 'Pendientes',
        _Pestana.enProceso => 'En proceso',
        _Pestana.porAprobar => 'Por aprobar',
        _Pestana.aprobados => 'Aprobados',
      };

  bool incluye(RegistroProduccion r) => switch (this) {
        _Pestana.todos => true,
        _Pestana.pendientes =>
          r.estadoEntrega == EstadoEntregaProduccion.pendiente,
        _Pestana.enProceso =>
          r.estadoEntrega == EstadoEntregaProduccion.enProceso,
        _Pestana.porAprobar => r.porAprobar,
        _Pestana.aprobados => r.aprobacion == AprobacionProduccion.aprobado,
      };
}

/// Aprobación tal como se muestra en listas.
Widget aprobacionUi(RegistroProduccion r) {
  if (r.aprobacion == AprobacionProduccion.aprobado) {
    return const EtiquetaUi('Aprobado', verdeUi, icono: Icons.verified_rounded);
  }
  if (r.aprobacion == AprobacionProduccion.rechazado) {
    return const EtiquetaUi('Rechazado', Marca.error,
        icono: Icons.undo_rounded);
  }
  if (r.porAprobar) {
    return const EtiquetaUi('Por aprobar', Marca.naranja,
        icono: Icons.schedule_rounded);
  }
  return Text('Sin revisar', style: tc(12.5, c: Marca.gris));
}

Widget tipoUi(bool extra) => extra
    ? const EtiquetaUi('Extra', Marca.naranja)
    : const EtiquetaUi('Contrato', Marca.navyClaro);

String ubicacionDe(RegistroProduccion r) => [
      if (r.esRecintoComun)
        'Común'
      else if (r.torre.isNotEmpty)
        'Torre ${r.torre}',
      if (r.piso.isNotEmpty)
        r.piso.toUpperCase().startsWith('P')
            ? 'Piso ${r.piso.substring(1)}'
            : 'Piso ${r.piso}',
    ].join(' · ');

/// 02 · Avance y producción.
///
/// Indicadores del período, registros con filtros, total por trabajador (con reparto del monto)
/// y por cuadrilla. Cada fila abre la entrega de la partida.
class PanelProduccionPage extends StatefulWidget {
  const PanelProduccionPage({super.key});

  @override
  State<PanelProduccionPage> createState() => _PanelProduccionPageState();
}

class _PanelProduccionPageState extends State<PanelProduccionPage> {
  final _repo = ProduccionRepository.instance;
  final _cuadrillas = CuadrillasRepository.instance;
  final _buscar = TextEditingController();
  String? _obra, _torre, _piso, _unidad, _partida, _trabajador, _cuadrilla;
  PeriodoProduccion _periodo = PeriodoProduccion.todo;
  _Pestana _pestana = _Pestana.todos;

  CalidadSession get _sesion => CalidadSession.instance;
  String? get _autor => _sesion.usuarioActivo?.nombre;

  @override
  void dispose() {
    _buscar.dispose();
    super.dispose();
  }

  void _avisar(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  bool get _hayFiltros =>
      [_torre, _piso, _unidad, _partida, _trabajador, _cuadrilla]
          .any((v) => v != null) ||
      _buscar.text.isNotEmpty;

  void _limpiar() => setState(() {
        _torre = _piso = _unidad = _partida = _trabajador = _cuadrilla = null;
        _buscar.clear();
      });

  /// Registros de la obra y el período, antes de filtros de tabla.
  List<RegistroProduccion> _base(List<RegistroProduccion> todos,
          ({DateTime desde, DateTime hasta})? rango) =>
      todos
          .where((r) =>
              (_obra == null || r.proyectoNombre == _obra) &&
              enRango(r.fechaRegistro, rango))
          .toList();

  List<RegistroProduccion> _filtrar(List<RegistroProduccion> base) {
    final q = _buscar.text.trim().toLowerCase();
    return base
        .where((r) =>
            (_torre == null || r.torre == _torre) &&
            (_piso == null || r.piso == _piso) &&
            (_unidad == null || r.unidad == _unidad) &&
            (_partida == null || r.partida == _partida) &&
            (_trabajador == null ||
                r.montosPorTrabajador.any((m) => m.nombre == _trabajador)) &&
            (_cuadrilla == null || r.cuadrillaId == _cuadrilla) &&
            (q.isEmpty ||
                '${r.unidad} ${r.partida} ${r.trabajadorNombre} ${r.reparto.map((p) => p.trabajadorNombre).join(' ')}'
                    .toLowerCase()
                    .contains(q)))
        .toList();
  }

  void _abrir(RegistroProduccion r) => Navigator.push(context,
      MaterialPageRoute(builder: (_) => EntregaPartidaPage(registroId: r.id)));

  Future<void> _exportar(List<RegistroProduccion> l) async {
    if (l.isEmpty) {
      _avisar('No hay registros para exportar con estos filtros.');
      return;
    }
    await ProduccionExcelService.exportar(l,
        titulo: _obra ?? 'Todas las obras');
  }

  Future<void> _nuevo() async {
    final proyectos = ProyectosCalidadRepository.instance.todos;
    final r = await showModalBottomSheet<RegistroProduccion>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => NuevoRegistroProduccion(
        proyectos: [for (final p in proyectos) (id: p.id, nombre: p.nombre)],
        trabajadores: trabajadoresAsignables(),
        id: _repo.nuevoId(),
        autor: _autor,
      ),
    );
    if (r == null) return;
    try {
      _repo.agregar(r);
      _avisar('Registro agregado.');
    } on ReglaProduccion catch (e) {
      _avisar(e.mensaje);
    }
  }

  // Indicadores ------------------------------------------------------------------------------

  Widget _indicadores(
      List<RegistroProduccion> l, List<RegistroProduccion> todos) {
    final total = l.fold<int>(0, (s, r) => s + r.montoClp);
    final extras = l.where((r) => r.esExtra).toList();
    final totalExtras = extras.fold<int>(0, (s, r) => s + r.montoClp);
    final entregadas = l.where((r) => r.entregado).length;
    final enProceso = l
        .where((r) => r.estadoEntrega == EstadoEntregaProduccion.enProceso)
        .length;
    final porAprobar = l.where((r) => r.porAprobar).length;

    // Tendencia: siete períodos hacia atrás (o siete semanas si el período es "Todo").
    final paso = _periodo == PeriodoProduccion.todo
        ? PeriodoProduccion.semana
        : _periodo;
    final serie = <double>[];
    var dia = DateTime.now();
    final rangos = <({DateTime desde, DateTime hasta})>[];
    for (var i = 0; i < 7; i++) {
      final r = paso.rango(dia)!;
      rangos.insert(0, r);
      dia = r.desde.subtract(const Duration(days: 1));
    }
    final obra = _base(todos, null);
    for (final r in rangos) {
      serie.add(obra
          .where((x) => enRango(x.fechaRegistro, r))
          .fold<int>(0, (s, x) => s + x.montoClp)
          .toDouble());
    }

    Widget pieProduccion;
    final ant = _periodo.anterior(DateTime.now());
    if (ant == null) {
      pieProduccion = Text('${l.length} registros en total',
          style: tc(12.5, c: Marca.gris));
    } else {
      final previo = obra
          .where((x) => enRango(x.fechaRegistro, ant))
          .fold<int>(0, (s, x) => s + x.montoClp);
      if (previo == 0) {
        pieProduccion = Text('Sin producción la ${_periodo.nombreAnterior}',
            style: tc(12.5, c: Marca.gris));
      } else {
        final delta = ((total - previo) * 100 / previo).round();
        final sube = delta >= 0;
        pieProduccion = Row(children: [
          Icon(sube ? Icons.north_east_rounded : Icons.south_east_rounded,
              size: 14, color: sube ? verdeUi : Marca.error),
          const SizedBox(width: 4),
          Flexible(
            child: Text('${delta.abs()}% vs. ${_periodo.nombreAnterior}',
                overflow: TextOverflow.ellipsis,
                style: tc(12.5,
                    c: sube ? verdeUi : Marca.error, w: FontWeight.w600)),
          ),
        ]);
      }
    }

    return FilaKpiUi(hijos: [
      KpiUi(
        titulo: _periodo == PeriodoProduccion.todo
            ? 'Producción total'
            : 'Producción del período',
        valor: clp(total),
        pie: pieProduccion,
        derecha: TendenciaUi(serie),
      ),
      KpiUi(
        titulo: 'Extras',
        valor: clp(totalExtras),
        detalle:
            '${extras.length} ${extras.length == 1 ? 'registro' : 'registros'}',
        pie: BarraProporcionUi(
          fraccion: total == 0 ? 0 : totalExtras / total,
          color: Marca.naranja,
          texto:
              '${total == 0 ? 0 : (totalExtras * 100 / total).round()}% de la producción',
        ),
      ),
      KpiUi(
        titulo: 'Entregadas',
        valor: '$entregadas de ${l.length}',
        pie: Text(
            '$enProceso en proceso · ${l.length - entregadas - enProceso} pendientes',
            style: tc(12.5, c: Marca.gris)),
        derecha: AnilloUi(fraccion: l.isEmpty ? 0 : entregadas / l.length),
      ),
      KpiUi(
        titulo: 'Por aprobar',
        valor: '$porAprobar',
        pie: Text(
          porAprobar == 0
              ? 'Nada pendiente de revisión'
              : (_sesion.esAdministrador
                  ? 'Esperan tu revisión'
                  : 'Esperan al administrador'),
          style: tc(12.5,
              c: porAprobar == 0 ? Marca.gris : Marca.naranja,
              w: porAprobar == 0 ? FontWeight.w500 : FontWeight.w600),
        ),
        derecha: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
              color: (porAprobar == 0 ? verdeUi : Marca.naranja)
                  .withValues(alpha: .10),
              borderRadius: BorderRadius.circular(10)),
          child: Icon(
              porAprobar == 0
                  ? Icons.task_alt_rounded
                  : Icons.pending_actions_rounded,
              color: porAprobar == 0 ? verdeUi : Marca.naranja,
              size: 22),
        ),
      ),
    ]);
  }

  // Filtros ----------------------------------------------------------------------------------

  Widget _filtro(String etiqueta, String? valor, Iterable<String> opciones,
      ValueChanged<String?> cambiar,
      {Map<String, String>? nombres}) {
    final lista = opciones.where((e) => e.isNotEmpty).toSet().toList()..sort();
    final activo = valor != null;
    return PopupMenuButton<String>(
      tooltip: '',
      onSelected: (v) => setState(() => cambiar(v == '' ? null : v)),
      itemBuilder: (_) => [
        PopupMenuItem(
            value: '', child: Text('Todos', style: tc(14, w: FontWeight.w600))),
        for (final o in lista)
          PopupMenuItem(value: o, child: Text(nombres?[o] ?? o)),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: activo ? Marca.navy.withValues(alpha: .06) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
              color: activo ? Marca.navy.withValues(alpha: .35) : Marca.linea),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(etiqueta, style: tc(13, c: activo ? Marca.gris : textoSuaveUi)),
          if (activo) ...[
            const SizedBox(width: 6),
            Text(nombres?[valor] ?? valor,
                style: tc(13, w: FontWeight.w700, c: Marca.navy))
          ],
          const SizedBox(width: 4),
          activo
              ? InkWell(
                  onTap: () => setState(() => cambiar(null)),
                  child: const Icon(Icons.close_rounded,
                      size: 16, color: Marca.gris))
              : const Icon(Icons.expand_more_rounded,
                  size: 16, color: Marca.gris),
        ]),
      ),
    );
  }

  Widget _barraFiltros(List<RegistroProduccion> base, bool angosto) {
    final cuadrillas = {for (final c in _cuadrillas.todas) c.id: c.nombre};
    final pestanas = Wrap(spacing: 4, runSpacing: 6, children: [
      for (final p in _Pestana.values)
        InkWell(
          key: ValueKey('pestana-${p.name}'),
          borderRadius: BorderRadius.circular(20),
          onTap: () => setState(() => _pestana = p),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: p == _pestana
                  ? Marca.navy
                  : (angosto ? Colors.white : Colors.transparent),
              borderRadius: BorderRadius.circular(20),
              border: angosto && p != _pestana
                  ? Border.all(color: Marca.linea)
                  : null,
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(p.etiqueta,
                  style: tc(13,
                      w: FontWeight.w600,
                      c: p == _pestana ? Colors.white : textoSuaveUi)),
              const SizedBox(width: 6),
              Text('${base.where(p.incluye).length}',
                  style: tc(12,
                      w: FontWeight.w700,
                      c: p == _pestana ? Colors.white70 : Marca.gris)),
            ]),
          ),
        ),
    ]);
    final buscador = SizedBox(
      width: angosto ? double.infinity : 280,
      child: TextField(
        controller: _buscar,
        onChanged: (_) => setState(() {}),
        style: tc(13.5),
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: Marca.fondo,
          prefixIcon:
              const Icon(Icons.search_rounded, size: 18, color: Marca.gris),
          hintText: 'Buscar unidad, partida o trabajador',
          hintStyle: tc(12.5, c: Marca.gris),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
        ),
      ),
    );
    final filtros = Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Padding(
              padding: EdgeInsets.only(right: 2),
              child: Icon(Icons.tune_rounded, size: 18, color: Marca.gris)),
          _filtro('Torre', _torre, base.map((r) => r.torre), (v) => _torre = v),
          _filtro('Piso', _piso, base.map((r) => r.piso), (v) => _piso = v),
          _filtro('Unidad / recinto', _unidad, base.map((r) => r.unidad),
              (v) => _unidad = v),
          _filtro('Partida', _partida, base.map((r) => r.partida),
              (v) => _partida = v),
          _filtro(
              'Trabajador',
              _trabajador,
              base.expand((r) => r.montosPorTrabajador.map((m) => m.nombre)),
              (v) => _trabajador = v),
          _filtro(
              'Cuadrilla', _cuadrilla, cuadrillas.keys, (v) => _cuadrilla = v,
              nombres: cuadrillas),
          if (_hayFiltros)
            TextButton(
                onPressed: _limpiar,
                child: Text('Limpiar',
                    style: tc(13, w: FontWeight.w600, c: Marca.naranja))),
        ]);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (angosto) ...[
          Text('Registros', style: tc(17, w: FontWeight.w700)),
          const SizedBox(height: 10),
          pestanas,
          const SizedBox(height: 10),
          buscador,
        ] else
          Row(children: [
            Text('Registros', style: tc(17, w: FontWeight.w700)),
            const SizedBox(width: 18),
            Expanded(child: pestanas),
            const SizedBox(width: 12),
            buscador,
          ]),
        const SizedBox(height: 14),
        filtros,
      ]),
    );
  }

  // Tabla ------------------------------------------------------------------------------------

  static const _cols = [3, 4, 4, 2, 4, 3, 3];

  Widget _tabla(
      List<RegistroProduccion> base, List<RegistroProduccion> l, bool angosto) {
    Widget enc(String t, int f, {bool der = false}) => Expanded(
          flex: f,
          child: Text(t.toUpperCase(),
              textAlign: der ? TextAlign.right : TextAlign.left,
              style: tc(11, w: FontWeight.w700, c: Marca.gris, ls: .5)),
        );
    final contrato =
        l.where((r) => !r.esExtra).fold<int>(0, (a, r) => a + r.montoClp);
    final extras =
        l.where((r) => r.esExtra).fold<int>(0, (a, r) => a + r.montoClp);
    Widget subtotal(String t, int v, {bool fuerte = false}) =>
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(t.toUpperCase(),
              style: tc(10.5, w: FontWeight.w700, c: Marca.gris, ls: .6)),
          const SizedBox(height: 2),
          Text(clp(v),
              style: tc(fuerte ? 20 : 15,
                  w: fuerte ? FontWeight.w800 : FontWeight.w600,
                  c: fuerte ? Marca.navy : Marca.tinta,
                  num: true)),
        ]);

    return Container(
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Marca.linea)),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _barraFiltros(base, angosto),
        if (l.isEmpty)
          Padding(
            padding: const EdgeInsets.all(32),
            child: Text('No hay registros con estos filtros.',
                textAlign: TextAlign.center, style: tc(14, c: Marca.gris)),
          )
        else if (angosto)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
            child: Column(children: [
              for (final r in l) _TarjetaRegistro(r, alTocar: () => _abrir(r))
            ]),
          )
        else ...[
          Container(
            color: fondoTablaUi,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
            child: Row(children: [
              enc('Unidad', _cols[0]),
              enc('Partida', _cols[1]),
              enc('Trabajador', _cols[2]),
              enc('Tipo', _cols[3]),
              enc('Entrega', _cols[4]),
              enc('Aprobación', _cols[5]),
              enc('Monto', _cols[6], der: true),
              const SizedBox(width: 28),
            ]),
          ),
          for (final r in l)
            _FilaRegistro(r,
                cuadrilla: _cuadrillas.porId(r.cuadrillaId)?.nombre,
                alTocar: () => _abrir(r)),
        ],
        Container(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
          decoration: const BoxDecoration(
              color: fondoTablaUi,
              border: Border(top: BorderSide(color: Marca.linea))),
          child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.end,
              runSpacing: 10,
              children: [
                Text('${l.length} ${l.length == 1 ? 'registro' : 'registros'}',
                    style: tc(13, c: Marca.gris)),
                Wrap(
                    spacing: 28,
                    crossAxisAlignment: WrapCrossAlignment.end,
                    children: [
                      subtotal('Contrato', contrato),
                      subtotal('Extras', extras),
                      subtotal('Total CLP', contrato + extras, fuerte: true),
                    ]),
              ]),
        ),
      ]),
    );
  }

  // Panel lateral ----------------------------------------------------------------------------

  Widget _lateral(List<RegistroProduccion> l) {
    final porTrab = ProduccionRepository.totalPorTrabajador(l).values.toList()
      ..sort((a, b) => b.monto.compareTo(a.monto));
    final max = porTrab.isEmpty
        ? 1
        : (porTrab.first.monto < 1 ? 1 : porTrab.first.monto);
    final porCuadrilla = <String, int>{};
    for (final r in l) {
      if (r.cuadrillaId != null) {
        porCuadrilla[r.cuadrillaId!] =
            (porCuadrilla[r.cuadrillaId!] ?? 0) + r.montoClp;
      }
    }
    final cuadrillas = _cuadrillas.todas;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SeccionUi(
        titulo: 'Por trabajador',
        accion: EnlaceUi('Ver liquidación',
            alTocar: () => Navigator.pushNamed(context, '/calidad_informes')),
        relleno: const EdgeInsets.fromLTRB(18, 0, 18, 6),
        child: porTrab.isEmpty
            ? Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text('Sin registros.', style: tc(13, c: Marca.gris)))
            : Column(children: [
                for (final t in porTrab.take(8))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Row(children: [
                      AvatarUi(t.nombre, radio: 14),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                Expanded(
                                    child: Text(t.nombre,
                                        overflow: TextOverflow.ellipsis,
                                        style: tc(13.5, w: FontWeight.w600))),
                                Text(clp(t.monto),
                                    style: tc(13.5,
                                        w: FontWeight.w700, num: true)),
                              ]),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(3),
                                child: LinearProgressIndicator(
                                    value: t.monto / max,
                                    minHeight: 5,
                                    backgroundColor: Marca.fondo,
                                    color: Marca.navyClaro),
                              ),
                            ]),
                      ),
                    ]),
                  ),
              ]),
      ),
      const SizedBox(height: 16),
      SeccionUi(
        titulo: 'Cuadrillas',
        accion: EnlaceUi('Crear cuadrilla',
            icono: Icons.group_add_outlined,
            alTocar: () => Navigator.pushNamed(context, '/calidad_cuadrillas')),
        relleno: const EdgeInsets.fromLTRB(18, 0, 18, 14),
        child: cuadrillas.isEmpty
            ? Text('Aún no hay cuadrillas.', style: tc(13, c: Marca.gris))
            : Column(children: [
                for (final (i, c) in cuadrillas.indexed) ...[
                  if (i > 0) const Divider(height: 22, color: Marca.linea),
                  Row(children: [
                    SizedBox(
                      width: 46,
                      height: 30,
                      child: Stack(children: [
                        for (final (j, m) in c.miembros.take(2).indexed)
                          Positioned(
                            left: j * 16.0,
                            child: Container(
                              decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: Colors.white, width: 2)),
                              child: AvatarUi(m.nombre, radio: 13),
                            ),
                          ),
                      ]),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(c.nombre, style: tc(13.5, w: FontWeight.w600)),
                            Text(
                                '${c.miembros.length} ${c.miembros.length == 1 ? 'persona' : 'personas'}',
                                style: tc(12, c: Marca.gris)),
                          ]),
                    ),
                    Text(clp(porCuadrilla[c.id] ?? 0),
                        style: tc(13.5, w: FontWeight.w700, num: true)),
                  ]),
                ],
              ]),
      ),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Marca.navy.withValues(alpha: .05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Marca.navy.withValues(alpha: .12)),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.info_outline_rounded,
              size: 18, color: Marca.navyClaro),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
                'Solo lo aprobado entra a la liquidación. Para entregar se pide foto del trabajo terminado.',
                style: tc(12.5, c: textoSuaveUi, w: FontWeight.w400)),
          ),
        ]),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_repo, _cuadrillas]),
      builder: (context, _) {
        final todos = _repo.todos;
        final base = _base(todos, _periodo.rango(DateTime.now()));
        final filtrados = _filtrar(base);
        final l = filtrados.where(_pestana.incluye).toList();
        final obras = {
          for (final r in todos) r.proyectoNombre: r.proyectoNombre
        };

        return ShellCalidad(
          activo: 'Avance y producción',
          migas: const ['Calidad', 'Avance y producción'],
          botonFlotante: MediaQuery.sizeOf(context).width < 760
              ? FloatingActionButton.extended(
                  onPressed: _nuevo,
                  backgroundColor: Marca.naranja,
                  foregroundColor: Colors.white,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Nuevo registro',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                )
              : null,
          child: LayoutBuilder(builder: (context, c) {
            final angosto = c.maxWidth < 760;
            final conLateral = c.maxWidth >= 1180;
            final margen = angosto ? 14.0 : 32.0;
            return SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 90),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CabeceraUi(
                      titulo: 'Avance y producción',
                      subtitulo:
                          'Partidas, extras y entregas de mano de obra para revisar y pagar.',
                      acciones: [
                        if (obras.length > 1)
                          SelectorOscuroUi<String?>(
                            icono: Icons.apartment_rounded,
                            valor: _obra,
                            opciones: {null: 'Todas las obras', ...obras},
                            alCambiar: (v) => setState(() => _obra = v),
                          ),
                        SegmentosOscurosUi<PeriodoProduccion>(
                          valor: _periodo,
                          opciones: {
                            for (final p in PeriodoProduccion.values)
                              p: p.etiqueta
                          },
                          alCambiar: (p) => setState(() => _periodo = p),
                        ),
                        botonClaroUi('Exportar', Icons.file_download_outlined,
                            () => _exportar(l)),
                        if (!angosto)
                          botonNaranjaUi(
                              'Nuevo registro', Icons.add_rounded, _nuevo),
                      ],
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(margen, 0, margen, 24),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Transform.translate(
                                offset: const Offset(0, -36),
                                child: _indicadores(base, todos)),
                            if (conLateral)
                              Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                        child: _tabla(filtrados, l, false)),
                                    const SizedBox(width: 20),
                                    SizedBox(width: 300, child: _lateral(l)),
                                  ])
                            else ...[
                              _tabla(filtrados, l, angosto),
                              const SizedBox(height: 16),
                              _lateral(l),
                            ],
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

class _FilaRegistro extends StatelessWidget {
  const _FilaRegistro(this.r, {required this.alTocar, this.cuadrilla});
  final RegistroProduccion r;
  final String? cuadrilla;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    const c = _PanelProduccionPageState._cols;
    final porAprobar = r.porAprobar;
    final trabajadores = r.montosPorTrabajador;
    final nombre = trabajadores.length > 1
        ? '${trabajadores.first.nombre} +${trabajadores.length - 1}'
        : r.trabajadorNombre;
    final fotos = [r.fotoEntrega, r.manifiesto, r.evidenciaExtra]
        .where((a) => a != null && !a.vacio)
        .length;
    return InkWell(
      onTap: alTocar,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          color:
              porAprobar ? Marca.naranja.withValues(alpha: .04) : Colors.white,
          border: Border(
            top: const BorderSide(color: Marca.linea),
            left: BorderSide(
                color: porAprobar ? Marca.naranja : Colors.transparent,
                width: 3),
          ),
        ),
        child: Row(children: [
          Expanded(
            flex: c[0],
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(r.unidad, style: tc(14.5, w: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(ubicacionDe(r),
                  overflow: TextOverflow.ellipsis,
                  style: tc(12, c: Marca.gris)),
            ]),
          ),
          Expanded(
            flex: c[1],
            child: Row(children: [
              Flexible(
                  child: Text(r.partida,
                      style: tc(14), overflow: TextOverflow.ellipsis)),
              if (fotos > 0) ...[
                const SizedBox(width: 6),
                const Icon(Icons.photo_camera_outlined,
                    size: 15, color: Marca.gris)
              ],
            ]),
          ),
          Expanded(
            flex: c[2],
            child: Row(children: [
              AvatarUi(trabajadores.first.nombre),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(nombre,
                          overflow: TextOverflow.ellipsis,
                          style: tc(14, w: FontWeight.w600)),
                      if (cuadrilla != null)
                        Text(cuadrilla!,
                            overflow: TextOverflow.ellipsis,
                            style: tc(12, c: Marca.gris)),
                    ]),
              ),
            ]),
          ),
          Expanded(
              flex: c[3],
              child: Align(
                  alignment: Alignment.centerLeft, child: tipoUi(r.esExtra))),
          Expanded(
              flex: c[4],
              child: Align(
                  alignment: Alignment.centerLeft,
                  child: PasosEntregaUi(r.pasoEntrega))),
          Expanded(
              flex: c[5],
              child: Align(
                  alignment: Alignment.centerLeft, child: aprobacionUi(r))),
          Expanded(
              flex: c[6],
              child: Text(clp(r.montoClp),
                  textAlign: TextAlign.right,
                  style: tc(15, w: FontWeight.w700, num: true))),
          const SizedBox(width: 8),
          const Icon(Icons.chevron_right_rounded, size: 20, color: Marca.gris),
        ]),
      ),
    );
  }
}

class _TarjetaRegistro extends StatelessWidget {
  const _TarjetaRegistro(this.r, {required this.alTocar});
  final RegistroProduccion r;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final t = r.montosPorTrabajador;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: alTocar,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: r.porAprobar
                      ? Marca.naranja.withValues(alpha: .5)
                      : Marca.linea),
            ),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(r.unidad,
                                  style: tc(15.5, w: FontWeight.w800)),
                              tipoUi(r.esExtra),
                            ]),
                        const SizedBox(height: 3),
                        Text(
                            [r.partida, ubicacionDe(r)]
                                .where((s) => s.isNotEmpty)
                                .join(' · '),
                            style: tc(12.5, c: Marca.gris),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                      ]),
                ),
                const SizedBox(width: 8),
                Text(clp(r.montoClp),
                    style: tc(16, w: FontWeight.w800, num: true)),
              ]),
              const Padding(
                  padding: EdgeInsets.symmetric(vertical: 11),
                  child: Divider(height: 1, color: Marca.linea)),
              Row(children: [
                AvatarUi(t.first.nombre, radio: 12),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                      t.length > 1
                          ? '${t.first.nombre} +${t.length - 1}'
                          : r.trabajadorNombre,
                      overflow: TextOverflow.ellipsis,
                      style: tc(13, w: FontWeight.w600)),
                ),
                if (r.porAprobar ||
                    r.aprobacion != AprobacionProduccion.sinRevisar)
                  aprobacionUi(r)
                else
                  PasosEntregaUi(r.pasoEntrega, compacto: true),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Formulario de alta de un registro de producción.
class NuevoRegistroProduccion extends StatefulWidget {
  const NuevoRegistroProduccion(
      {super.key,
      required this.proyectos,
      required this.trabajadores,
      required this.id,
      this.autor});

  final List<({String id, String nombre})> proyectos;
  final List<TrabajadorAsignable> trabajadores;
  final String id;
  final String? autor;

  @override
  State<NuevoRegistroProduccion> createState() =>
      _NuevoRegistroProduccionState();
}

class _NuevoRegistroProduccionState extends State<NuevoRegistroProduccion> {
  final _form = GlobalKey<FormState>();
  final _torre = TextEditingController();
  final _piso = TextEditingController();
  final _unidad = TextEditingController();
  final _partida = TextEditingController();
  final _monto = TextEditingController();
  String? _proyectoId;
  String? _trabajadorId;
  String? _cuadrillaId;
  bool _comun = false;
  bool _extra = false;

  @override
  void initState() {
    super.initState();
    if (widget.proyectos.isNotEmpty) _proyectoId = widget.proyectos.first.id;
  }

  @override
  void dispose() {
    for (final c in [_torre, _piso, _unidad, _partida, _monto]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _requerido(String? v) =>
      (v ?? '').trim().isEmpty ? 'Obligatorio' : null;

  void _guardar() {
    if (!_form.currentState!.validate()) return;
    final p = widget.proyectos.firstWhere((p) => p.id == _proyectoId,
        orElse: () => (id: 'proyecto-general', nombre: 'Obra'));
    final t = widget.trabajadores.firstWhere((t) => t.id == _trabajadorId);
    Navigator.pop(
      context,
      RegistroProduccion(
        id: widget.id,
        proyectoId: p.id,
        proyectoNombre: p.nombre,
        torre: _torre.text.trim(),
        piso: _piso.text.trim(),
        unidad: _unidad.text.trim(),
        esRecintoComun: _comun,
        partida: _partida.text.trim(),
        trabajadorId: t.id,
        trabajadorNombre: t.nombre,
        montoClp: int.parse(_monto.text),
        esExtra: _extra,
        fechaRegistro: DateTime.now(),
        registradoPor: widget.autor,
        cuadrillaId: _cuadrillaId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cuadrillas = CuadrillasRepository.instance.todas;
    Widget fila(List<Widget> hijos) =>
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (var i = 0; i < hijos.length; i++) ...[
            if (i > 0) const SizedBox(width: 12),
            Expanded(child: hijos[i])
          ],
        ]);
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Nuevo registro de producción',
                    style: tc(20, w: FontWeight.w700)),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _proyectoId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Obra'),
                  items: [
                    for (final p in widget.proyectos)
                      DropdownMenuItem(value: p.id, child: Text(p.nombre))
                  ],
                  onChanged: (v) => setState(() => _proyectoId = v),
                ),
                const SizedBox(height: 12),
                fila([
                  TextFormField(
                      controller: _torre,
                      decoration:
                          const InputDecoration(labelText: 'Torre o edificio')),
                  TextFormField(
                      controller: _piso,
                      decoration: const InputDecoration(labelText: 'Piso')),
                ]),
                const SizedBox(height: 4),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _comun,
                  onChanged: (v) => setState(() => _comun = v),
                  title: const Text(
                      'Recinto común (hall, pasillo, escalera, etc.)'),
                ),
                TextFormField(
                  controller: _unidad,
                  validator: _requerido,
                  decoration: InputDecoration(
                      labelText:
                          _comun ? 'Recinto común' : 'Departamento o casa'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                    controller: _partida,
                    validator: _requerido,
                    decoration: const InputDecoration(labelText: 'Partida')),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _trabajadorId,
                  isExpanded: true,
                  validator: (v) => v == null ? 'Elige el trabajador' : null,
                  decoration: const InputDecoration(
                      labelText: 'Trabajador responsable (RR.HH.)'),
                  items: [
                    for (final t in widget.trabajadores)
                      DropdownMenuItem(
                          value: t.id,
                          child:
                              Text(t.nombre, overflow: TextOverflow.ellipsis))
                  ],
                  onChanged: (v) => setState(() {
                    _trabajadorId = v;
                    _cuadrillaId ??= v == null
                        ? null
                        : CuadrillasRepository.instance.deTrabajador(v)?.id;
                  }),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  key: ValueKey('cuadrilla-$_cuadrillaId'),
                  initialValue: _cuadrillaId,
                  isExpanded: true,
                  decoration:
                      const InputDecoration(labelText: 'Cuadrilla (opcional)'),
                  items: [
                    const DropdownMenuItem<String?>(
                        value: null, child: Text('Sin cuadrilla')),
                    for (final c in cuadrillas)
                      DropdownMenuItem<String?>(
                          value: c.id, child: Text(c.nombre)),
                  ],
                  onChanged: (v) => setState(() => _cuadrillaId = v),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _monto,
                  validator: _requerido,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                      labelText: 'Monto (CLP)', prefixText: '\$ '),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _extra,
                  onChanged: (v) => setState(() => _extra = v),
                  title: const Text('Es un trabajo extra'),
                  subtitle: const Text(
                      'Fuera del contrato. Adjunta una foto de respaldo para que salga en el pago.'),
                ),
                const SizedBox(height: 12),
                BotonMarca(
                    texto: 'Agregar',
                    icono: Icons.check_rounded,
                    onPressed: _guardar),
              ]),
        ),
      ),
    );
  }
}
