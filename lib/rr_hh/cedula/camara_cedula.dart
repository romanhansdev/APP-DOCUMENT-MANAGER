// Cámara del escáner de cédula. En Android e iOS (teléfono y tablet) usa la cámara y el
// lector de texto del equipo (ML Kit, sin enviar la imagen a internet). En web y
// computador no hay lector: allí la ficha se llena a mano.
export 'camara_cedula_stub.dart' if (dart.library.io) 'camara_cedula_io.dart';
