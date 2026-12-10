import 'dart:async';

import 'package:flutter/material.dart';

import '../cumplimiento_api.dart';
import '../cumplimiento_sesion.dart';
import '../widgets/dialogos.dart';
import '../widgets/requiere_sesion_empresa.dart';
import 'ficha_epp_page.dart';

/// Entrega de EPP: busca al trabajador y abre su ficha "Control de EPP".
class EppPage extends StatelessWidget {
  const EppPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Entrega de EPP'),
        actions: [
          ListenableBuilder(
            listenable: CumplimientoSesion.instance,
            builder: (context, _) => CumplimientoSesion.instance.activa
                ? IconButton(tooltip: 'Salir', icon: const Icon(Icons.logout), onPressed: CumplimientoSesion.instance.salir)
                : const SizedBox.shrink(),
          ),
        ],
      ),
      body: RequiereSesionEmpresa(builder: (_) => const _BuscarTrabajador()),
    );
  }
}

class _BuscarTrabajador extends StatefulWidget {
  const _BuscarTrabajador();

  @override
  State<_BuscarTrabajador> createState() => _BuscarTrabajadorState();
}

class _BuscarTrabajadorState extends State<_BuscarTrabajador> {
  final _q = TextEditingController();
  Timer? _espera;
  List<Map<String, dynamic>> _trabajadores = const [];
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _buscar();
  }

  @override
  void dispose() {
    _espera?.cancel();
    _q.dispose();
    super.dispose();
  }

  Future<void> _buscar() async {
    final sesion = CumplimientoSesion.instance;
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final r = await sesion.api.trabajadores(sesion.token!, q: _q.text.trim());
      if (mounted) setState(() => _trabajadores = r);
    } on CumplimientoError catch (e) {
      sesion.manejarError(e);
      if (mounted) setState(() => _error = e.mensaje);
    } catch (_) {
      if (mounted) setState(() => _error = 'No hay conexión con el servidor.');
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _q,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Buscar trabajador por nombre o RUT',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) {
              _espera?.cancel();
              _espera = Timer(const Duration(milliseconds: 350), _buscar);
            },
          ),
        ),
        if (_cargando) const LinearProgressIndicator(),
        if (_error != null) Padding(padding: const EdgeInsets.all(16), child: Text(_error!)),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _buscar,
            child: ListView.separated(
              itemCount: _trabajadores.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final t = _trabajadores[i];
                final consentimiento = t['consentimiento']?.toString();
                return ListTile(
                  leading: CircleAvatar(child: Text(_iniciales(t['nombre']?.toString() ?? ''))),
                  title: Text(t['nombre']?.toString() ?? ''),
                  subtitle: Text([
                    t['rut']?.toString() ?? '',
                    if ((t['cargo'] ?? '').toString().isNotEmpty) t['cargo'].toString(),
                    consentimiento == 'electronica' ? 'Firma con clave' : 'Firma en papel',
                  ].join(' · ')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => FichaEppPage(trabajador: t))),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

String _iniciales(String nombre) {
  final p = nombre.trim().split(RegExp(r'\s+')).where((s) => s.isNotEmpty).take(2);
  return p.map((s) => s[0].toUpperCase()).join();
}

/// Atajo para mostrar errores de la API en pantallas de EPP.
void mostrarErrorApi(BuildContext context, Object e) {
  CumplimientoSesion.instance.manejarError(e);
  avisar(context, e is CumplimientoError ? e.mensaje : 'No hay conexión con el servidor.');
}
