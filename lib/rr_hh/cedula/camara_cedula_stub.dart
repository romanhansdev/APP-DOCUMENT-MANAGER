import 'package:flutter/material.dart';

/// En web no hay cámara con lector de texto.
bool get escaneoDisponible => false;

Future<String> reconocerTextoDeArchivo(String path) async => '';

class VistaCamaraCedula extends StatefulWidget {
  const VistaCamaraCedula(
      {super.key,
      required this.leerEnVivo,
      required this.alReconocer,
      this.usarCamara = true});
  final bool leerEnVivo;
  final ValueChanged<String> alReconocer;
  final bool usarCamara;

  @override
  State<VistaCamaraCedula> createState() => VistaCamaraCedulaState();
}

class VistaCamaraCedulaState extends State<VistaCamaraCedula> {
  Future<String?> tomarFoto() async => null;
  Future<void> linterna(bool encendida) async {}

  @override
  Widget build(BuildContext context) =>
      const ColoredBox(color: Color(0xFF0E1526));
}
