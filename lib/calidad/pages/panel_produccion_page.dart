import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/marca/marca.dart';
import '../../core/marca/ui_marca.dart';
import '../data/calidad_session.dart';
import '../data/trabajadores_calidad.dart';
import '../models/equipo_produccion_model.dart';
import '../models/produccion_model.dart';
import '../repositories/equipos_produccion_repository.dart';
import '../repositories/produccion_repository.dart';
import '../repositories/proyectos_calidad_repository.dart';
import '../services/evidencias_calidad.dart';
import '../widgets/foto_evidencia.dart';

/// Formato CLP con punto de miles: 195000 → $195.000.
String clp(int v) =>
    '\$${v.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => '.')}';

enum _Periodo { todo, semana, mes }

extension on _Periodo {
  String get etiqueta => switch (this) {
        _Periodo.todo => 'Todo',
        _Periodo.semana => 'Esta semana',
        _Periodo.mes => 'Este mes'
      };
}

/// 02 · Panel de avance y producción.
///
/// Filtros por obra, torre, piso, unidad o recinto, partida, trabajador y período. Cada registro
/// lleva monto CLP, contrato o extra y estado. En el detalle: foto de respaldo del extra,
/// foto del trabajo terminado y manifiesto firmado al entregar, y la aprobación aparte.
class PanelProduccionPage extends StatefulWidget {
  const PanelProduccionPage({super.key});

  @override
  State<PanelProduccionPage> createState() => _PanelProduccionPageState();
}

class _PanelProduccionPageState extends State<PanelProduccionPage> {
  final _repo = ProduccionRepository.instance;
  final _equipos = EquiposProduccionRepository.instance;
  String? _obra, _torre, _piso, _unidad, _partida, _trabajador;
  String? _equipoId;
  _Periodo _periodo = _Periodo.todo;
  String? _seleccionado;
  bool _trabajando = false;

  CalidadSession get _sesion => CalidadSession.instance;
  String? get _autor => _sesion.usuarioActivo?.nombre;

  void _avisar(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  void _accion(void Function() f, [String? ok]) {
    try {
      f();
      if (ok != null) _avisar(ok);
    } on ReglaProduccion catch (e) {
      _avisar(e.mensaje);
    }
  }

  bool _enPeriodo(DateTime f) {
    final hoy = DateTime.now();
    return switch (_periodo) {
      _Periodo.todo => true,
      _Periodo.semana => !f.isBefore(DateTime(hoy.year, hoy.month, hoy.day)
          .subtract(Duration(days: hoy.weekday - 1))),
      _Periodo.mes => f.year == hoy.year && f.month == hoy.month,
    };
  }

  List<RegistroProduccion> _filtrados(List<RegistroProduccion> todos) {
    final integrantes = _equipoId == null
        ? null
        : _equipos.porId(_equipoId!)?.trabajadorIds.toSet();
    return todos
        .where((r) =>
            (_obra == null || r.proyectoNombre == _obra) &&
            (_torre == null || r.torre == _torre) &&
            (_piso == null || r.piso == _piso) &&
            (_unidad == null || r.unidad == _unidad) &&
            (_partida == null || r.partida == _partida) &&
            (_trabajador == null || r.trabajadorNombre == _trabajador) &&
            (integrantes == null || integrantes.contains(r.trabajadorId)) &&
            _enPeriodo(r.fechaRegistro))
        .toList();
  }

  Future<AdjuntoProduccion?> _foto(String titulo) async {
    final f = await EvidenciasCalidad.instance.elegir(context, titulo: titulo);
    if (f == null) return null;
    setState(() => _trabajando = true);
    final g = await EvidenciasCalidad.instance.guardar(f);
    if (mounted) setState(() => _trabajando = false);
    return AdjuntoProduccion(
        path: g.path,
        base64: g.base64,
        archivoId: g.archivoId,
        fecha: DateTime.now());
  }

  Future<String?> _pedirMotivo() async {
    final c = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rechazar partida'),
        content: TextField(
            controller: c,
            autofocus: true,
            maxLines: 3,
            decoration: const InputDecoration(hintText: 'Motivo')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, c.text),
              child: const Text('Rechazar')),
        ],
      ),
    );
  }

  // Filtros --------------------------------------------------------------------------------

  Widget _filtro(String etiqueta, String? valor, Iterable<String> opciones,
      ValueChanged<String?> cambiar) {
    final lista = opciones.where((e) => e.isNotEmpty).toSet().toList()..sort();
    return SizedBox(
      width: 170,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(etiqueta,
            style: const TextStyle(
                fontSize: 12, color: Marca.gris, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        DropdownButtonFormField<String?>(
          key: ValueKey('$etiqueta-$valor-${lista.length}'),
          initialValue: lista.contains(valor) ? valor : null,
          isExpanded: true,
          items: [
            const DropdownMenuItem<String?>(value: null, child: Text('Todos')),
            for (final o in lista)
              DropdownMenuItem<String?>(
                  value: o, child: Text(o, overflow: TextOverflow.ellipsis)),
          ],
          onChanged: (v) => setState(() => cambiar(v)),
        ),
      ]),
    );
  }

  Widget _filtros(List<RegistroProduccion> todos) =>
      Wrap(spacing: 12, runSpacing: 12, children: [
        _filtro('Obra', _obra, todos.map((r) => r.proyectoNombre),
            (v) => _obra = v),
        _filtro('Torre', _torre, todos.map((r) => r.torre), (v) => _torre = v),
        _filtro('Piso', _piso, todos.map((r) => r.piso), (v) => _piso = v),
        _filtro('Unidad / recinto', _unidad, todos.map((r) => r.unidad),
            (v) => _unidad = v),
        _filtro('Partida', _partida, todos.map((r) => r.partida),
            (v) => _partida = v),
        _filtro('Trabajador', _trabajador, todos.map((r) => r.trabajadorNombre),
            (v) {
          _trabajador = v;
          if (v != null) _equipoId = null;
        }),
        _filtroEquipo(),
        SizedBox(
          width: 170,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Equipos',
                  style: TextStyle(
                      fontSize: 12,
                      color: Marca.gris,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              OutlinedButton.icon(
                onPressed: _crearEquipo,
                icon: const Icon(Icons.group_add_outlined),
                label: const Text('Crear equipo'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          width: 170,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Período',
                style: TextStyle(
                    fontSize: 12,
                    color: Marca.gris,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            DropdownButtonFormField<_Periodo>(
              initialValue: _periodo,
              isExpanded: true,
              items: [
                for (final p in _Periodo.values)
                  DropdownMenuItem(value: p, child: Text(p.etiqueta))
              ],
              onChanged: (v) => setState(() => _periodo = v ?? _Periodo.todo),
            ),
          ]),
        ),
      ]);

  Widget _filtroEquipo() {
    final equipos = _equipos.todos
        .where((equipo) =>
            _obra == null || equipo.obra == null || equipo.obra == _obra)
        .toList();
    final ids = equipos.map((equipo) => equipo.id).toSet();
    return SizedBox(
      width: 170,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Equipo',
              style: TextStyle(
                  fontSize: 12,
                  color: Marca.gris,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          DropdownButtonFormField<String?>(
            key: ValueKey('equipo-$_equipoId-${equipos.length}'),
            initialValue: ids.contains(_equipoId) ? _equipoId : null,
            isExpanded: true,
            items: [
              const DropdownMenuItem<String?>(
                  value: null, child: Text('Todos')),
              for (final equipo in equipos)
                DropdownMenuItem<String?>(
                  value: equipo.id,
                  child: Text(
                      '${equipo.nombre} (${equipo.trabajadorIds.length})',
                      overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (id) => setState(() {
              _equipoId = id;
              if (id != null) _trabajador = null;
            }),
          ),
        ],
      ),
    );
  }

  Future<void> _crearEquipo() async {
    final nombre = TextEditingController();
    final seleccionados = <String>{};
    final trabajadores = trabajadoresAsignables();
    final equipo = await showDialog<EquipoProduccion>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Crear equipo'),
          content: SizedBox(
            width: 520,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nombre,
                  autofocus: true,
                  onChanged: (_) => setDialogState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Nombre del equipo',
                    hintText: 'Ej: Terminaciones Torre C',
                  ),
                ),
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${seleccionados.length} trabajadores seleccionados',
                    style: const TextStyle(
                        color: Marca.gris, fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(height: 6),
                Flexible(
                  child: trabajadores.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(20),
                          child: Text('No hay trabajadores activos en RR.HH.'),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          itemCount: trabajadores.length,
                          itemBuilder: (context, index) {
                            final trabajador = trabajadores[index];
                            return CheckboxListTile(
                              value: seleccionados.contains(trabajador.id),
                              onChanged: (seleccionado) => setDialogState(() {
                                if (seleccionado == true) {
                                  seleccionados.add(trabajador.id);
                                } else {
                                  seleccionados.remove(trabajador.id);
                                }
                              }),
                              title: Text(trabajador.nombre),
                              subtitle: Text([
                                if ((trabajador.cargo ?? '').isNotEmpty)
                                  trabajador.cargo,
                                if ((trabajador.obra ?? '').isNotEmpty)
                                  trabajador.obra,
                              ].whereType<String>().join(' · ')),
                              controlAffinity: ListTileControlAffinity.leading,
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            FilledButton.icon(
              onPressed: nombre.text.trim().isEmpty || seleccionados.isEmpty
                  ? null
                  : () => Navigator.pop(
                        context,
                        _equipos.crear(
                          nombre: nombre.text,
                          trabajadorIds: seleccionados,
                          obra: _obra,
                        ),
                      ),
              icon: const Icon(Icons.group_add_outlined),
              label: const Text('Crear equipo'),
            ),
          ],
        ),
      ),
    );
    nombre.dispose();
    if (!mounted || equipo == null) return;
    setState(() {
      _equipoId = equipo.id;
      _trabajador = null;
    });
    _avisar('Equipo ${equipo.nombre} creado correctamente.');
  }

  // Resumen y tabla ------------------------------------------------------------------------

  Widget _resumen(List<RegistroProduccion> l) {
    final total = l.fold<int>(0, (s, r) => s + r.montoClp);
    final extras = l.where((r) => r.esExtra).toList();
    return GrillaMarca(children: [
      MosaicoMarca(
          icono: Icons.payments_outlined,
          titulo: clp(total),
          detalle: 'Producción',
          color: Marca.navy),
      MosaicoMarca(
        icono: Icons.add_task_rounded,
        titulo: '${extras.length}',
        detalle: 'Extras (${clp(extras.fold(0, (s, r) => s + r.montoClp))})',
        color: Marca.naranja,
      ),
      MosaicoMarca(
          icono: Icons.task_alt_rounded,
          titulo: '${l.where((r) => r.entregado).length} de ${l.length}',
          detalle: 'Entregadas',
          color: verdeCalidad),
      MosaicoMarca(
          icono: Icons.schedule_rounded,
          titulo: '${l.where((r) => r.porAprobar).length}',
          detalle: 'Por aprobar',
          color: Marca.error),
    ]);
  }

  ({String texto, Color color}) _estado(RegistroProduccion r) {
    if (r.aprobacion == AprobacionProduccion.aprobado) {
      return (texto: 'Aprobado', color: verdeCalidad);
    }
    if (r.porAprobar) {
      return (texto: 'Entregado · por aprobar', color: Marca.naranja);
    }
    if (r.aprobacion == AprobacionProduccion.rechazado) {
      return (texto: 'Rechazado', color: Marca.error);
    }
    return (texto: r.estadoEntrega.etiqueta, color: Marca.navy);
  }

  Widget _tabla(List<RegistroProduccion> l, bool ancho) {
    Widget celda(String t,
            {int flex = 2,
            FontWeight peso = FontWeight.w500,
            Color color = Marca.tinta}) =>
        Expanded(
          flex: flex,
          child: Text(t,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13.5, fontWeight: peso, color: color)),
        );
    final total = l.fold<int>(0, (s, r) => s + r.montoClp);
    return TarjetaMarca(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(children: [
        if (l.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text('No hay registros con estos filtros.',
                style: TextStyle(color: Marca.gris)),
          ),
        if (ancho && l.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(children: [
              celda('Unidad', peso: FontWeight.w700, color: Marca.gris),
              celda('Partida',
                  flex: 3, peso: FontWeight.w700, color: Marca.gris),
              celda('Trabajador', peso: FontWeight.w700, color: Marca.gris),
              celda('Monto', peso: FontWeight.w700, color: Marca.gris),
              celda('Tipo', peso: FontWeight.w700, color: Marca.gris),
              celda('Estado',
                  flex: 3, peso: FontWeight.w700, color: Marca.gris),
            ]),
          ),
          const Divider(height: 1, color: Marca.linea),
        ],
        for (final r in l)
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() => _seleccionado = r.id),
            child: Container(
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              decoration: BoxDecoration(
                color: r.id == _seleccionado
                    ? Marca.naranja.withValues(alpha: 0.08)
                    : null,
                borderRadius: BorderRadius.circular(12),
                border: r.id == _seleccionado
                    ? Border.all(color: Marca.naranja.withValues(alpha: 0.4))
                    : null,
              ),
              child: ancho
                  ? Row(children: [
                      celda(r.unidad, peso: FontWeight.w700),
                      celda(r.partida, flex: 3),
                      celda(r.trabajadorNombre),
                      celda(clp(r.montoClp), peso: FontWeight.w700),
                      Expanded(
                        flex: 2,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: ChipCalidad(r.esExtra ? 'Extra' : 'Contrato',
                              r.esExtra ? Marca.naranja : Marca.gris),
                        ),
                      ),
                      Expanded(
                          flex: 3,
                          child: Align(
                              alignment: Alignment.centerLeft,
                              child: ChipCalidad(
                                  _estado(r).texto, _estado(r).color))),
                    ])
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                          Row(children: [
                            Expanded(
                                child: Text('${r.unidad} · ${r.partida}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: Marca.tinta))),
                            Text(clp(r.montoClp),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: Marca.tinta)),
                          ]),
                          const SizedBox(height: 4),
                          Text(r.trabajadorNombre,
                              style: const TextStyle(
                                  color: Marca.gris, fontSize: 13)),
                          const SizedBox(height: 6),
                          Wrap(spacing: 6, runSpacing: 6, children: [
                            ChipCalidad(r.esExtra ? 'Extra' : 'Contrato',
                                r.esExtra ? Marca.naranja : Marca.gris),
                            ChipCalidad(_estado(r).texto, _estado(r).color),
                          ]),
                        ]),
            ),
          ),
        if (l.isNotEmpty) ...[
          const SizedBox(height: 10),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            const Flexible(
              child: Text('Total (CLP)  ',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                      color: Marca.gris, fontWeight: FontWeight.w600)),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                  color: Marca.navy, borderRadius: BorderRadius.circular(12)),
              child: Text(clp(total),
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 16)),
            ),
          ]),
        ],
      ]),
    );
  }

  // Detalle --------------------------------------------------------------------------------

  Widget _detalle(RegistroProduccion r, bool ancho) {
    final editable = r.aprobacion != AprobacionProduccion.aprobado;
    final trabajadores = trabajadoresAsignables();
    final ids = trabajadores.map((t) => t.id).toSet();

    final datos =
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(
            child: DatoCalidad(
                r.esRecintoComun ? 'Recinto común' : 'Unidad',
                [
                  r.unidad,
                  if (r.torre.isNotEmpty) 'Torre ${r.torre}',
                  if (r.piso.isNotEmpty) r.piso
                ].join(' · '))),
        const SizedBox(width: 12),
        Expanded(child: DatoCalidad('Partida', r.partida)),
      ]),
      const SizedBox(height: 12),
      const Text('Trabajador',
          style: TextStyle(
              fontSize: 12, color: Marca.gris, fontWeight: FontWeight.w600)),
      const SizedBox(height: 6),
      DropdownButtonFormField<String>(
        key: ValueKey('trab-${r.id}-${r.trabajadorId}'),
        initialValue: ids.contains(r.trabajadorId) ? r.trabajadorId : null,
        isExpanded: true,
        decoration:
            const InputDecoration(prefixIcon: Icon(Icons.person_outline)),
        hint: Text(r.trabajadorNombre),
        items: [
          for (final t in trabajadores)
            DropdownMenuItem(
                value: t.id,
                child: Text(t.nombre, overflow: TextOverflow.ellipsis))
        ],
        onChanged: editable
            ? (id) {
                final t = trabajadores.firstWhere((t) => t.id == id);
                _accion(() => _repo.actualizarDatos(r.id,
                    trabajadorId: t.id,
                    trabajadorNombre: t.nombre,
                    autor: _autor));
              }
            : null,
      ),
      const SizedBox(height: 12),
      const Text('Monto (CLP)',
          style: TextStyle(
              fontSize: 12, color: Marca.gris, fontWeight: FontWeight.w600)),
      const SizedBox(height: 6),
      TextFormField(
        key: ValueKey('monto-${r.id}-${r.montoClp}'),
        initialValue: '${r.montoClp}',
        enabled: editable,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: const InputDecoration(prefixText: '\$ '),
        onFieldSubmitted: (v) => _accion(() => _repo.actualizarDatos(r.id,
            montoClp: int.tryParse(v) ?? r.montoClp, autor: _autor)),
      ),
      const SizedBox(height: 10),
      Row(children: [
        const Expanded(
            child: Text('¿Es un extra?',
                style: TextStyle(
                    fontWeight: FontWeight.w700, color: Marca.tinta))),
        Switch(
          value: r.esExtra,
          activeThumbColor: Colors.white,
          activeTrackColor: Marca.naranja,
          onChanged: editable
              ? (v) => _accion(
                  () => _repo.actualizarDatos(r.id, esExtra: v, autor: _autor))
              : null,
        ),
      ]),
      const SizedBox(height: 6),
      Row(children: [
        Expanded(
            child: DatoCalidad('Estado de entrega', r.estadoEntrega.etiqueta)),
        const SizedBox(width: 12),
        Expanded(
            child: DatoCalidad(
                'Aprobación',
                r.entregado || r.aprobacion != AprobacionProduccion.sinRevisar
                    ? r.aprobacion.etiqueta
                    : '—')),
      ]),
      if (r.motivoRechazo != null &&
          r.aprobacion == AprobacionProduccion.rechazado) ...[
        const SizedBox(height: 10),
        AvisoMarca('Rechazado: ${r.motivoRechazo}', color: Marca.error),
      ],
      const SizedBox(height: 12),
      ..._acciones(r),
    ]);

    final fotos = <Widget>[
      if (r.esExtra)
        FotoEvidenciaCalidad(
          titulo: 'Evidencia del extra',
          detalle: r.evidenciaExtra?.fecha == null
              ? null
              : fechaCorta(r.evidenciaExtra!.fecha!),
          color: Marca.naranja,
          icono: Icons.photo_camera_outlined,
          path: r.evidenciaExtra?.path,
          base64: r.evidenciaExtra?.base64,
          archivoId: r.evidenciaExtra?.archivoId,
          alto: 220,
          alAgregar: editable
              ? () async {
                  final a = await _foto('Foto de respaldo del extra');
                  if (a != null) {
                    _accion(
                        () => _repo.adjuntarEvidenciaExtra(r.id, a,
                            autor: _autor),
                        'Foto del extra guardada.');
                  }
                }
              : null,
        ),
      FotoEvidenciaCalidad(
        titulo: 'Entrega (trabajo terminado)',
        detalle:
            r.fechaEntrega == null ? 'pendiente' : fechaCorta(r.fechaEntrega!),
        color: verdeCalidad,
        icono: Icons.task_alt_rounded,
        path: r.fotoEntrega?.path,
        base64: r.fotoEntrega?.base64,
        archivoId: r.fotoEntrega?.archivoId,
        alto: 220,
        textoAgregar: 'Foto para entregar',
        alAgregar: editable ? () => _entregar(r) : null,
      ),
      FotoEvidenciaCalidad(
        titulo: 'Manifiesto firmado',
        detalle: r.manifiesto?.fecha == null
            ? null
            : fechaCorta(r.manifiesto!.fecha!),
        color: Marca.navy,
        icono: Icons.description_outlined,
        path: r.manifiesto?.path,
        base64: r.manifiesto?.base64,
        archivoId: r.manifiesto?.archivoId,
        alto: 220,
        textoAgregar: 'Fotografiar manifiesto',
        alAgregar: editable
            ? () async {
                final a = await _foto('Manifiesto firmado');
                if (a != null) {
                  _accion(
                      () => _repo.adjuntarManifiesto(r.id, a, autor: _autor),
                      'Manifiesto guardado.');
                }
              }
            : null,
      ),
    ];

    return TarjetaMarca(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const IconoTinte(Icons.receipt_long_outlined, color: Marca.navy),
          const SizedBox(width: 12),
          Expanded(
            child: Text('Detalle de la partida · ${r.unidad}',
                style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Marca.tinta)),
          ),
          IconButton(
              tooltip: 'Cerrar',
              onPressed: () => setState(() => _seleccionado = null),
              icon: const Icon(Icons.close_rounded)),
        ]),
        const SizedBox(height: 14),
        if (_trabajando) const LinearProgressIndicator(),
        if (ancho)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(flex: 3, child: datos),
            for (final f in fotos) ...[
              const SizedBox(width: 16),
              Expanded(flex: 2, child: f)
            ],
          ])
        else ...[
          datos,
          for (final f in fotos) ...[const SizedBox(height: 14), f],
        ],
        const SizedBox(height: 16),
        const Text('Historial',
            style: TextStyle(fontWeight: FontWeight.w700, color: Marca.tinta)),
        const SizedBox(height: 6),
        for (final e in r.historial)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              '${fechaHora(e.fecha)} · ${e.texto}${e.autor == null ? '' : ' · ${e.autor}'}',
              style: const TextStyle(color: Marca.gris, fontSize: 13),
            ),
          ),
      ]),
    );
  }

  Future<void> _entregar(RegistroProduccion r) async {
    final a = await _foto('Foto del trabajo terminado');
    if (a == null) return;
    _accion(() => _repo.entregar(r.id, a, autor: _autor),
        'Partida entregada. Queda por aprobar.');
  }

  List<Widget> _acciones(RegistroProduccion r) {
    if (r.aprobacion == AprobacionProduccion.aprobado) {
      return [
        AvisoMarca(
          'Aprobado${r.fechaAprobacion == null ? '' : ' el ${fechaCorta(r.fechaAprobacion!)}'}${r.aprobadoPor == null ? '' : ' por ${r.aprobadoPor}'}.',
          color: verdeCalidad,
        ),
      ];
    }
    if (r.porAprobar) {
      if (!_sesion.esAdministrador) {
        return [
          const AvisoMarca(
              'Entregado. Falta que el administrador de calidad lo apruebe.',
              color: Marca.naranja)
        ];
      }
      return [
        Row(children: [
          Expanded(
            flex: 2,
            child: OutlinedButton.icon(
              onPressed: () async {
                final m = await _pedirMotivo();
                if (m != null) {
                  _accion(() => _repo.rechazar(r.id, motivo: m, autor: _autor),
                      'Partida rechazada.');
                }
              },
              icon: const Icon(Icons.undo_rounded),
              label: const Text('Rechazar'),
              style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  foregroundColor: Marca.error),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: BotonMarca(
              texto: 'Aprobar',
              icono: Icons.verified_outlined,
              color: verdeCalidad,
              onPressed: () => _accion(() => _repo.aprobar(r.id, autor: _autor),
                  'Partida aprobada.'),
            ),
          ),
        ]),
      ];
    }
    return [
      if (r.estadoEntrega == EstadoEntregaProduccion.pendiente) ...[
        OutlinedButton.icon(
          onPressed: () =>
              _accion(() => _repo.marcarEnProceso(r.id, autor: _autor)),
          icon: const Icon(Icons.play_arrow_rounded),
          label: const Text('Marcar en proceso'),
          style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              foregroundColor: Marca.navy),
        ),
        const SizedBox(height: 10),
      ],
      BotonMarca(
          texto: 'Entregar con foto',
          icono: Icons.task_alt_rounded,
          color: verdeCalidad,
          onPressed: () => _entregar(r)),
      const SizedBox(height: 8),
      const Text(
        'Entregado y aprobado son pasos distintos: primero se entrega con foto (y manifiesto si hay); después calidad aprueba.',
        style: TextStyle(color: Marca.gris, fontSize: 12.5),
      ),
      const SizedBox(height: 4),
      TextButton.icon(
        onPressed: () async {
          final ok = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Anular registro'),
              content: const Text(
                  'El registro queda anulado en el servidor (no se borra).'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('Cancelar')),
                FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Anular')),
              ],
            ),
          );
          if (ok == true) {
            _accion(() => _repo.anular(r.id), 'Registro anulado.');
            setState(() => _seleccionado = null);
          }
        },
        icon: const Icon(Icons.block_rounded, size: 18),
        label: const Text('Anular registro'),
        style: TextButton.styleFrom(foregroundColor: Marca.error),
      ),
    ];
  }

  // Alta -----------------------------------------------------------------------------------

  Future<void> _nuevo() async {
    final proyectos = ProyectosCalidadRepository.instance.todos;
    final trabajadores = trabajadoresAsignables();
    final r = await showModalBottomSheet<RegistroProduccion>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _NuevoRegistro(
        proyectos: [for (final p in proyectos) (id: p.id, nombre: p.nombre)],
        trabajadores: trabajadores,
        id: _repo.nuevoId(),
        autor: _autor,
      ),
    );
    if (r == null) return;
    _accion(() {
      _repo.agregar(r);
      setState(() => _seleccionado = r.id);
    }, 'Registro agregado.');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_repo, _equipos]),
      builder: (context, _) {
        final todos = _repo.todos;
        final l = _filtrados(todos);
        final sel = _seleccionado == null ? null : _repo.porId(_seleccionado!);
        return PaginaMarca(
          titulo: 'Panel de avance y producción',
          subtitulo:
              'Control de partidas, producción, extras y entregas de mano de obra',
          botonFlotante: FloatingActionButton.extended(
            onPressed: _nuevo,
            backgroundColor: Marca.navy,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Nuevo registro'),
          ),
          children: [
            _filtros(todos),
            const SizedBox(height: 16),
            _resumen(l),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, c) {
                final ancho = c.maxWidth >= 820;
                return Column(children: [
                  _tabla(l, ancho),
                  if (sel != null) ...[
                    const SizedBox(height: 16),
                    _detalle(sel, ancho)
                  ],
                ]);
              },
            ),
            const SizedBox(height: 80),
          ],
        );
      },
    );
  }
}

class _NuevoRegistro extends StatefulWidget {
  const _NuevoRegistro(
      {required this.proyectos,
      required this.trabajadores,
      required this.id,
      this.autor});

  final List<({String id, String nombre})> proyectos;
  final List<TrabajadorAsignable> trabajadores;
  final String id;
  final String? autor;

  @override
  State<_NuevoRegistro> createState() => _NuevoRegistroState();
}

class _NuevoRegistroState extends State<_NuevoRegistro> {
  final _form = GlobalKey<FormState>();
  final _torre = TextEditingController();
  final _piso = TextEditingController();
  final _unidad = TextEditingController();
  final _partida = TextEditingController();
  final _monto = TextEditingController();
  String? _proyectoId;
  String? _trabajadorId;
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
                const Text('Nuevo registro de producción',
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Marca.tinta)),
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
                      decoration: const InputDecoration(labelText: 'Torre')),
                  TextFormField(
                      controller: _piso,
                      decoration: const InputDecoration(labelText: 'Piso')),
                ]),
                const SizedBox(height: 4),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _comun,
                  onChanged: (v) => setState(() => _comun = v),
                  title:
                      const Text('Recinto común (hall, escalera, sala, etc.)'),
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
                  decoration:
                      const InputDecoration(labelText: 'Trabajador (RR.HH.)'),
                  items: [
                    for (final t in widget.trabajadores)
                      DropdownMenuItem(
                          value: t.id,
                          child:
                              Text(t.nombre, overflow: TextOverflow.ellipsis))
                  ],
                  onChanged: (v) => setState(() => _trabajadorId = v),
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
                      'Fuera del contrato o del PACK. Podrás adjuntar foto de respaldo.'),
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
