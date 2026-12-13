import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/marca/marca.dart';
import '../../core/platform/pdf_exporter.dart';
import '../data/calidad_session.dart';
import '../data/periodo_produccion.dart';
import '../data/trabajadores_calidad.dart';
import '../models/produccion_model.dart';
import '../repositories/cuadrillas_repository.dart';
import '../repositories/produccion_repository.dart';
import '../services/adjuntos_produccion.dart';
import '../services/pdf_produccion_service.dart';
import '../widgets/foto_evidencia.dart';
import '../widgets/shell_calidad.dart';
import '../widgets/ui_calidad.dart';

/// Entrega de una partida: datos, reparto del monto, progreso y aprobación, fotos y manifiesto.
class EntregaPartidaPage extends StatefulWidget {
  const EntregaPartidaPage({super.key, required this.registroId});

  final String registroId;

  @override
  State<EntregaPartidaPage> createState() => _EntregaPartidaPageState();
}

class _EntregaPartidaPageState extends State<EntregaPartidaPage> {
  final _repo = ProduccionRepository.instance;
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

  Future<AdjuntoProduccion?> _foto(String titulo) async {
    setState(() => _trabajando = true);
    try {
      return await elegirAdjuntoProduccion(context, titulo);
    } finally {
      if (mounted) setState(() => _trabajando = false);
    }
  }

  Future<void> _entregar(RegistroProduccion r) async {
    final a = await _foto('Foto del trabajo terminado');
    if (a == null) return;
    _accion(() => _repo.entregar(r.id, a, autor: _autor),
        'Partida entregada. Queda por aprobar.');
  }

  Future<void> _rechazar(RegistroProduccion r) async {
    final m = await pedirTexto(context,
        titulo: 'Rechazar entrega', boton: 'Rechazar');
    if (m != null) {
      _accion(() => _repo.rechazar(r.id, motivo: m, autor: _autor),
          'Entrega rechazada. Vuelve a "en proceso".');
    }
  }

  Future<void> _comprobante(RegistroProduccion r) async {
    setState(() => _trabajando = true);
    try {
      final bytes = await PdfProduccionService.comprobanteEntrega(
        r,
        cuadrilla: CuadrillasRepository.instance.porId(r.cuadrillaId)?.nombre,
        emitidoPor: _autor,
      );
      await exportPdfBytes(
          bytes: bytes,
          filename:
              'Entrega_${r.unidad.replaceAll(RegExp(r'[^A-Za-z0-9-]'), '_')}_${r.id}.pdf');
    } finally {
      if (mounted) setState(() => _trabajando = false);
    }
  }

  Future<void> _editarDatos(RegistroProduccion r) async {
    final monto = TextEditingController(text: '${r.montoClp}');
    final desc = TextEditingController(text: r.descripcion ?? '');
    var extra = r.esExtra;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text('Editar ${r.unidad}'),
          content: SizedBox(
            width: 380,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                controller: monto,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                    labelText: 'Monto (CLP)', prefixText: '\$ '),
              ),
              SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Es un trabajo extra'),
                  value: extra,
                  onChanged: (v) => set(() => extra = v)),
              TextField(
                  controller: desc,
                  maxLines: 3,
                  decoration:
                      const InputDecoration(labelText: 'Observaciones')),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancelar')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Guardar')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    _accion(() {
      _repo.actualizarDatos(r.id,
          montoClp: int.tryParse(monto.text) ?? r.montoClp,
          esExtra: extra,
          autor: _autor);
      _repo.actualizarDescripcion(r.id, desc.text, autor: _autor);
    }, 'Datos guardados.');
  }

  Future<void> _editarReparto(RegistroProduccion r) async {
    final res = await showDialog<_ResultadoReparto>(
        context: context, builder: (_) => _DialogoReparto(registro: r));
    if (res == null) return;
    _accion(() {
      _repo.asignarCuadrilla(r.id, res.cuadrillaId,
          nombre: CuadrillasRepository.instance.porId(res.cuadrillaId)?.nombre,
          autor: _autor);
      _repo.repartir(r.id, res.reparto, autor: _autor);
    }, 'Reparto guardado.');
  }

  Future<void> _anular(RegistroProduccion r) async {
    final ok = await confirmar(context,
        titulo: 'Anular registro',
        texto: 'El registro queda anulado en el servidor (no se borra).',
        boton: 'Anular');
    if (!ok) return;
    _accion(() => _repo.anular(r.id), 'Registro anulado.');
    if (mounted) Navigator.maybePop(context);
  }

  // ----------------------------------------------------------------------------------------

  ({String texto, Color color, IconData icono}) _estado(RegistroProduccion r) {
    if (r.aprobacion == AprobacionProduccion.aprobado) {
      return (texto: 'Aprobado', color: verdeUi, icono: Icons.verified_rounded);
    }
    if (r.porAprobar) {
      return (
        texto: 'Entregado · por aprobar',
        color: verdeUi,
        icono: Icons.check_circle_rounded
      );
    }
    if (r.aprobacion == AprobacionProduccion.rechazado) {
      return (
        texto: 'Rechazado',
        color: Marca.error,
        icono: Icons.undo_rounded
      );
    }
    if (r.estadoEntrega == EstadoEntregaProduccion.enProceso) {
      return (
        texto: 'En proceso',
        color: azulUi,
        icono: Icons.timelapse_rounded
      );
    }
    return (
      texto: 'Pendiente',
      color: Marca.gris,
      icono: Icons.schedule_rounded
    );
  }

  List<Widget> _acciones(RegistroProduccion r) {
    if (r.aprobacion == AprobacionProduccion.aprobado) return const [];
    if (r.porAprobar) {
      if (!_sesion.esAdministrador) return const [];
      return [
        botonClaroUi('Rechazar', Icons.undo_rounded, () => _rechazar(r)),
        botonNaranjaUi(
            'Aprobar entrega',
            Icons.verified_rounded,
            () => _accion(
                () => _repo.aprobar(r.id, autor: _autor), 'Entrega aprobada.')),
      ];
    }
    return [
      if (r.estadoEntrega == EstadoEntregaProduccion.pendiente)
        botonClaroUi('Marcar en proceso', Icons.play_arrow_rounded,
            () => _accion(() => _repo.marcarEnProceso(r.id, autor: _autor))),
      botonNaranjaUi(
          'Entregar con foto', Icons.task_alt_rounded, () => _entregar(r)),
    ];
  }

  DateTime? _fechaHistorial(RegistroProduccion r, String contiene) {
    for (final e in r.historial.reversed) {
      if (e.texto.toLowerCase().contains(contiene)) return e.fecha;
    }
    return null;
  }

  Widget _informacion(RegistroProduccion r, bool editable) {
    final cuadrilla = CuadrillasRepository.instance.porId(r.cuadrillaId);
    return SeccionUi(
      titulo: 'Información de la partida',
      icono: Icons.layers_outlined,
      accion: editable
          ? EnlaceUi('Editar',
              icono: Icons.edit_outlined, alTocar: () => _editarDatos(r))
          : null,
      relleno: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      child: Column(children: [
        if (r.torre.isNotEmpty || r.esRecintoComun)
          _Dato(Icons.apartment_rounded, r.esRecintoComun ? 'Recinto' : 'Torre',
              r.esRecintoComun ? 'Común' : 'Torre ${r.torre}'),
        if (r.piso.isNotEmpty) _Dato(Icons.stairs_outlined, 'Piso', r.piso),
        _Dato(Icons.door_front_door_outlined,
            r.esRecintoComun ? 'Recinto' : 'Departamento', r.unidad),
        _Dato(Icons.format_paint_outlined, 'Partida', r.partida),
        _DatoW(
          Icons.person_outline_rounded,
          'Responsable',
          Row(children: [
            AvatarUi(r.trabajadorNombre, radio: 12),
            const SizedBox(width: 8),
            Flexible(
                child: Text(r.trabajadorNombre,
                    overflow: TextOverflow.ellipsis,
                    style: tc(14, w: FontWeight.w600))),
          ]),
        ),
        if (cuadrilla != null)
          _Dato(Icons.groups_2_outlined, 'Cuadrilla', cuadrilla.nombre),
        _DatoW(
            Icons.payments_outlined,
            'Monto',
            Text(clp(r.montoClp),
                style: tc(16, w: FontWeight.w800, num: true))),
        _DatoW(
            Icons.sell_outlined,
            'Tipo',
            r.esExtra
                ? const EtiquetaUi('Extra', Marca.naranja)
                : const EtiquetaUi('Contrato', Marca.navyClaro)),
        _Dato(Icons.event_outlined, 'Registro', fechaDma(r.fechaRegistro)),
        _Dato(Icons.event_available_outlined, 'Entrega',
            r.fechaEntrega == null ? 'Pendiente' : fechaDma(r.fechaEntrega!),
            ultimo: true),
      ]),
    );
  }

  Widget _reparto(RegistroProduccion r, bool editable) {
    final montos = r.montosPorTrabajador;
    return SeccionUi(
      titulo: 'Reparto del monto',
      icono: Icons.pie_chart_outline_rounded,
      accion: editable
          ? EnlaceUi('Editar reparto',
              icono: Icons.person_add_alt_outlined,
              alTocar: () => _editarReparto(r))
          : null,
      relleno: const EdgeInsets.fromLTRB(20, 0, 20, 14),
      child: Column(children: [
        for (final m in montos)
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
              Text('${m.porcentaje}%', style: tc(13, c: Marca.gris, num: true)),
              SizedBox(
                  width: 96,
                  child: Text(clp(m.monto),
                      textAlign: TextAlign.right,
                      style: tc(14, w: FontWeight.w700, num: true))),
            ]),
          ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
              color: verdeUi.withValues(alpha: .07),
              borderRadius: BorderRadius.circular(10)),
          child: Row(children: [
            const Icon(Icons.check_circle_rounded, color: verdeUi, size: 18),
            const SizedBox(width: 8),
            Expanded(
                child: Text('100% asignado',
                    style: tc(13, w: FontWeight.w700, c: verdeUi))),
          ]),
        ),
      ]),
    );
  }

  Widget _progreso(RegistroProduccion r) {
    final enProceso = r.pasoEntrega >= 1;
    final rechazado = r.aprobacion == AprobacionProduccion.rechazado;
    return SeccionUi(
      titulo: 'Progreso y aprobación',
      icono: Icons.timeline_rounded,
      child: Column(children: [
        _Hito(
            'Registrado',
            '${fechaDma(r.fechaRegistro)}${r.registradoPor == null ? '' : ' · ${r.registradoPor}'}',
            2),
        _Hito(
          'En ejecución',
          enProceso
              ? (_fechaHistorial(r, 'en proceso') == null
                  ? 'Iniciado'
                  : fechaHora(_fechaHistorial(r, 'en proceso')!))
              : 'Aún no comienza',
          enProceso ? 2 : 0,
        ),
        _Hito(
          r.manifiesto == null
              ? 'Entregado con foto'
              : 'Entregado con foto y manifiesto',
          r.entregado
              ? (r.fechaEntrega == null
                  ? 'Entregado'
                  : fechaHora(r.fechaEntrega!))
              : 'Pendiente de la foto del trabajo terminado',
          r.entregado
              ? (r.aprobacion == AprobacionProduccion.aprobado ? 2 : 1)
              : 0,
        ),
        _Hito(
          rechazado ? 'Rechazado' : 'Aprobación',
          switch (r.aprobacion) {
            AprobacionProduccion.aprobado =>
              '${r.fechaAprobacion == null ? 'Aprobado' : fechaHora(r.fechaAprobacion!)}${r.aprobadoPor == null ? '' : ' · ${r.aprobadoPor}'}',
            AprobacionProduccion.rechazado => r.motivoRechazo ?? 'Rechazado',
            AprobacionProduccion.sinRevisar =>
              'Pendiente del administrador de Calidad',
          },
          r.aprobacion == AprobacionProduccion.aprobado
              ? 2
              : (rechazado ? -1 : 0),
          ultimo: true,
        ),
      ]),
    );
  }

  Widget _evidencias(RegistroProduccion r, bool editable, bool angosto) {
    final fotos = <Widget>[
      FotoEvidenciaCalidad(
        titulo: 'Fotografía de entrega',
        detalle: r.fotoEntrega?.fecha == null
            ? 'Trabajo terminado'
            : fechaHora(r.fotoEntrega!.fecha!),
        color: verdeUi,
        icono: Icons.task_alt_rounded,
        path: r.fotoEntrega?.path,
        base64: r.fotoEntrega?.base64,
        archivoId: r.fotoEntrega?.archivoId,
        alto: 250,
        textoAgregar: 'Foto para entregar',
        alAgregar: editable ? () => _entregar(r) : null,
      ),
      FotoEvidenciaCalidad(
        titulo: 'Manifiesto firmado',
        detalle: r.manifiesto?.fecha == null
            ? 'Recepción de la partida'
            : fechaHora(r.manifiesto!.fecha!),
        color: Marca.navy,
        icono: Icons.description_outlined,
        path: r.manifiesto?.path,
        base64: r.manifiesto?.base64,
        archivoId: r.manifiesto?.archivoId,
        alto: 250,
        textoAgregar: 'Fotografiar manifiesto firmado',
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
      if (r.esExtra)
        FotoEvidenciaCalidad(
          titulo: 'Respaldo del extra',
          detalle: r.evidenciaExtra?.fecha == null
              ? 'Sale en el PDF de pago'
              : fechaHora(r.evidenciaExtra!.fecha!),
          color: Marca.naranja,
          icono: Icons.photo_camera_outlined,
          path: r.evidenciaExtra?.path,
          base64: r.evidenciaExtra?.base64,
          archivoId: r.evidenciaExtra?.archivoId,
          alto: 250,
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
    ];
    final n = [r.fotoEntrega, r.manifiesto, if (r.esExtra) r.evidenciaExtra]
        .where((a) => a != null && !a.vacio)
        .length;
    return SeccionUi(
      titulo: 'Evidencias de la entrega',
      icono: Icons.photo_library_outlined,
      accion: Text('$n ${n == 1 ? 'archivo' : 'archivos'}',
          style: tc(12, c: Marca.gris)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (_trabajando)
          const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: LinearProgressIndicator()),
        if (angosto)
          for (final (i, f) in fotos.indexed) ...[
            if (i > 0) const SizedBox(height: 14),
            f
          ]
        else
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final (i, f) in fotos.indexed) ...[
              if (i > 0) const SizedBox(width: 16),
              Expanded(child: f)
            ],
          ]),
        const SizedBox(height: 16),
        Wrap(spacing: 10, runSpacing: 10, children: [
          botonLlenoUi(
              'Descargar comprobante PDF',
              Icons.picture_as_pdf_outlined,
              _trabajando ? null : () => _comprobante(r)),
          if (editable && r.manifiesto != null)
            botonBordeUi('Reemplazar manifiesto', Icons.photo_camera_outlined,
                () async {
              final a = await _foto('Manifiesto firmado');
              if (a != null) {
                _accion(() => _repo.adjuntarManifiesto(r.id, a, autor: _autor),
                    'Manifiesto reemplazado.');
              }
            }),
        ]),
      ]),
    );
  }

  Widget _observaciones(RegistroProduccion r, bool editable) => SeccionUi(
        titulo: 'Observaciones e historial',
        icono: Icons.chat_bubble_outline_rounded,
        accion: editable
            ? EnlaceUi('Editar', alTocar: () => _editarDatos(r))
            : null,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
                color: fondoTablaUi,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Marca.linea)),
            child: Text(
              (r.descripcion ?? '').isEmpty
                  ? 'Sin observaciones.'
                  : r.descripcion!,
              style: tc(14,
                  w: FontWeight.w400,
                  c: (r.descripcion ?? '').isEmpty ? Marca.gris : Marca.tinta),
            ),
          ),
          const SizedBox(height: 14),
          for (final e in r.historial.reversed)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                  '${fechaHora(e.fecha)} · ${e.texto}${e.autor == null ? '' : ' · ${e.autor}'}',
                  style: tc(12.5, c: Marca.gris)),
            ),
          if (editable)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => _anular(r),
                icon: const Icon(Icons.block_rounded, size: 18),
                label: const Text('Anular registro'),
                style: TextButton.styleFrom(foregroundColor: Marca.error),
              ),
            ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_repo, CuadrillasRepository.instance]),
      builder: (context, _) {
        final r = _repo.porId(widget.registroId);
        if (r == null) {
          return ShellCalidad(
            activo: 'Entregas y manifiestos',
            migas: const ['Calidad', 'Entregas y manifiestos'],
            child: Center(
                child: Text('Este registro ya no existe o fue anulado.',
                    style: tc(15, c: Marca.gris))),
          );
        }
        final editable = r.aprobacion != AprobacionProduccion.aprobado;
        final e = _estado(r);
        return ShellCalidad(
          activo: 'Entregas y manifiestos',
          migas: [
            'Calidad',
            'Entregas y manifiestos',
            '${r.unidad} · ${r.partida}'
          ],
          child: LayoutBuilder(builder: (context, c) {
            final angosto = c.maxWidth < 900;
            final izquierda = [
              _informacion(r, editable),
              const SizedBox(height: 18),
              _reparto(r, editable),
              const SizedBox(height: 18),
              _progreso(r),
            ];
            final derecha = [
              _evidencias(r, editable, c.maxWidth < 1100),
              const SizedBox(height: 18),
              _observaciones(r, editable)
            ];
            return SingleChildScrollView(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CabeceraUi(
                      icono: Icons.assignment_turned_in_outlined,
                      titulo: 'Entrega de partida ${r.unidad}',
                      subtitulo:
                          'Evidencias y manifiesto firmado de la partida ejecutada.',
                      solape: false,
                      estado: EtiquetaUi(e.texto, e.color,
                          icono: e.icono, solida: true),
                      acciones: _acciones(r),
                    ),
                    if (r.aprobacion == AprobacionProduccion.rechazado &&
                        r.motivoRechazo != null)
                      Container(
                        color: Marca.error.withValues(alpha: .08),
                        padding: EdgeInsets.symmetric(
                            horizontal: angosto ? 18 : 32, vertical: 12),
                        child: Text(
                            'Rechazado: ${r.motivoRechazo}. Corrige y vuelve a entregar con foto.',
                            style:
                                tc(13.5, c: Marca.error, w: FontWeight.w600)),
                      ),
                    Padding(
                      padding: EdgeInsets.all(angosto ? 14 : 28),
                      child: angosto
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                  ...derecha,
                                  const SizedBox(height: 18),
                                  ...izquierda
                                ])
                          : Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                  SizedBox(
                                      width: 380,
                                      child: Column(children: izquierda)),
                                  const SizedBox(width: 22),
                                  Expanded(
                                      child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: derecha)),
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

class _Dato extends StatelessWidget {
  const _Dato(this.icono, this.k, this.v, {this.ultimo = false});
  final IconData icono;
  final String k, v;
  final bool ultimo;

  @override
  Widget build(BuildContext context) =>
      _DatoW(icono, k, Text(v, style: tc(14, w: FontWeight.w600)),
          ultimo: ultimo);
}

class _DatoW extends StatelessWidget {
  const _DatoW(this.icono, this.k, this.v, {this.ultimo = false});
  final IconData icono;
  final String k;
  final Widget v;
  final bool ultimo;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
            border: ultimo
                ? null
                : const Border(bottom: BorderSide(color: Marca.linea))),
        child: Row(children: [
          Icon(icono, size: 18, color: Marca.gris),
          const SizedBox(width: 12),
          SizedBox(
              width: 110,
              child: Text(k, style: tc(13.5, c: const Color(0xFF5B6075)))),
          Expanded(child: Align(alignment: Alignment.centerLeft, child: v)),
        ]),
      );
}

/// estado: 2 hecho, 1 actual, 0 pendiente, -1 rechazado.
class _Hito extends StatelessWidget {
  const _Hito(this.t, this.d, this.estado, {this.ultimo = false});
  final String t, d;
  final int estado;
  final bool ultimo;

  @override
  Widget build(BuildContext context) {
    final c =
        switch (estado) { -1 => Marca.error, 0 => Marca.linea, _ => verdeUi };
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Column(children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: estado == 0 ? Colors.white : c,
              shape: BoxShape.circle,
              border: Border.all(
                  color: estado == 0 ? Marca.gris.withValues(alpha: .5) : c,
                  width: 2),
            ),
            child: estado == 0
                ? null
                : Icon(estado == -1 ? Icons.close_rounded : Icons.check_rounded,
                    size: 15, color: Colors.white),
          ),
          if (!ultimo)
            Expanded(
                child: Container(
                    width: 2,
                    color: estado == 2
                        ? verdeUi.withValues(alpha: .5)
                        : Marca.linea)),
        ]),
        const SizedBox(width: 14),
        Expanded(
          child: Container(
            margin: EdgeInsets.only(bottom: ultimo ? 0 : 14),
            padding: estado == 1
                ? const EdgeInsets.fromLTRB(12, 8, 12, 8)
                : const EdgeInsets.only(top: 2),
            decoration: estado == 1
                ? BoxDecoration(
                    color: verdeUi.withValues(alpha: .08),
                    borderRadius: BorderRadius.circular(8))
                : null,
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t,
                  style: tc(14,
                      w: FontWeight.w700,
                      c: estado == 0 ? const Color(0xFF5B6075) : Marca.tinta)),
              const SizedBox(height: 2),
              Text(d,
                  style: tc(12.5,
                      c: estado == 0
                          ? Marca.naranja
                          : (estado == -1 ? Marca.error : Marca.gris),
                      w: estado <= 0 ? FontWeight.w600 : FontWeight.w500)),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _ResultadoReparto {
  const _ResultadoReparto(this.cuadrillaId, this.reparto);
  final String? cuadrillaId;
  final List<RepartoMonto> reparto;
}

/// Elegir cuadrilla y repartir el monto en % entre trabajadores.
class _DialogoReparto extends StatefulWidget {
  const _DialogoReparto({required this.registro});
  final RegistroProduccion registro;

  @override
  State<_DialogoReparto> createState() => _DialogoRepartoState();
}

class _DialogoRepartoState extends State<_DialogoReparto> {
  late String? _cuadrillaId = widget.registro.cuadrillaId;
  late final List<({String id, String nombre, TextEditingController pct})>
      _filas = [
    for (final m in widget.registro.montosPorTrabajador)
      (
        id: m.trabajadorId,
        nombre: m.nombre,
        pct: TextEditingController(text: '${m.porcentaje}')
      ),
  ];

  @override
  void dispose() {
    for (final f in _filas) {
      f.pct.dispose();
    }
    super.dispose();
  }

  int get _suma =>
      _filas.fold(0, (s, f) => s + (int.tryParse(f.pct.text) ?? 0));

  List<({String id, String nombre})> get _candidatos {
    final c = CuadrillasRepository.instance.porId(_cuadrillaId);
    final todos = <String, String>{
      if (c != null)
        for (final m in c.miembros) m.trabajadorId: m.nombre,
      for (final t in trabajadoresAsignables()) t.id: t.nombre,
    };
    final usados = _filas.map((f) => f.id).toSet();
    return [
      for (final e in todos.entries)
        if (!usados.contains(e.key)) (id: e.key, nombre: e.value)
    ];
  }

  void _repartirIgual() {
    if (_filas.isEmpty) return;
    final base = 100 ~/ _filas.length;
    for (final (i, f) in _filas.indexed) {
      f.pct.text =
          '${i == _filas.length - 1 ? 100 - base * (_filas.length - 1) : base}';
    }
    setState(() {});
  }

  void _usarCuadrilla() {
    final c = CuadrillasRepository.instance.porId(_cuadrillaId);
    if (c == null) return;
    for (final f in _filas) {
      f.pct.dispose();
    }
    _filas
      ..clear()
      ..addAll([
        for (final m in c.miembros)
          (id: m.trabajadorId, nombre: m.nombre, pct: TextEditingController())
      ]);
    _repartirIgual();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.registro;
    final cuadrillas = CuadrillasRepository.instance.todas;
    final ok = _suma == 100 && _filas.isNotEmpty;
    return AlertDialog(
      title: Text('Reparto de ${clp(r.montoClp)}'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<String?>(
                  initialValue: _cuadrillaId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Cuadrilla'),
                  items: [
                    const DropdownMenuItem<String?>(
                        value: null, child: Text('Sin cuadrilla')),
                    for (final c in cuadrillas)
                      DropdownMenuItem<String?>(
                          value: c.id, child: Text(c.nombre)),
                  ],
                  onChanged: (v) => setState(() => _cuadrillaId = v),
                ),
                if (_cuadrillaId != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                        onPressed: _usarCuadrilla,
                        icon: const Icon(Icons.groups_2_outlined, size: 18),
                        label: const Text('Repartir entre toda la cuadrilla')),
                  ),
                const SizedBox(height: 8),
                for (final (i, f) in _filas.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(children: [
                      AvatarUi(f.nombre, radio: 13),
                      const SizedBox(width: 10),
                      Expanded(
                          child: Text(f.nombre,
                              overflow: TextOverflow.ellipsis,
                              style: tc(14, w: FontWeight.w600))),
                      SizedBox(
                        width: 76,
                        child: TextField(
                          controller: f.pct,
                          textAlign: TextAlign.right,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(3)
                          ],
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                              isDense: true, suffixText: '%'),
                        ),
                      ),
                      SizedBox(
                        width: 90,
                        child: Text(
                            clp((r.montoClp *
                                    (int.tryParse(f.pct.text) ?? 0) /
                                    100)
                                .round()),
                            textAlign: TextAlign.right,
                            style: tc(13.5, w: FontWeight.w700, num: true)),
                      ),
                      IconButton(
                        tooltip: 'Quitar',
                        onPressed: _filas.length == 1
                            ? null
                            : () => setState(() {
                                  _filas.removeAt(i).pct.dispose();
                                }),
                        icon:
                            const Icon(Icons.delete_outline_rounded, size: 20),
                      ),
                    ]),
                  ),
                Row(children: [
                  PopupMenuButton<({String id, String nombre})>(
                    tooltip: '',
                    onSelected: (t) => setState(() => _filas.add((
                          id: t.id,
                          nombre: t.nombre,
                          pct: TextEditingController(text: '0')
                        ))),
                    itemBuilder: (_) => [
                      for (final t in _candidatos)
                        PopupMenuItem(value: t, child: Text(t.nombre))
                    ],
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.person_add_alt_outlined,
                            size: 18, color: Marca.naranja),
                        const SizedBox(width: 6),
                        Text('Agregar trabajador',
                            style:
                                tc(13.5, w: FontWeight.w700, c: Marca.naranja)),
                      ]),
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                      onPressed: _repartirIgual,
                      child: const Text('Partes iguales')),
                ]),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                      color:
                          (ok ? verdeUi : Marca.naranja).withValues(alpha: .08),
                      borderRadius: BorderRadius.circular(10)),
                  child: Text(
                    ok ? '100% asignado' : 'Asignado $_suma%. Debe sumar 100%.',
                    style: tc(13,
                        w: FontWeight.w700, c: ok ? verdeUi : Marca.naranja),
                  ),
                ),
              ]),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar')),
        FilledButton(
          onPressed: ok
              ? () {
                  final reparto = [
                    for (final f in _filas)
                      RepartoMonto(
                          trabajadorId: f.id,
                          trabajadorNombre: f.nombre,
                          porcentaje: int.parse(f.pct.text))
                  ];
                  // Un solo trabajador al 100% que es el responsable = sin reparto.
                  final simple = reparto.length == 1 &&
                      reparto.first.trabajadorId == r.trabajadorId;
                  Navigator.pop(
                      context,
                      _ResultadoReparto(
                          _cuadrillaId, simple ? const [] : reparto));
                }
              : null,
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
