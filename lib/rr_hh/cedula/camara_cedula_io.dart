import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Hay escáner en teléfonos y tablets Android e iOS (iPad incluido).
bool get escaneoDisponible =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

/// Texto reconocido en una foto ya tomada (frente de la cédula o foto de respaldo).
Future<String> reconocerTextoDeArchivo(String path) async {
  if (!escaneoDisponible) return '';
  final lector = TextRecognizer(script: TextRecognitionScript.latin);
  try {
    final r = await lector.processImage(InputImage.fromFilePath(path));
    return r.text;
  } finally {
    await lector.close();
  }
}

/// Vista de la cámara trasera. Con [leerEnVivo] reconoce texto de los cuadros de video
/// (unas 2 veces por segundo) y lo entrega en [alReconocer].
class VistaCamaraCedula extends StatefulWidget {
  const VistaCamaraCedula(
      {super.key,
      required this.leerEnVivo,
      required this.alReconocer,
      this.usarCamara = true});
  final bool leerEnVivo;
  final ValueChanged<String> alReconocer;

  /// false en pruebas y maquetas: muestra solo el fondo.
  final bool usarCamara;

  @override
  State<VistaCamaraCedula> createState() => VistaCamaraCedulaState();
}

class VistaCamaraCedulaState extends State<VistaCamaraCedula>
    with WidgetsBindingObserver {
  CameraController? _camara;
  CameraDescription? _descripcion;
  final _lector = TextRecognizer(script: TextRecognitionScript.latin);
  bool _ocupado = false;
  bool _transmitiendo = false;
  DateTime _ultimo = DateTime.fromMillisecondsSinceEpoch(0);
  String? _error;

  bool get _activa => widget.usarCamara && escaneoDisponible;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (_activa) _iniciar();
  }

  Future<void> _iniciar() async {
    try {
      final camaras = await availableCameras();
      if (camaras.isEmpty) {
        throw CameraException('sin_camara', 'Este equipo no tiene cámara');
      }
      _descripcion = camaras.firstWhere(
          (c) => c.lensDirection == CameraLensDirection.back,
          orElse: () => camaras.first);
      final c = CameraController(
        _descripcion!,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid
            ? ImageFormatGroup.nv21
            : ImageFormatGroup.bgra8888,
      );
      await c.initialize();
      try {
        await c.setFocusMode(FocusMode.auto);
      } catch (_) {}
      if (!mounted) {
        await c.dispose();
        return;
      }
      setState(() => _camara = c);
      await _sincronizarTransmision();
    } on CameraException catch (e) {
      if (mounted) {
        setState(() => _error = e.code == 'CameraAccessDenied' ||
                e.code == 'CameraAccessDeniedWithoutPrompt'
            ? 'Sin permiso para usar la cámara. Actívalo en Ajustes.'
            : 'No se pudo abrir la cámara (${e.description ?? e.code}).');
      }
    }
  }

  Future<void> _sincronizarTransmision() async {
    final c = _camara;
    if (c == null || !c.value.isInitialized) return;
    if (widget.leerEnVivo && !_transmitiendo) {
      _transmitiendo = true;
      await c.startImageStream(_procesar);
    } else if (!widget.leerEnVivo && _transmitiendo) {
      _transmitiendo = false;
      await c.stopImageStream();
    }
  }

  @override
  void didUpdateWidget(covariant VistaCamaraCedula oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.leerEnVivo != widget.leerEnVivo) {
      _sincronizarTransmision();
    }
  }

  Future<void> _procesar(CameraImage img) async {
    if (_ocupado || DateTime.now().difference(_ultimo).inMilliseconds < 450) {
      return;
    }
    final entrada = _entrada(img);
    if (entrada == null) return;
    _ocupado = true;
    _ultimo = DateTime.now();
    try {
      final r = await _lector.processImage(entrada);
      if (mounted && widget.leerEnVivo && r.text.isNotEmpty) {
        widget.alReconocer(r.text);
      }
    } catch (_) {
      // Un cuadro que no se pudo leer no detiene el escaneo.
    } finally {
      _ocupado = false;
    }
  }

  InputImage? _entrada(CameraImage img) {
    final d = _descripcion;
    if (d == null || img.planes.length != 1) return null;
    final formato = InputImageFormatValue.fromRawValue(img.format.raw as int);
    if (formato == null) return null;
    if (Platform.isAndroid && formato != InputImageFormat.nv21) return null;
    if (Platform.isIOS && formato != InputImageFormat.bgra8888) return null;
    final rotacion = Platform.isIOS
        ? InputImageRotation.rotation0deg
        : (InputImageRotationValue.fromRawValue(d.sensorOrientation) ??
            InputImageRotation.rotation0deg);
    final plano = img.planes.first;
    return InputImage.fromBytes(
      bytes: plano.bytes,
      metadata: InputImageMetadata(
        size: Size(img.width.toDouble(), img.height.toDouble()),
        rotation: rotacion,
        format: formato,
        bytesPerRow: plano.bytesPerRow,
      ),
    );
  }

  /// Foto en alta calidad del cuadro actual. Pausa la lectura en vivo mientras dispara.
  Future<String?> tomarFoto() async {
    final c = _camara;
    if (c == null || !c.value.isInitialized || c.value.isTakingPicture) {
      return null;
    }
    final estabaTransmitiendo = _transmitiendo;
    if (estabaTransmitiendo) {
      _transmitiendo = false;
      await c.stopImageStream();
    }
    try {
      final foto = await c.takePicture();
      return foto.path;
    } finally {
      if (estabaTransmitiendo && mounted) await _sincronizarTransmision();
    }
  }

  Future<void> linterna(bool encendida) async {
    try {
      await _camara?.setFlashMode(encendida ? FlashMode.torch : FlashMode.off);
    } catch (_) {}
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final c = _camara;
    if (c == null) return;
    if (state == AppLifecycleState.inactive) {
      _transmitiendo = false;
      _camara = null;
      c.dispose();
    } else if (state == AppLifecycleState.resumed && _activa) {
      _iniciar();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final c = _camara;
    _camara = null;
    if (c != null) {
      if (_transmitiendo) c.stopImageStream().catchError((_) {});
      c.dispose();
    }
    _lector.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _camara;
    if (_error != null) {
      return ColoredBox(
        color: const Color(0xFF0E1526),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(_error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70)),
          ),
        ),
      );
    }
    if (c == null || !c.value.isInitialized) {
      return const ColoredBox(color: Color(0xFF0E1526));
    }
    final tam = c.value.previewSize;
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          // previewSize viene en horizontal; en vertical se invierte.
          width: tam == null
              ? 1
              : (MediaQuery.orientationOf(context) == Orientation.portrait
                  ? tam.height
                  : tam.width),
          height: tam == null
              ? 1
              : (MediaQuery.orientationOf(context) == Orientation.portrait
                  ? tam.width
                  : tam.height),
          child: CameraPreview(c),
        ),
      ),
    );
  }
}
