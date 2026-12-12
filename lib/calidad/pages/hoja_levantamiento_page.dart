import 'package:flutter/material.dart';

import '../../core/marca/marca.dart';
import '../../core/marca/ui_marca.dart';
import '../data/calidad_session.dart';
import '../data/trabajadores_calidad.dart';
import '../models/observacion_model.dart';
import '../repositories/observaciones_repository.dart';
import '../services/evidencias_calidad.dart';
import '../widgets/foto_evidencia.dart';
import '../widgets/plano_calidad_painter.dart';

/// 01 · Hoja de levantamiento.
///
/// Detalle de una observación de Calidad: ubicación en el plano, trabajador responsable,
/// foto original y foto del detalle corregido. Flujo: registrar → asignar → corregir →
/// adjuntar foto del resultado (queda levantada) → aprobar o rechazar. Nada se borra:
/// la foto original y el historial se conservan.
class HojaLevantamientoPage extends StatelessWidget {
  const HojaLevantamientoPage({super.key, required this.observacionId});

  final String observacionId;

  static Future<void> abrir(BuildContext context, String observacionId) =>
      Navigator.of(context).push(
        MaterialPageRoute(
            builder: (_) =>
                HojaLevantamientoPage(observacionId: observacionId)),
      );

  @override
  Widget build(BuildContext context) {
    final repo = ObservacionesRepository.instance;
    return ListenableBuilder(
      listenable: repo,
      builder: (context, _) {
        final o = repo.porId(observacionId);
        if (o == null) {
          return const PaginaMarca(
            titulo: 'Hoja de levantamiento',
            children: [
              AvisoMarca('La observación ya no existe o fue anulada.',
                  color: Marca.navy)
            ],
          );
        }
        return _Hoja(o: o);
      },
    );
  }
}

class _Hoja extends StatefulWidget {
  const _Hoja({required this.o});

  final ObservacionCalidad o;

  @override
  State<_Hoja> createState() => _HojaState();
}

class _HojaState extends State<_Hoja> {
  bool _subiendo = false;

  ObservacionCalidad get o => widget.o;
  ObservacionesRepository get _repo => ObservacionesRepository.instance;
  CalidadSession get _sesion => CalidadSession.instance;
  String? get _autor => _sesion.usuarioActivo?.nombre;

  void _avisar(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _agregarFotoLevantamiento() async {
    final foto = await EvidenciasCalidad.instance
        .elegir(context, titulo: 'Foto del detalle levantado');
    if (foto == null) return;
    setState(() => _subiendo = true);
    final g = await EvidenciasCalidad.instance.guardar(foto);
    if (!mounted) return;
    setState(() => _subiendo = false);
    _repo.registrarLevantamiento(o.id,
        path: g.path, base64: g.base64, archivoId: g.archivoId, autor: _autor);
    _avisar(g.archivoId == null
        ? 'Observación levantada. La foto quedó en el teléfono y queda por aprobar.'
        : 'Observación levantada. Queda por aprobar.');
  }

  Future<void> _rechazar() async {
    final c = TextEditingController();
    final motivo = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rechazar levantamiento'),
        content: TextField(
          controller: c,
          autofocus: true,
          maxLines: 3,
          decoration: const InputDecoration(
              hintText: 'Motivo (por ejemplo: falta terminación)'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, c.text.trim()),
              child: const Text('Rechazar')),
        ],
      ),
    );
    if (motivo == null) return;
    if (motivo.isEmpty) {
      _avisar('Escribe el motivo del rechazo.');
      return;
    }
    _repo.rechazarLevantamiento(o.id, motivo: motivo, autor: _autor);
    _avisar('Levantamiento rechazado. La observación vuelve a "En proceso".');
  }

  ({String texto, Color color, IconData icono}) get _estado {
    if (o.aprobada) {
      return (
        texto: 'Aprobada',
        color: verdeCalidad,
        icono: Icons.verified_outlined
      );
    }
    return switch (o.estado) {
      EstadoObservacion.pendiente => (
          texto: 'Pendiente',
          color: Marca.error,
          icono: Icons.error_outline
        ),
      EstadoObservacion.enProceso => (
          texto: 'En proceso',
          color: Marca.navy,
          icono: Icons.build_outlined
        ),
      EstadoObservacion.levantada => (
          texto: 'Levantada · por aprobar',
          color: Marca.naranja,
          icono: Icons.schedule_rounded
        ),
    };
  }

  List<EventoObservacion> get _historial {
    final h = <EventoObservacion>[
      EventoObservacion(
          fecha: o.fechaCreacion, texto: 'Registrada', autor: o.creadaPor),
      ...o.historial,
    ];
    h.sort((a, b) => a.fecha.compareTo(b.fecha));
    return h;
  }

  Widget _plano() {
    final x = o.senalizacionX, y = o.senalizacionY;
    return TarjetaMarca(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const IconoTinte(Icons.map_outlined, color: Marca.navy),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Plano · ${o.casaNombre}${o.nivelEtiqueta.isEmpty ? '' : ' · ${o.nivelEtiqueta}'}',
              style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: Marca.tinta),
            ),
          ),
        ]),
        const SizedBox(height: 14),
        AspectRatio(
          aspectRatio: 1.55,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: LayoutBuilder(
              builder: (context, c) => Stack(children: [
                Positioned.fill(
                    child: CustomPaint(painter: PlanoCalidadPainter())),
                if (x != null && y != null)
                  Positioned(
                    left: x * c.maxWidth - 16,
                    top: y * c.maxHeight - 16,
                    child: Container(
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _estado.color,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: const [
                          BoxShadow(color: Color(0x33000000), blurRadius: 8)
                        ],
                      ),
                      child: const Icon(Icons.location_on,
                          size: 16, color: Colors.white),
                    ),
                  ),
              ]),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          if (o.espacioNombre != null)
            ChipCalidad(o.espacioNombre!, Marca.navy),
          if (o.sector.isNotEmpty)
            ChipCalidad('Sector ${o.sector}', Marca.navy),
          if (o.cara.isNotEmpty) ChipCalidad('Cara ${o.cara}', Marca.navy),
          if (o.elementoCodigo.isNotEmpty)
            ChipCalidad(o.elementoCodigo, Marca.navy),
          if (x == null || y == null)
            const ChipCalidad('Sin punto en el plano', Marca.gris),
        ]),
      ]),
    );
  }

  Widget _detalle() {
    final trabajadores = trabajadoresAsignables();
    final editable = !o.aprobada;
    final idsTrabajadores = trabajadores.map((t) => t.id).toSet();
    return TarjetaMarca(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const IconoTinte(Icons.report_outlined, color: Marca.navy),
          const SizedBox(width: 12),
          const Expanded(
            child: Text('Observación',
                style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Marca.tinta)),
          ),
          ChipCalidad(_estado.texto, _estado.color, icono: _estado.icono),
        ]),
        const SizedBox(height: 14),
        DatoCalidad('Descripción', o.descripcion),
        const SizedBox(height: 12),
        const Text('Trabajador responsable',
            style: TextStyle(
                fontSize: 12, color: Marca.gris, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          key: ValueKey('resp-${o.responsableId}'),
          initialValue: idsTrabajadores.contains(o.responsableId)
              ? o.responsableId
              : null,
          isExpanded: true,
          decoration:
              const InputDecoration(prefixIcon: Icon(Icons.person_outline)),
          hint: Text(o.responsableNombre ?? 'Asignar trabajador de RR.HH.'),
          items: [
            for (final t in trabajadores)
              DropdownMenuItem(
                  value: t.id,
                  child: Text(
                      t.cargo == null ? t.nombre : '${t.nombre} · ${t.cargo}',
                      overflow: TextOverflow.ellipsis)),
          ],
          onChanged: editable
              ? (id) {
                  final t = trabajadores.firstWhere((t) => t.id == id);
                  _repo.asignarResponsable(o.id,
                      trabajadorId: t.id, nombre: t.nombre, autor: _autor);
                }
              : null,
        ),
        const SizedBox(height: 12),
        DatoCalidad(
          'Fecha de levantamiento',
          o.fechaLevantamiento == null
              ? 'Aún no se levanta'
              : fechaCorta(o.fechaLevantamiento!),
          icono: Icons.event_outlined,
        ),
        const SizedBox(height: 16),
        FotoEvidenciaCalidad(
          titulo: 'Observación original',
          detalle:
              'Registrada ${fechaCorta(o.fechaCreacion)}${o.creadaPor == null ? '' : ' · ${o.creadaPor}'}',
          color: Marca.error,
          icono: Icons.photo_camera_outlined,
          path: o.fotoPath,
          base64: o.fotoBase64,
          archivoId: o.fotoArchivoId,
        ),
        const SizedBox(height: 14),
        if (_subiendo)
          const SizedBox(
              height: 190, child: Center(child: CircularProgressIndicator()))
        else
          FotoEvidenciaCalidad(
            titulo: 'Detalle levantado (corregido)',
            detalle: o.fechaLevantamiento == null
                ? null
                : 'Subida ${fechaCorta(o.fechaLevantamiento!)}',
            color: verdeCalidad,
            icono: Icons.check_circle_outline,
            path: o.evidenciaLevantamientoPath,
            base64: o.evidenciaLevantamientoBase64,
            archivoId: o.evidenciaArchivoId,
            alAgregar: editable ? _agregarFotoLevantamiento : null,
          ),
        if (o.tieneEvidenciaLevantamiento && editable && !o.porAprobar) ...[
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: _agregarFotoLevantamiento,
            icon: const Icon(Icons.add_a_photo_outlined),
            label: const Text('Subir nueva foto del levantamiento'),
          ),
        ],
        const SizedBox(height: 16),
        if (o.porAprobar && _sesion.esAdministrador)
          Row(children: [
            Expanded(
              flex: 2,
              child: OutlinedButton.icon(
                onPressed: _rechazar,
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
                onPressed: () {
                  _repo.aprobarLevantamiento(o.id, autor: _autor);
                  _avisar('Levantamiento aprobado.');
                },
              ),
            ),
          ])
        else if (o.porAprobar)
          const AvisoMarca(
              'Levantada. Falta que el administrador de calidad la apruebe.',
              color: Marca.naranja)
        else if (o.aprobada)
          AvisoMarca(
            'Aprobada el ${fechaCorta(o.fechaAprobacion!)}${o.aprobadaPor == null ? '' : ' por ${o.aprobadaPor}'}.',
            color: verdeCalidad,
          )
        else if (!o.tieneEvidenciaLevantamiento)
          const AvisoMarca(
              'Para marcarla levantada, sube la foto del detalle corregido.',
              color: Marca.navy),
        const SizedBox(height: 16),
        const Text('Historial',
            style: TextStyle(fontWeight: FontWeight.w700, color: Marca.tinta)),
        const SizedBox(height: 6),
        for (final e in _historial)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Icon(Icons.circle, size: 7, color: Marca.gris)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${fechaHora(e.fecha)} · ${e.texto}${e.autor == null ? '' : ' · ${e.autor}'}',
                  style: const TextStyle(color: Marca.gris, fontSize: 13),
                ),
              ),
            ]),
          ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PaginaMarca(
      titulo: 'Hoja de levantamiento',
      subtitulo:
          'Registro de observación, levantamiento y evidencias de calidad',
      children: [
        Wrap(spacing: 10, runSpacing: 10, children: [
          ChipCalidad(o.id, Marca.navy, icono: Icons.tag),
          ChipCalidad(o.casaNombre, Marca.navy),
          if (o.nivelEtiqueta.isNotEmpty)
            ChipCalidad(o.nivelEtiqueta, Marca.navy),
          ChipCalidad('Partida: ${o.partidaNombre}', Marca.naranja),
        ]),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, c) => c.maxWidth >= 900
              ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(flex: 5, child: _plano()),
                  const SizedBox(width: 16),
                  Expanded(flex: 4, child: _detalle()),
                ])
              : Column(
                  children: [_plano(), const SizedBox(height: 16), _detalle()]),
        ),
      ],
    );
  }
}
