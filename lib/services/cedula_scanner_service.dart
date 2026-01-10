import 'dart:io';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class CedulaScannerService {
  static Future<Map<String, String>> extraerDatos(File imageFile) async {
    final inputImage = InputImage.fromFile(imageFile);

    final textRecognizer =
        TextRecognizer(script: TextRecognitionScript.latin);

    final RecognizedText recognizedText =
        await textRecognizer.processImage(inputImage);

    final texto = recognizedText.text.toUpperCase();

    textRecognizer.close();

    String rut = '';
    String nombres = '';
    String apellidos = '';
    String nacionalidad = 'Chilena';

    // 🔎 RUT chileno (simple, suficiente para OCR)
    final rutReg = RegExp(r'\b\d{1,2}\.\d{3}\.\d{3}-[\dK]\b');
    final rutMatch = rutReg.firstMatch(texto);
    if (rutMatch != null) {
      rut = rutMatch.group(0)!;
    }

    // 🔎 NOMBRES / APELLIDOS (heurística simple)
    for (final line in texto.split('\n')) {
      if (line.contains('NOMBRES')) {
        nombres = line.replaceAll('NOMBRES', '').trim();
      }
      if (line.contains('APELLIDOS')) {
        apellidos = line.replaceAll('APELLIDOS', '').trim();
      }
    }

    return {
      'rut': rut,
      'nombres': nombres,
      'apellidos': apellidos,
      'nacionalidad': nacionalidad,
    };
  }
}
