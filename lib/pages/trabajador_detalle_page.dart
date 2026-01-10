import 'package:flutter/material.dart';

import '../data/trabajadores_data.dart';
import '../data/contratos_data.dart';

class TrabajadorDetallePage extends StatelessWidget {
  final String rutTrabajador;

  const TrabajadorDetallePage({
    super.key,
    required this.rutTrabajador,
  });

  @override
  Widget build(BuildContext context) {
    // ============================
    // OBTENER TRABAJADOR DESDE DATA
    // ============================
    final trabajador = TrabajadoresData.obtenerTrabajadores()
        .firstWhere(
          (t) => t['rut'] == rutTrabajador,
          orElse: () => {},
        );

    // ============================
    // VALIDACIÓN
    // ============================
    if (trabajador.isEmpty) {
      return const Scaffold(
        body: Center(
          child: Text('Trabajador no encontrado'),
        ),
      );
    }

    // ============================
    // DATOS DEL TRABAJADOR
    // ============================
    final String nombres = trabajador['nombres'] ?? '';
    final String apellidos = trabajador['apellidos'] ?? '';
    final String empresa = trabajador['empresa'] ?? '';
    final String nacionalidad = trabajador['nacionalidad'] ?? '';
    final String tipoEmpresa = trabajador['tipo_empresa'] ?? '';

    // ============================
    // CONTRATO BASE (SI EXISTE)
    // ============================
    final contratoBase =
        ContratosData.obtenerContratoBaseVigente(rutTrabajador);

    final String tipoContrato =
        contratoBase?['tipo'] ?? 'Sin contrato';
    final String estadoContrato =
        contratoBase?['estado'] ?? 'Sin contrato';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle del trabajador'),
        backgroundColor: Colors.deepPurple,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ============================
            // DATOS PRINCIPALES
            // ============================
            Text(
              '$nombres $apellidos',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),

            Text('RUT: $rutTrabajador'),
            Text('Empresa: $empresa'),
            Text('Tipo empresa: $tipoEmpresa'),
            Text('Nacionalidad: $nacionalidad'),

            const SizedBox(height: 16),

            // ============================
            // CONTRATO
            // ============================
            Text(
              'Contrato: $tipoContrato',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(
              estadoContrato,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: estadoContrato == 'Vigente'
                    ? Colors.green
                    : estadoContrato == 'Finalizado'
                        ? Colors.red
                        : Colors.grey,
              ),
            ),

            const SizedBox(height: 30),

            // ============================
            // ACCIONES
            // ============================
            ElevatedButton.icon(
              icon: const Icon(Icons.description),
              label: const Text('Contratos y anexos'),
              onPressed: () {
                Navigator.pushNamed(
                  context,
                  '/contratos_trabajador',
                  arguments: rutTrabajador,
                );
              },
            ),

            const SizedBox(height: 12),

            ElevatedButton.icon(
              icon: const Icon(Icons.folder),
              label: const Text('Documentos del trabajador'),
              onPressed: () {
                Navigator.pushNamed(
                  context,
                  '/documentos_trabajador',
                  arguments: rutTrabajador,
                );
              },
            ),

            const SizedBox(height: 12),

            ElevatedButton.icon(
              icon: const Icon(Icons.edit),
              label: const Text('Editar trabajador'),
              onPressed: () {
                Navigator.pushNamed(
                  context,
                  '/editar_trabajador',
                  arguments: rutTrabajador,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
