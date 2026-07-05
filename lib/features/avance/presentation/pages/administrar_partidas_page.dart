import 'package:flutter/material.dart';

import '../../data/models/partida_model.dart';

class AdministrarPartidasPage extends StatefulWidget {
  const AdministrarPartidasPage({
    super.key,
    required this.partidas,
    required this.proyectoId,
    required this.onGuardar,
    required this.onEliminar,
  });

  final List<PartidaModel> partidas;
  final int proyectoId;
  final Future<PartidaModel> Function({
    int? id,
    required String nombre,
    required DateTime fechaInicio,
    required DateTime fechaTermino,
  }) onGuardar;
  final Future<void> Function(int partidaId) onEliminar;

  @override
  State<AdministrarPartidasPage> createState() =>
      _AdministrarPartidasPageState();
}

class _AdministrarPartidasPageState extends State<AdministrarPartidasPage> {
  late final List<PartidaModel> _partidas = [...widget.partidas];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Administrar partidas')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _abrirFormulario(context),
        child: const Icon(Icons.add),
      ),
      body: ListView.separated(
        itemCount: _partidas.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final partida = _partidas[index];
          return ListTile(
            title: Text(partida.nombre),
            subtitle: Text(
              '${_fmt(partida.fechaInicio)} - ${_fmt(partida.fechaTermino)}',
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Editar partida',
                  onPressed: () => _abrirFormulario(context, partida),
                  icon: const Icon(Icons.edit),
                ),
                IconButton(
                  tooltip: 'Eliminar partida',
                  onPressed: () => _confirmarEliminar(context, partida),
                  icon: const Icon(Icons.delete, color: Colors.red),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _abrirFormulario(
    BuildContext context, [
    PartidaModel? existente,
  ]) async {
    final nombreController = TextEditingController(text: existente?.nombre);
    var inicio = existente?.fechaInicio ?? DateTime.now();
    var termino =
        existente?.fechaTermino ?? DateTime.now().add(const Duration(days: 9));

    final guardar = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                existente == null ? 'Nueva partida' : 'Editar partida',
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nombreController,
                    autofocus: true,
                    decoration: const InputDecoration(labelText: 'Nombre'),
                  ),
                  const SizedBox(height: 10),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Inicio: ${_fmt(inicio)}'),
                    trailing: const Icon(Icons.calendar_month),
                    onTap: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: inicio,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2100),
                      );
                      if (date != null) {
                        setDialogState(() => inicio = date);
                      }
                    },
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Término: ${_fmt(termino)}'),
                    trailing: const Icon(Icons.calendar_month),
                    onTap: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: termino,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2100),
                      );
                      if (date != null) {
                        setDialogState(() => termino = date);
                      }
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Guardar'),
                ),
              ],
            );
          },
        );
      },
    );

    final nombre = nombreController.text.trim();
    if (guardar != true || nombre.isEmpty) {
      return;
    }

    final guardada = await widget.onGuardar(
      id: existente?.id,
      nombre: nombre,
      fechaInicio: inicio,
      fechaTermino: termino,
    );
    setState(() {
      final index =
          _partidas.indexWhere((partida) => partida.id == guardada.id);
      if (index == -1) {
        _partidas.add(guardada);
      } else {
        _partidas[index] = guardada;
      }
    });
  }

  Future<void> _confirmarEliminar(
    BuildContext context,
    PartidaModel partida,
  ) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Eliminar partida'),
          content: Text('Se eliminará "${partida.nombre}" y sus avances.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Eliminar'),
            ),
          ],
        );
      },
    );

    if (confirmar == true) {
      await widget.onEliminar(partida.id);
      setState(() {
        _partidas.removeWhere((item) => item.id == partida.id);
      });
    }
  }

  String _fmt(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }
}
