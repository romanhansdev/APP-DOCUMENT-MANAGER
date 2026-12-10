import 'package:flutter/material.dart';

/// Pantalla para módulos apagados hasta su certificación (asistencia / tarja).
/// El servidor también los rechaza, así que esto es solo el aviso visible.
class ModuloDeshabilitadoPage extends StatelessWidget {
  const ModuloDeshabilitadoPage({
    super.key,
    required this.titulo,
    required this.motivo,
  });

  final String titulo;
  final String motivo;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(titulo)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_clock_outlined, size: 56, color: Color(0xFF6B6F80)),
              const SizedBox(height: 16),
              Text(
                '$titulo está apagado',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                motivo,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF6B6F80), height: 1.4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
