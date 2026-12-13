import 'package:flutter/material.dart';

import '../models/produccion_model.dart';
import 'evidencias_calidad.dart';

/// Pide una foto (cámara o galería), la guarda en el equipo y la sube si hay sesión.
Future<AdjuntoProduccion?> elegirAdjuntoProduccion(
    BuildContext context, String titulo) async {
  final f = await EvidenciasCalidad.instance.elegir(context, titulo: titulo);
  if (f == null) return null;
  final g = await EvidenciasCalidad.instance.guardar(f);
  return AdjuntoProduccion(
      path: g.path,
      base64: g.base64,
      archivoId: g.archivoId,
      fecha: DateTime.now());
}

Future<String?> pedirTexto(BuildContext context,
    {required String titulo,
    required String boton,
    String pista = 'Motivo',
    String inicial = ''}) {
  final c = TextEditingController(text: inicial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(titulo),
      content: TextField(
          controller: c,
          autofocus: true,
          maxLines: 3,
          decoration: InputDecoration(hintText: pista)),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
        FilledButton(
            onPressed: () => Navigator.pop(ctx, c.text), child: Text(boton)),
      ],
    ),
  );
}

Future<bool> confirmar(BuildContext context,
    {required String titulo,
    required String texto,
    required String boton}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(titulo),
      content: Text(texto),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar')),
        FilledButton(
            onPressed: () => Navigator.pop(ctx, true), child: Text(boton)),
      ],
    ),
  );
  return ok == true;
}
