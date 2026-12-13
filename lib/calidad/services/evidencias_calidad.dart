import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/config/app_environment.dart';
import '../../core/marca/marca.dart';
import '../../core/platform/escritorio.dart';
import '../../core/remoto/id_unico.dart';
import '../../cumplimiento/cumplimiento_sesion.dart';

/// Foto elegida o tomada, lista para guardar.
class FotoEvidencia {
  const FotoEvidencia({required this.bytes, required this.nombre});

  final Uint8List bytes;
  final String nombre;
}

/// Dónde quedó guardada una foto: copia en el teléfono, en memoria (web) y en el servidor.
class EvidenciaGuardada {
  const EvidenciaGuardada({this.path, this.base64, this.archivoId});

  final String? path;
  final String? base64;
  final String? archivoId;
}

/// Fotos de evidencia de Calidad (observaciones, extras, entregas y manifiestos).
///
/// * Se copian a la carpeta de la app, para que sigan ahí al reabrirla
///   (la ruta temporal de la cámara se borra).
/// * Si hay sesión de empresa, se suben al servidor (`/cumplimiento/archivos`),
///   que guarda la huella SHA-256 y nunca sobrescribe.
class EvidenciasCalidad {
  EvidenciasCalidad._();

  static final EvidenciasCalidad instance = EvidenciasCalidad._();

  final ImagePicker _picker = ImagePicker();

  /// Para tests: carpeta donde se copian las fotos.
  @visibleForTesting
  Directory? carpetaPrueba;

  /// Pregunta si tomar foto o elegir una existente (imagen o PDF del manifiesto).
  Future<FotoEvidencia?> elegir(BuildContext context,
      {String titulo = 'Agregar foto'}) async {
    final fuente = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(titulo,
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Marca.tinta)),
          ),
          if (!esEscritorio)
            ListTile(
              leading:
                  const Icon(Icons.photo_camera_outlined, color: Marca.navy),
              title: const Text('Tomar foto'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
          ListTile(
            leading:
                const Icon(Icons.photo_library_outlined, color: Marca.navy),
            title: const Text('Elegir de la galería o un archivo'),
            onTap: () => Navigator.pop(context, ImageSource.gallery),
          ),
          const SizedBox(height: 8),
        ]),
      ),
    );
    if (fuente == null) return null;
    final x = await _picker.pickImage(
        source: fuenteImagenSegura(fuente), imageQuality: 80, maxWidth: 2200);
    if (x == null) return null;
    final bytes = await x.readAsBytes();
    if (bytes.isEmpty) return null;
    return FotoEvidencia(bytes: bytes, nombre: x.name);
  }

  /// Copia local + subida al servidor si hay sesión. Nunca lanza: lo que no se pudo
  /// subir queda solo en el teléfono y se puede volver a intentar.
  Future<EvidenciaGuardada> guardar(FotoEvidencia f) async {
    final path = await _copiaLocal(f);
    final archivoId = await subir(f);
    return EvidenciaGuardada(
        path: path,
        base64: path == null ? base64Encode(f.bytes) : null,
        archivoId: archivoId);
  }

  /// Para fotos que ya estaban en el teléfono (ruta temporal de la cámara) o en memoria:
  /// las deja en la carpeta de la app y las sube. Devuelve null si no había nada que leer.
  Future<EvidenciaGuardada?> asegurar(
      {String? path, String? base64, String nombre = 'foto.jpg'}) async {
    try {
      Uint8List? bytes;
      if ((base64 ?? '').isNotEmpty) {
        bytes = base64Decode(base64!);
      } else if (!kIsWeb && (path ?? '').isNotEmpty) {
        final f = File(path!);
        if (!await f.exists()) return null;
        bytes = await f.readAsBytes();
        nombre = path.split(Platform.pathSeparator).last;
      }
      if (bytes == null || bytes.isEmpty) return null;
      final foto = FotoEvidencia(bytes: bytes, nombre: nombre);
      final copia = (base64 ?? '').isNotEmpty ? null : await _copiaLocal(foto);
      return EvidenciaGuardada(
          path: copia ?? path, base64: base64, archivoId: await subir(foto));
    } catch (_) {
      return null;
    }
  }

  Future<String?> _copiaLocal(FotoEvidencia f) async {
    if (kIsWeb) return null;
    try {
      final base = carpetaPrueba ?? await getApplicationSupportDirectory();
      final dir = Directory('${base.path}/evidencias_calidad');
      await dir.create(recursive: true);
      final punto = f.nombre.lastIndexOf('.');
      final ext =
          punto == -1 ? 'jpg' : f.nombre.substring(punto + 1).toLowerCase();
      final archivo = File(
          '${dir.path}/${DateTime.now().millisecondsSinceEpoch}-${sufijoUnico(6)}.$ext');
      await archivo.writeAsBytes(f.bytes, flush: true);
      return archivo.path;
    } catch (_) {
      return null;
    }
  }

  /// Sube la foto al servidor. Devuelve su id, o null si no hay sesión o falló.
  Future<String?> subir(FotoEvidencia f) async {
    final token = CumplimientoSesion.instance.token;
    if (token == null) return null;
    try {
      final req = http.MultipartRequest(
          'POST',
          Uri.parse(
              '${AppEnvironment.development.apiBaseUrl}/cumplimiento/archivos'))
        ..headers['Authorization'] = 'Bearer $token'
        ..fields['modulo'] = 'calidad'
        ..files.add(http.MultipartFile.fromBytes('archivo', f.bytes,
            filename: f.nombre));
      final r = await http.Response.fromStream(await req.send());
      if (r.statusCode < 200 || r.statusCode >= 300) return null;
      return (jsonDecode(r.body) as Map)['id']?.toString();
    } catch (_) {
      return null;
    }
  }

  /// URL para ver una foto que está en el servidor.
  static String urlArchivo(String id) =>
      '${AppEnvironment.development.apiBaseUrl}/cumplimiento/archivos/$id';
}
