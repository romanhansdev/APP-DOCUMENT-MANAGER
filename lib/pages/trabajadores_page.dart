import 'package:flutter/material.dart';
import '../data/trabajadores_data.dart';

class TrabajadoresPage extends StatefulWidget {
  const TrabajadoresPage({super.key});

  @override
  State<TrabajadoresPage> createState() => _TrabajadoresPageState();
}

class _TrabajadoresPageState extends State<TrabajadoresPage> {
  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> trabajadores =
        TrabajadoresData.obtenerTrabajadores();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Trabajadores'),
        backgroundColor: Colors.deepPurple,
      ),
      body: trabajadores.isEmpty
          ? const Center(
              child: Text('No hay trabajadores registrados'),
            )
          : ListView.builder(
              itemCount: trabajadores.length,
              itemBuilder: (_, index) {
                final trabajador = trabajadores[index];

                final String rut = trabajador['rut'] ?? '';
                final String nombres = trabajador['nombres'] ?? '';
                final String apellidos = trabajador['apellidos'] ?? '';

                final Map<String, dynamic>? contrato =
                    trabajador['contrato'] as Map<String, dynamic>?;

                final String tipoContrato =
                    contrato?['tipo'] ?? 'Sin contrato';

                final String estado = _estadoContrato(contrato);

                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: InkWell(
                    onTap: () {
                      Navigator.pushNamed(
                        context,
                        '/trabajador_detalle',
                        arguments: rut,
                      ).then((_) => setState(() {}));
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.person,
                            color: Colors.deepPurple,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '$nombres $apellidos',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'RUT: $rut',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Contrato: $tipoContrato',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  estado,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: estado == 'Vigente'
                                        ? Colors.green
                                        : estado == 'Por vencer'
                                            ? Colors.orange
                                            : Colors.red,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.edit,
                              color: Colors.grey,
                            ),
                            onPressed: () {
                              Navigator.pushNamed(
                                context,
                                '/editar_trabajador',
                                arguments: rut,
                              ).then((_) => setState(() {}));
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }

  // =========================
  // ESTADO DEL CONTRATO
  // =========================
  String _estadoContrato(Map<String, dynamic>? contrato) {
    if (contrato == null) return 'Sin contrato';

    final String tipo = contrato['tipo'] ?? '';

    // Indefinido siempre vigente
    if (tipo == 'indefinido') {
      return 'Vigente';
    }

    // ITO / Faena → se evalúa más adelante
    if (tipo == 'ito' || tipo == 'faena') {
      return 'Vigente';
    }

    final String? termino = contrato['fechaTermino'];
    if (termino == null) return 'Vigente';

    final DateTime? fechaTermino = DateTime.tryParse(termino);
    if (fechaTermino == null) return 'Vigente';

    final now = DateTime.now();
    final diasRestantes = fechaTermino.difference(now).inDays;

    if (diasRestantes < 0) return 'Vencido';
    if (diasRestantes <= 7) return 'Por vencer';

    return 'Vigente';
  }
}
