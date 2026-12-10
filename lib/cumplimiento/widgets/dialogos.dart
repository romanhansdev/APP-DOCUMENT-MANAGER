import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:document_manager/core/platform/abrir_archivo.dart';
import 'package:path_provider/path_provider.dart';

/// Pide el motivo de una anulación. Un registro firmado nunca se borra: se anula y queda auditado.
Future<String?> pedirMotivoAnulacion(BuildContext context, {required String que}) {
  final ctrl = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text('Anular $que'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('No se borra: queda registrado como anulado, con tu nombre y el motivo. Lo ya firmado se conserva.'),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              autofocus: true,
              maxLines: 3,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(labelText: 'Motivo (obligatorio)', border: OutlineInputBorder()),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          FilledButton(
            onPressed: ctrl.text.trim().length < 5 ? null : () => Navigator.pop(context, ctrl.text.trim()),
            child: const Text('Anular'),
          ),
        ],
      ),
    ),
  ).whenComplete(ctrl.dispose);
}

/// Guarda un PDF en la carpeta temporal y lo abre con el visor del teléfono.
Future<void> abrirPdf(Uint8List bytes, String nombre) async {
  final dir = await getTemporaryDirectory();
  final f = File('${dir.path}/${nombre.replaceAll(RegExp(r'[^\w.-]'), '_')}');
  await f.writeAsBytes(bytes, flush: true);
  await abrirArchivo(f.path);
}

void avisar(BuildContext context, String texto) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
}
