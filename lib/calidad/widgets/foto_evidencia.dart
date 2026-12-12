import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/marca/marca.dart';
import '../../cumplimiento/cumplimiento_sesion.dart';
import '../services/evidencias_calidad.dart';

/// Muestra una foto de evidencia desde donde esté: memoria, teléfono o servidor.
/// Si no hay foto y hay `alAgregar`, muestra el recuadro para tomarla o adjuntarla.
class FotoEvidenciaCalidad extends StatelessWidget {
  const FotoEvidenciaCalidad({
    super.key,
    required this.titulo,
    required this.color,
    required this.icono,
    this.detalle,
    this.path,
    this.base64,
    this.archivoId,
    this.alAgregar,
    this.alto = 190,
    this.textoAgregar = 'Tomar foto o adjuntar',
  });

  final String titulo;
  final String? detalle;
  final Color color;
  final IconData icono;
  final String? path;
  final String? base64;
  final String? archivoId;
  final VoidCallback? alAgregar;
  final double alto;
  final String textoAgregar;

  bool get tieneFoto =>
      (base64 ?? '').isNotEmpty ||
      (!kIsWeb && (path ?? '').isNotEmpty) ||
      (archivoId ?? '').isNotEmpty;

  Widget _imagen() {
    final sinFoto = Container(
      color: const Color(0xFFEDEEF3),
      alignment: Alignment.center,
      child:
          const Icon(Icons.broken_image_outlined, color: Marca.gris, size: 32),
    );
    if ((base64 ?? '').isNotEmpty) {
      return Image.memory(base64Decode(base64!),
          fit: BoxFit.cover, errorBuilder: (_, __, ___) => sinFoto);
    }
    if (!kIsWeb && (path ?? '').isNotEmpty && File(path!).existsSync()) {
      return Image.file(File(path!),
          fit: BoxFit.cover, errorBuilder: (_, __, ___) => sinFoto);
    }
    final token = CumplimientoSesion.instance.token;
    if ((archivoId ?? '').isNotEmpty && token != null) {
      return Image.network(
        EvidenciasCalidad.urlArchivo(archivoId!),
        headers: {'Authorization': 'Bearer $token'},
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => sinFoto,
      );
    }
    return sinFoto;
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(icono, size: 18, color: color),
        const SizedBox(width: 6),
        Expanded(
          flex: 3,
          child: Text(titulo,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontWeight: FontWeight.w700, color: Marca.tinta)),
        ),
        if (detalle != null) ...[
          const SizedBox(width: 6),
          Flexible(
            flex: 2,
            child: Text(detalle!,
                textAlign: TextAlign.right,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: Marca.gris)),
          ),
        ],
      ]),
      const SizedBox(height: 8),
      SizedBox(
        height: alto,
        width: double.infinity,
        child: tieneFoto
            ? ClipRRect(
                borderRadius: BorderRadius.circular(16), child: _imagen())
            : Material(
                color: color.withValues(alpha: 0.05),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                      color: color.withValues(alpha: 0.5), width: 1.5),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: alAgregar,
                  child: Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Icon(
                          alAgregar == null
                              ? Icons.hide_image_outlined
                              : Icons.add_a_photo_outlined,
                          color: color,
                          size: 30),
                      const SizedBox(height: 6),
                      Text(
                        alAgregar == null ? 'Sin foto' : textoAgregar,
                        style: TextStyle(
                            color: color, fontWeight: FontWeight.w700),
                      ),
                    ]),
                  ),
                ),
              ),
      ),
    ]);
  }
}

/// Etiqueta de estado con el estilo de la marca.
class ChipCalidad extends StatelessWidget {
  const ChipCalidad(this.texto, this.color, {super.key, this.icono});

  final String texto;
  final Color color;
  final IconData? icono;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icono != null) ...[
            Icon(icono, size: 14, color: color),
            const SizedBox(width: 4)
          ],
          Text(texto,
              style: TextStyle(
                  color: color, fontSize: 12, fontWeight: FontWeight.w700)),
        ]),
      );
}

/// Campo de solo lectura con el mismo aspecto que los campos de la app.
class DatoCalidad extends StatelessWidget {
  const DatoCalidad(this.etiqueta, this.valor, {super.key, this.icono});

  final String etiqueta;
  final String valor;
  final IconData? icono;

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(etiqueta,
            style: const TextStyle(
                fontSize: 12, color: Marca.gris, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
              color: const Color(0xFFEDEEF3),
              borderRadius: BorderRadius.circular(14)),
          child: Row(children: [
            if (icono != null) ...[
              Icon(icono, size: 18, color: Marca.gris),
              const SizedBox(width: 8)
            ],
            Expanded(
                child: Text(valor,
                    style: const TextStyle(color: Marca.tinta, fontSize: 14))),
          ]),
        ),
      ]);
}

const Color verdeCalidad = Color(0xFF1E9E63);

String fechaCorta(DateTime f) {
  String d(int n) => n.toString().padLeft(2, '0');
  return '${d(f.day)}-${d(f.month)}-${f.year}';
}

String fechaHora(DateTime f) {
  String d(int n) => n.toString().padLeft(2, '0');
  return '${d(f.day)}-${d(f.month)} ${d(f.hour)}:${d(f.minute)}';
}
