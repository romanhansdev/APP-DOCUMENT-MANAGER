import 'package:flutter/material.dart';

import '../cumplimiento_sesion.dart';
import '../widgets/dialogos.dart';
import '../widgets/firma_trabajador_sheet.dart';
import 'epp_page.dart';

/// Nueva entrega de EPP con los elementos de la hoja de obra (casco, guantes, antiparra,
/// zapatos, tapón auditivo, arnés, mascarilla y lo que la empresa agregue al catálogo).
class NuevaEntregaEppPage extends StatefulWidget {
  const NuevaEntregaEppPage({super.key, required this.trabajador});

  final Map<String, dynamic> trabajador;

  @override
  State<NuevaEntregaEppPage> createState() => _NuevaEntregaEppPageState();
}

class _Linea {
  _Linea(this.id, this.nombre);

  final String id;
  final String nombre;
  int cantidad = 0;
  final TextEditingController observacion = TextEditingController();
}

class _NuevaEntregaEppPageState extends State<NuevaEntregaEppPage> {
  final _obra = TextEditingController();
  DateTime _fecha = DateTime.now();
  List<_Linea> _lineas = const [];
  bool _cargando = true;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _cargarCatalogo();
  }

  @override
  void dispose() {
    _obra.dispose();
    for (final l in _lineas) {
      l.observacion.dispose();
    }
    super.dispose();
  }

  Future<void> _cargarCatalogo() async {
    final s = CumplimientoSesion.instance;
    try {
      final cat = await s.api.catalogoEpp(s.token!);
      if (mounted) setState(() => _lineas = cat.map((c) => _Linea(c['id'].toString(), c['nombre'].toString())).toList());
    } catch (e) {
      if (mounted) mostrarErrorApi(context, e);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _guardar() async {
    final elegidas = _lineas.where((l) => l.cantidad > 0).toList();
    if (elegidas.isEmpty || _obra.text.trim().length < 2) {
      avisar(context, 'Indica la obra y al menos un elemento.');
      return;
    }
    final s = CumplimientoSesion.instance;
    setState(() => _guardando = true);
    try {
      final r = await s.api.crearEntregaEpp(
        s.token!,
        trabajadorId: widget.trabajador['id'].toString(),
        obra: _obra.text.trim(),
        fecha: _fecha,
        items: [
          for (final l in elegidas)
            {
              'eppId': l.id,
              'descripcion': l.nombre,
              'cantidad': l.cantidad,
              if (l.observacion.text.trim().isNotEmpty) 'observacion': l.observacion.text.trim(),
            },
        ],
      );
      if (!mounted) return;
      if (r['modalidad'] == 'electronica') {
        final firma = await pedirFirmaTrabajador(
          context,
          titulo: 'Firma de la entrega ${r['folio']}',
          detalle: 'Confirmo que recibí: ${elegidas.map((l) => '${l.nombre} × ${l.cantidad}').join(', ')}.',
          rutTrabajador: widget.trabajador['rut']?.toString(),
          firmar: (token, clave) => s.api.firmarEntregaEpp(token, r['id'].toString(), clave),
        );
        if (!mounted) return;
        avisar(context, firma == null ? 'Entrega ${r['folio']} creada. Queda pendiente la firma del trabajador.' : 'Entrega ${r['folio']} firmada.');
      } else {
        avisar(context, 'Entrega ${r['folio']} creada para firma en papel (el trabajador no eligió firma electrónica).');
      }
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) mostrarErrorApi(context, e);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Entrega a ${widget.trabajador['nombre']}')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            onPressed: _guardando ? null : _guardar,
            icon: const Icon(Icons.inventory_2_outlined),
            label: const Text('Registrar entrega'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          ),
        ),
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TextField(controller: _obra, decoration: const InputDecoration(labelText: 'Obra', border: OutlineInputBorder())),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event),
                  title: Text('Fecha de entrega: ${_fecha.day}-${_fecha.month}-${_fecha.year}'),
                  onTap: () async {
                    final f = await showDatePicker(context: context, initialDate: _fecha, firstDate: DateTime(2020), lastDate: DateTime.now());
                    if (f != null) setState(() => _fecha = f);
                  },
                ),
                const Divider(),
                for (final l in _lineas)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(child: Text(l.nombre, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
                            IconButton(onPressed: l.cantidad == 0 ? null : () => setState(() => l.cantidad--), icon: const Icon(Icons.remove_circle_outline)),
                            SizedBox(width: 28, child: Text('${l.cantidad}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 16))),
                            IconButton(onPressed: () => setState(() => l.cantidad++), icon: const Icon(Icons.add_circle_outline)),
                          ],
                        ),
                        if (l.cantidad > 0)
                          TextField(controller: l.observacion, decoration: const InputDecoration(isDense: true, labelText: 'Obs. (talla, modelo, estado)')),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}
