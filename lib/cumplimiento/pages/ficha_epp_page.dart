import 'package:flutter/material.dart';

import '../cumplimiento_sesion.dart';
import '../widgets/dialogos.dart';
import '../widgets/firma_trabajador_sheet.dart';
import 'epp_page.dart';
import 'nueva_entrega_epp_page.dart';

/// Ficha "Control de EPP" del trabajador: la misma hoja de obra (elemento, fecha de entrega,
/// firma del trabajador, fecha de devolución, firma de bodega y observaciones), pero firmada
/// por el trabajador con su clave y sellada en el servidor.
class FichaEppPage extends StatefulWidget {
  const FichaEppPage({super.key, required this.trabajador});

  final Map<String, dynamic> trabajador;

  @override
  State<FichaEppPage> createState() => _FichaEppPageState();
}

class _FichaEppPageState extends State<FichaEppPage> {
  Map<String, dynamic>? _ficha;
  bool _cargando = true;

  String get _id => widget.trabajador['id'].toString();

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final s = CumplimientoSesion.instance;
    setState(() => _cargando = true);
    try {
      final f = await s.api.fichaEpp(s.token!, _id);
      if (mounted) setState(() => _ficha = f);
    } catch (e) {
      if (mounted) mostrarErrorApi(context, e);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  List<Map<String, dynamic>> get _filas =>
      ((_ficha?['filas'] as List?) ?? const [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

  /// Agrupa los elementos por entrega (folio): se firma y se anula la entrega completa.
  Map<String, List<Map<String, dynamic>>> get _porEntrega {
    final m = <String, List<Map<String, dynamic>>>{};
    for (final f in _filas) {
      m.putIfAbsent(f['entrega_id'].toString(), () => []).add(f);
    }
    return m;
  }

  Future<void> _firmar(String entregaId, String folio) async {
    final s = CumplimientoSesion.instance;
    final r = await pedirFirmaTrabajador(
      context,
      titulo: 'Firma de la entrega $folio',
      detalle:
          'Confirmo que recibí los elementos de protección personal de esta entrega.',
      rutTrabajador: widget.trabajador['rut']?.toString(),
      firmar: (token, clave) => s.api.firmarEntregaEpp(token, entregaId, clave),
    );
    if (r == null || !mounted) return;
    avisar(context, 'Entrega firmada. Huella ${r.sha256.substring(0, 12)}…');
    _cargar();
  }

  Future<void> _anular(String entregaId, String folio) async {
    final motivo =
        await pedirMotivoAnulacion(context, que: 'la entrega $folio');
    if (motivo == null || !mounted) return;
    final s = CumplimientoSesion.instance;
    try {
      await s.api.anularEntregaEpp(s.token!, entregaId, motivo);
      if (mounted) avisar(context, 'Entrega $folio anulada.');
      _cargar();
    } catch (e) {
      if (mounted) mostrarErrorApi(context, e);
    }
  }

  Future<void> _devolucion(Map<String, dynamic> fila) async {
    var observacion = '';
    DateTime fecha = DateTime.now();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text('Devolución: ${fila['elemento']}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event),
                title: Text('Fecha: ${_fecha(fecha)}'),
                onTap: () async {
                  final f = await showDatePicker(
                      context: context,
                      initialDate: fecha,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now());
                  if (f != null) setState(() => fecha = f);
                },
              ),
              TextField(
                onChanged: (valor) => observacion = valor,
                decoration: const InputDecoration(
                    labelText: 'Observación (estado del elemento)'),
              ),
              const SizedBox(height: 8),
              const Text('Queda firmado por bodega a tu nombre.',
                  style: TextStyle(fontSize: 12)),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancelar')),
            FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Registrar')),
          ],
        ),
      ),
    );
    observacion = observacion.trim();
    if (ok != true || !mounted) return;
    final s = CumplimientoSesion.instance;
    try {
      await s.api.registrarDevolucionEpp(
          s.token!, fila['item_id'].toString(), fecha,
          observacion: observacion);
      _cargar();
    } catch (e) {
      if (mounted) mostrarErrorApi(context, e);
    }
  }

  Future<void> _pdf() async {
    final s = CumplimientoSesion.instance;
    try {
      final bytes = await s.api.fichaEppPdf(s.token!, _id);
      await abrirPdf(bytes, 'control-epp-${widget.trabajador['rut']}.pdf');
    } catch (e) {
      if (mounted) mostrarErrorApi(context, e);
    }
  }

  Future<void> _nuevaEntrega() async {
    final creada = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
            builder: (_) =>
                NuevaEntregaEppPage(trabajador: widget.trabajador)));
    if (creada == true) _cargar();
  }

  @override
  Widget build(BuildContext context) {
    final t = (_ficha?['trabajador'] as Map?) ?? widget.trabajador;
    final puedeAnular = CumplimientoSesion.instance.puedeAnular;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Control de EPP'),
        actions: [
          IconButton(
              tooltip: 'PDF de la ficha',
              icon: const Icon(Icons.picture_as_pdf_outlined),
              onPressed: _pdf)
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
          onPressed: _nuevaEntrega,
          icon: const Icon(Icons.add),
          label: const Text('Nueva entrega')),
      body: RefreshIndicator(
        onRefresh: _cargar,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          children: [
            if (_cargando) const LinearProgressIndicator(),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Wrap(
                  spacing: 24,
                  runSpacing: 10,
                  children: [
                    _dato('Nombre', t['nombre']),
                    _dato('RUN', t['rut']),
                    _dato('Cargo', t['cargo']),
                    _dato('Fecha ingreso', t['fecha_ingreso']),
                    _dato('Fecha salida', t['fecha_salida']),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            if (!_cargando && _filas.isEmpty)
              const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Sin entregas registradas.',
                      textAlign: TextAlign.center)),
            for (final entry in _porEntrega.entries)
              _entrega(entry.key, entry.value, puedeAnular),
          ],
        ),
      ),
    );
  }

  Widget _entrega(
      String entregaId, List<Map<String, dynamic>> filas, bool puedeAnular) {
    final primera = filas.first;
    final folio = primera['folio'].toString();
    final estado = primera['estado'].toString();
    final anulada = primera['anulada_en'] != null;
    final firmada =
        !anulada && (estado == 'firmada' || estado == 'papel_registrada');
    final pendiente = !anulada && estado == 'pendiente';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                    child: Text('$folio · ${primera['fecha_entrega']}',
                        style: const TextStyle(fontWeight: FontWeight.w700))),
                Chip(
                  label: Text(primera['firma'].toString()),
                  visualDensity: VisualDensity.compact,
                  backgroundColor: anulada
                      ? Colors.grey.shade300
                      : firmada
                          ? const Color(0xFFE3F6EE)
                          : const Color(0xFFFFF4DE),
                ),
              ],
            ),
            for (final f in filas)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text('${f['elemento']} × ${f['cantidad']}'),
                subtitle: Text([
                  if ((f['observacion'] ?? '').toString().isNotEmpty)
                    'Obs.: ${f['observacion']}',
                  if (f['fecha_devolucion'] != null)
                    'Devuelto ${f['fecha_devolucion']} · recibe ${f['recibido_por_nombre']}',
                  if ((f['observacion_devolucion'] ?? '').toString().isNotEmpty)
                    f['observacion_devolucion'].toString(),
                ].join('\n')),
                trailing: firmada && f['fecha_devolucion'] == null
                    ? TextButton(
                        onPressed: () => _devolucion(f),
                        child: const Text('Devolución'))
                    : null,
              ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (puedeAnular && !anulada)
                  TextButton(
                      onPressed: () => _anular(entregaId, folio),
                      child: const Text('Anular')),
                if (pendiente)
                  FilledButton.icon(
                      onPressed: () => _firmar(entregaId, folio),
                      icon: const Icon(Icons.verified_outlined),
                      label: const Text('Firma del trabajador')),
              ],
            ),
            if (estado == 'papel_pendiente' && !anulada)
              const Text(
                  'El trabajador firma en papel: imprime el comprobante y luego sube el escaneo.',
                  style: TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _dato(String etiqueta, Object? valor) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(etiqueta,
              style: const TextStyle(fontSize: 11, color: Colors.black54)),
          Text((valor ?? '—').toString().isEmpty ? '—' : valor.toString(),
              style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      );
}

String _fecha(DateTime f) =>
    '${f.day.toString().padLeft(2, '0')}-${f.month.toString().padLeft(2, '0')}-${f.year}';
