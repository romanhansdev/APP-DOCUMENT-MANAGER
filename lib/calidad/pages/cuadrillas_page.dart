import 'package:flutter/material.dart';

import '../../core/marca/marca.dart';
import '../data/calidad_session.dart';
import '../data/periodo_produccion.dart';
import '../data/trabajadores_calidad.dart';
import '../models/cuadrilla_model.dart';
import '../models/produccion_model.dart';
import '../repositories/cuadrillas_repository.dart';
import '../repositories/produccion_repository.dart';
import '../repositories/proyectos_calidad_repository.dart';
import '../services/adjuntos_produccion.dart';
import '../widgets/foto_evidencia.dart';
import '../widgets/shell_calidad.dart';
import '../widgets/ui_calidad.dart';
import 'entrega_partida_page.dart';
import 'panel_produccion_page.dart' show ubicacionDe;

/// Control de cuadrillas: equipos, partidas de cada trabajador y reparto del monto.
class CuadrillasPage extends StatefulWidget {
  const CuadrillasPage({super.key});

  @override
  State<CuadrillasPage> createState() => _CuadrillasPageState();
}

class _CuadrillasPageState extends State<CuadrillasPage> {
  final _repo = CuadrillasRepository.instance;
  final _prod = ProduccionRepository.instance;
  PeriodoProduccion _periodo = PeriodoProduccion.todo;
  String? _torre;
  final Set<String> _abiertas = {};
  String? _seleccion;

  String? get _autor => CalidadSession.instance.usuarioActivo?.nombre;

  void _avisar(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _editar([Cuadrilla? c]) async {
    final res =
        await showDialog<({String nombre, List<MiembroCuadrilla> miembros})>(
      context: context,
      builder: (_) => _DialogoCuadrilla(cuadrilla: c),
    );
    if (res == null) return;
    try {
      if (c == null) {
        final proyecto =
            ProyectosCalidadRepository.instance.todos.firstOrNull?.id ??
                'proyecto-general';
        final nueva = _repo.crear(
            proyectoId: proyecto, nombre: res.nombre, miembros: res.miembros);
        setState(() => _abiertas.add(nueva.id));
        _avisar('Cuadrilla creada.');
      } else {
        _repo.actualizar(c.id, nombre: res.nombre, miembros: res.miembros);
        _avisar('Cuadrilla actualizada.');
      }
    } on ReglaProduccion catch (e) {
      _avisar(e.mensaje);
    }
  }

  Future<void> _desactivar(Cuadrilla c) async {
    final ok = await confirmar(
      context,
      titulo: 'Desactivar ${c.nombre}',
      texto:
          'La cuadrilla deja de aparecer para nuevos registros. Sus partidas y pagos se conservan.',
      boton: 'Desactivar',
    );
    if (ok) _repo.desactivar(c.id);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_repo, _prod]),
      builder: (context, _) {
        final rango = _periodo.rango(DateTime.now());
        final registros = _prod.todos
            .where((r) =>
                enRango(r.fechaRegistro, rango) &&
                (_torre == null || r.torre == _torre))
            .toList();
        final cuadrillas = _repo.todas;
        final conCuadrilla = registros
            .where((r) =>
                r.cuadrillaId != null && _repo.porId(r.cuadrillaId) != null)
            .toList();
        final trabajadores = {
          for (final c in cuadrillas) ...c.miembros.map((m) => m.trabajadorId)
        };
        final entregadas = conCuadrilla.where((r) => r.entregado).length;
        final enProceso = conCuadrilla
            .where((r) => r.estadoEntrega == EstadoEntregaProduccion.enProceso)
            .length;
        final avance =
            conCuadrilla.isEmpty ? 0.0 : entregadas / conCuadrilla.length;
        final torres = {
          for (final r in _prod.todos)
            if (r.torre.isNotEmpty) r.torre: 'Torre ${r.torre}'
        };
        final sel = _seleccion == null ? null : _prod.porId(_seleccion!);
        if (_abiertas.isEmpty && cuadrillas.isNotEmpty) {
          _abiertas.add(cuadrillas.first.id);
        }

        return ShellCalidad(
          activo: 'Cuadrillas',
          migas: const ['Calidad', 'Cuadrillas'],
          child: LayoutBuilder(builder: (context, c) {
            final angosto = c.maxWidth < 760;
            final conDetalle = c.maxWidth >= 1150;
            final margen = angosto ? 14.0 : 32.0;
            final lista = Column(children: [
              if (cuadrillas.isEmpty)
                SeccionUi(
                  titulo: 'Aún no hay cuadrillas',
                  icono: Icons.groups_2_outlined,
                  child: Text(
                      'Crea una cuadrilla con sus trabajadores para ver su producción y repartir los montos.',
                      style: tc(14, c: Marca.gris)),
                ),
              for (final cu in cuadrillas) ...[
                _TarjetaCuadrilla(
                  cuadrilla: cu,
                  registros: conCuadrilla
                      .where((r) => r.cuadrillaId == cu.id)
                      .toList(),
                  abierta: _abiertas.contains(cu.id),
                  seleccion: _seleccion,
                  alAlternar: () => setState(() => _abiertas.contains(cu.id)
                      ? _abiertas.remove(cu.id)
                      : _abiertas.add(cu.id)),
                  alElegir: (r) {
                    if (conDetalle) {
                      setState(() => _seleccion = r.id);
                    } else {
                      Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) =>
                                  EntregaPartidaPage(registroId: r.id)));
                    }
                  },
                  alEditar: () => _editar(cu),
                  alDesactivar: () => _desactivar(cu),
                ),
                const SizedBox(height: 14),
              ],
              if (registros.length > conCuadrilla.length)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                      color: Marca.naranja.withValues(alpha: .07),
                      borderRadius: BorderRadius.circular(12)),
                  child: Row(children: [
                    const Icon(Icons.info_outline_rounded,
                        color: Marca.naranja, size: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${registros.length - conCuadrilla.length} partidas del período no tienen cuadrilla. Asígnala desde la entrega de cada partida.',
                        style: tc(13, c: textoSuaveUi),
                      ),
                    ),
                  ]),
                ),
            ]);

            return SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 40),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CabeceraUi(
                      titulo: 'Control de cuadrillas',
                      subtitulo:
                          'Equipos, trabajadores, partidas asignadas y reparto del monto.',
                      acciones: [
                        SegmentosOscurosUi<PeriodoProduccion>(
                          valor: _periodo,
                          opciones: {
                            for (final p in PeriodoProduccion.values)
                              p: p.etiqueta
                          },
                          alCambiar: (p) => setState(() => _periodo = p),
                        ),
                        if (torres.length > 1)
                          SelectorOscuroUi<String?>(
                            icono: Icons.domain_rounded,
                            valor: _torre,
                            opciones: {null: 'Todas las torres', ...torres},
                            alCambiar: (v) => setState(() => _torre = v),
                          ),
                        botonNaranjaUi('Nueva cuadrilla',
                            Icons.group_add_outlined, () => _editar()),
                      ],
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(margen, 0, margen, 0),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Transform.translate(
                              offset: const Offset(0, -36),
                              child: FilaKpiUi(hijos: [
                                KpiUi(
                                    titulo: 'Trabajadores',
                                    valor: '${trabajadores.length}',
                                    pie: Text(
                                        'en ${cuadrillas.length} cuadrillas',
                                        style: tc(12.5, c: Marca.gris))),
                                KpiUi(
                                  titulo: 'Producción de cuadrillas',
                                  valor: clp(conCuadrilla.fold(
                                      0, (s, r) => s + r.montoClp)),
                                  pie: Text(
                                      _periodo == PeriodoProduccion.todo
                                          ? 'Desde el inicio'
                                          : 'Este período (${_periodo.etiqueta.toLowerCase()})',
                                      style: tc(12.5, c: Marca.gris)),
                                ),
                                KpiUi(
                                  titulo: 'Partidas asignadas',
                                  valor: '${conCuadrilla.length}',
                                  pie: Text(
                                      '$entregadas entregadas · $enProceso en proceso · ${conCuadrilla.length - entregadas - enProceso} pendientes',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: tc(12.5, c: Marca.gris)),
                                ),
                                KpiUi(
                                  titulo: 'Avance general',
                                  valor: '${(avance * 100).round()}%',
                                  derecha:
                                      AnilloUi(fraccion: avance, tamano: 44),
                                  pie: BarraProporcionUi(
                                      fraccion: avance,
                                      color: verdeUi,
                                      texto:
                                          '$entregadas de ${conCuadrilla.length} partidas'),
                                ),
                              ]),
                            ),
                            if (conDetalle)
                              Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(child: lista),
                                    const SizedBox(width: 20),
                                    SizedBox(
                                        width: 400,
                                        child: _DetallePartida(
                                            registro: sel,
                                            autor: _autor,
                                            alCerrar: () => setState(
                                                () => _seleccion = null))),
                                  ])
                            else
                              lista,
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

class _TarjetaCuadrilla extends StatelessWidget {
  const _TarjetaCuadrilla({
    required this.cuadrilla,
    required this.registros,
    required this.abierta,
    required this.seleccion,
    required this.alAlternar,
    required this.alElegir,
    required this.alEditar,
    required this.alDesactivar,
  });

  final Cuadrilla cuadrilla;
  final List<RegistroProduccion> registros;
  final bool abierta;
  final String? seleccion;
  final VoidCallback alAlternar, alEditar, alDesactivar;
  final ValueChanged<RegistroProduccion> alElegir;

  @override
  Widget build(BuildContext context) {
    final total = registros.fold<int>(0, (s, r) => s + r.montoClp);
    return Container(
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Marca.linea)),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        InkWell(
          onTap: alAlternar,
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 16, 8, 16),
            decoration: BoxDecoration(
                border: Border(
                    left: BorderSide(
                        color: abierta ? Marca.naranja : Colors.transparent,
                        width: 3))),
            child: Row(children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                    color: Marca.navy.withValues(alpha: .07),
                    borderRadius: BorderRadius.circular(11)),
                child: const Icon(Icons.groups_2_outlined,
                    color: Marca.navy, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(cuadrilla.nombre, style: tc(16, w: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(
                        '${cuadrilla.miembros.length} ${cuadrilla.miembros.length == 1 ? 'trabajador' : 'trabajadores'} · ${registros.length} partidas',
                        style: tc(12.5, c: Marca.gris),
                      ),
                    ]),
              ),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('PRODUCCIÓN',
                    style: tc(10, w: FontWeight.w700, c: Marca.gris, ls: .6)),
                Text(clp(total),
                    style:
                        tc(19, w: FontWeight.w800, c: Marca.navy, num: true)),
              ]),
              PopupMenuButton<String>(
                tooltip: 'Opciones',
                onSelected: (v) => v == 'editar' ? alEditar() : alDesactivar(),
                itemBuilder: (_) => const [
                  PopupMenuItem(
                      value: 'editar',
                      child: Text('Editar nombre y trabajadores')),
                  PopupMenuItem(
                      value: 'desactivar', child: Text('Desactivar cuadrilla')),
                ],
                icon: const Icon(Icons.more_vert_rounded, color: Marca.gris),
              ),
              Icon(
                  abierta
                      ? Icons.expand_less_rounded
                      : Icons.expand_more_rounded,
                  color: Marca.gris),
            ]),
          ),
        ),
        if (abierta)
          for (final m in cuadrilla.miembros) ...[
            Builder(builder: (context) {
              final suyas = [
                for (final r in registros)
                  for (final x in r.montosPorTrabajador)
                    if (x.trabajadorId == m.trabajadorId)
                      (r: r, monto: x.monto, pct: x.porcentaje),
              ];
              return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
                      decoration: const BoxDecoration(
                          color: fondoTablaUi,
                          border: Border(top: BorderSide(color: Marca.linea))),
                      child: Row(children: [
                        AvatarUi(m.nombre),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(m.nombre,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: tc(14, w: FontWeight.w700)),
                                Text('${suyas.length} partidas',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: tc(12.5, c: Marca.gris)),
                              ]),
                        ),
                        const SizedBox(width: 8),
                        Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text('Total', style: tc(11.5, c: Marca.gris)),
                              Text(clp(suyas.fold(0, (s, x) => s + x.monto)),
                                  style:
                                      tc(14.5, w: FontWeight.w800, num: true)),
                            ]),
                      ]),
                    ),
                    for (final x in suyas)
                      InkWell(
                        onTap: () => alElegir(x.r),
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(20, 11, 12, 11),
                          decoration: BoxDecoration(
                            color: x.r.id == seleccion
                                ? Marca.naranja.withValues(alpha: .05)
                                : Colors.white,
                            border: const Border(
                                top: BorderSide(color: Marca.linea)),
                          ),
                          child: LayoutBuilder(builder: (context, c) {
                            final angosto = c.maxWidth < 560;
                            return Row(children: [
                              if (!angosto) const SizedBox(width: 40),
                              SizedBox(
                                  width: 70,
                                  child: Text(x.r.unidad,
                                      overflow: TextOverflow.ellipsis,
                                      style: tc(13.5, w: FontWeight.w700))),
                              Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(x.r.partida,
                                          overflow: TextOverflow.ellipsis,
                                          style: tc(13.5)),
                                      if (x.pct < 100)
                                        Text(
                                            '${x.pct}% de ${clp(x.r.montoClp)}',
                                            style: tc(11.5, c: Marca.gris)),
                                    ]),
                              ),
                              if (!angosto)
                                SizedBox(
                                    width: 150,
                                    child: PasosEntregaUi(x.r.pasoEntrega,
                                        compacto: true)),
                              SizedBox(
                                  width: 96,
                                  child: Text(clp(x.monto),
                                      textAlign: TextAlign.right,
                                      style: tc(14,
                                          w: FontWeight.w700, num: true))),
                              const SizedBox(width: 8),
                              Icon(Icons.chevron_right_rounded,
                                  size: 20,
                                  color: x.r.id == seleccion
                                      ? Marca.naranja
                                      : Marca.gris),
                            ]);
                          }),
                        ),
                      ),
                  ]);
            }),
          ],
      ]),
    );
  }
}

class _DetallePartida extends StatelessWidget {
  const _DetallePartida(
      {required this.registro, required this.alCerrar, this.autor});
  final RegistroProduccion? registro;
  final VoidCallback alCerrar;
  final String? autor;

  @override
  Widget build(BuildContext context) {
    final r = registro;
    final decoracion = BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: Marca.linea),
      boxShadow: [
        BoxShadow(
            color: Marca.navy.withValues(alpha: .06),
            blurRadius: 20,
            offset: const Offset(0, 6))
      ],
    );
    if (r == null) {
      return Container(
        decoration: decoracion,
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          const Icon(Icons.touch_app_outlined, size: 34, color: Marca.gris),
          const SizedBox(height: 10),
          Text('Elige una partida para ver su detalle, reparto y fotos.',
              textAlign: TextAlign.center, style: tc(13.5, c: Marca.gris)),
        ]),
      );
    }
    Widget fila(String k, String v, {bool fuerte = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(children: [
            SizedBox(width: 120, child: Text(k, style: tc(13, c: Marca.gris))),
            Expanded(
                child: Text(v,
                    style: tc(fuerte ? 15 : 13.5,
                        w: fuerte ? FontWeight.w800 : FontWeight.w600,
                        num: fuerte))),
          ]),
        );
    final estado = switch (r.pasoEntrega) {
      2 => ('Entregada', verdeUi),
      1 => ('En ejecución', azulUi),
      _ => ('Pendiente', Marca.gris)
    };
    final editable = r.aprobacion != AprobacionProduccion.aprobado;
    return Container(
      decoration: decoracion,
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Flexible(
              child: Text('Partida ${r.unidad}',
                  overflow: TextOverflow.ellipsis,
                  style: tc(17, w: FontWeight.w800))),
          const SizedBox(width: 10),
          EtiquetaUi(estado.$1, estado.$2),
          const Spacer(),
          IconButton(
              tooltip: 'Cerrar',
              onPressed: alCerrar,
              icon:
                  const Icon(Icons.close_rounded, color: Marca.gris, size: 20)),
        ]),
        const SizedBox(height: 6),
        fila('Partida', r.partida),
        fila('Ubicación', ubicacionDe(r).isEmpty ? r.unidad : ubicacionDe(r)),
        fila('Monto total', clp(r.montoClp), fuerte: true),
        const SizedBox(height: 12),
        Row(children: [
          Text('Reparto del monto', style: tc(14.5, w: FontWeight.w700)),
          const Spacer(),
          if (editable)
            EnlaceUi('Editar',
                icono: Icons.edit_outlined,
                alTocar: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => EntregaPartidaPage(registroId: r.id)))),
        ]),
        const SizedBox(height: 6),
        for (final m in r.montosPorTrabajador)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 9),
            decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Marca.linea))),
            child: Row(children: [
              AvatarUi(m.nombre, radio: 13),
              const SizedBox(width: 10),
              Expanded(
                  child: Text(m.nombre,
                      overflow: TextOverflow.ellipsis,
                      style: tc(13.5, w: FontWeight.w600))),
              Text('${m.porcentaje} %',
                  style: tc(13, w: FontWeight.w700, num: true)),
              SizedBox(
                  width: 90,
                  child: Text(clp(m.monto),
                      textAlign: TextAlign.right,
                      style: tc(14, w: FontWeight.w700, num: true))),
            ]),
          ),
        Container(
          margin: const EdgeInsets.only(top: 6),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: verdeUi.withValues(alpha: .07),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: verdeUi.withValues(alpha: .25))),
          child: Row(children: [
            const Icon(Icons.check_circle_rounded, color: verdeUi, size: 18),
            const SizedBox(width: 8),
            Expanded(
                child: Text('100% asignado',
                    style: tc(13, w: FontWeight.w700, c: verdeUi))),
            Text('Por asignar ', style: tc(12.5, c: Marca.gris)),
            Text(clp(0), style: tc(13, w: FontWeight.w700, num: true)),
          ]),
        ),
        const SizedBox(height: 16),
        Text('Evidencias', style: tc(14.5, w: FontWeight.w700)),
        const SizedBox(height: 10),
        Row(children: [
          for (final (i, (t, a)) in [
            ('Terminado', r.fotoEntrega),
            ('Manifiesto', r.manifiesto),
            if (r.esExtra) ('Extra', r.evidenciaExtra)
          ].indexed) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: FotoEvidenciaCalidad(
                titulo: t,
                color: Marca.navy,
                icono: Icons.photo_outlined,
                path: a?.path,
                base64: a?.base64,
                archivoId: a?.archivoId,
                alto: 90,
                textoAgregar: 'Sin foto',
              ),
            ),
          ],
        ]),
        const SizedBox(height: 16),
        if (!r.entregado && editable)
          botonLlenoUi('Marcar como entregada', Icons.task_alt_rounded,
              () async {
            final a = await elegirAdjuntoProduccion(
                context, 'Foto del trabajo terminado');
            if (a == null) return;
            try {
              ProduccionRepository.instance.entregar(r.id, a, autor: autor);
            } on ReglaProduccion catch (e) {
              if (context.mounted) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(e.mensaje)));
              }
            }
          }, color: verdeUi),
        const SizedBox(height: 8),
        botonBordeUi(
            'Abrir entrega completa',
            Icons.open_in_new_rounded,
            () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => EntregaPartidaPage(registroId: r.id)))),
      ]),
    );
  }
}

/// Crear o editar una cuadrilla: nombre y trabajadores de RR.HH.
class _DialogoCuadrilla extends StatefulWidget {
  const _DialogoCuadrilla({this.cuadrilla});
  final Cuadrilla? cuadrilla;

  @override
  State<_DialogoCuadrilla> createState() => _DialogoCuadrillaState();
}

class _DialogoCuadrillaState extends State<_DialogoCuadrilla> {
  late final _nombre =
      TextEditingController(text: widget.cuadrilla?.nombre ?? '');
  final _buscar = TextEditingController();
  late final Map<String, String> _elegidos = {
    for (final m in widget.cuadrilla?.miembros ?? const <MiembroCuadrilla>[])
      m.trabajadorId: m.nombre
  };

  @override
  void dispose() {
    _nombre.dispose();
    _buscar.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _buscar.text.trim().toLowerCase();
    final todos = <String, String>{
      ..._elegidos,
      for (final t in trabajadoresAsignables()) t.id: t.nombre
    };
    final lista = todos.entries
        .where((e) => q.isEmpty || e.value.toLowerCase().contains(q))
        .toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    return AlertDialog(
      title: Text(widget.cuadrilla == null
          ? 'Nueva cuadrilla'
          : 'Editar ${widget.cuadrilla!.nombre}'),
      content: SizedBox(
        width: 440,
        height: 440,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextField(
              controller: _nombre,
              decoration: const InputDecoration(
                  labelText: 'Nombre (por ejemplo, Equipo 01 · Los Selmer)')),
          const SizedBox(height: 12),
          TextField(
            controller: _buscar,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search_rounded),
                hintText: 'Buscar trabajador',
                isDense: true),
          ),
          const SizedBox(height: 8),
          Text('${_elegidos.length} elegidos', style: tc(12.5, c: Marca.gris)),
          Expanded(
            child: lista.isEmpty
                ? Center(
                    child: Text('No hay trabajadores en RR.HH. con ese nombre.',
                        style: tc(13, c: Marca.gris)))
                : ListView(children: [
                    for (final e in lista)
                      CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        value: _elegidos.containsKey(e.key),
                        onChanged: (v) => setState(() => v == true
                            ? _elegidos[e.key] = e.value
                            : _elegidos.remove(e.key)),
                        title: Text(
                          e.value,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        secondary: AvatarUi(e.value, radio: 14),
                      ),
                  ]),
          ),
        ]),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar')),
        FilledButton(
          onPressed: _nombre.text.trim().isEmpty || _elegidos.isEmpty
              ? null
              : () => Navigator.pop(context, (
                    nombre: _nombre.text,
                    miembros: [
                      for (final e in _elegidos.entries)
                        MiembroCuadrilla(trabajadorId: e.key, nombre: e.value)
                    ],
                  )),
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
