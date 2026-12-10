import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

/// true en la app de escritorio (Windows, Mac o Linux).
bool get esEscritorio =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.linux);

/// En escritorio no hay cámara para tomar fotos desde la app: se elige un
/// archivo de imagen en su lugar.
ImageSource fuenteImagenSegura(ImageSource fuente) =>
    esEscritorio && fuente == ImageSource.camera
        ? ImageSource.gallery
        : fuente;
