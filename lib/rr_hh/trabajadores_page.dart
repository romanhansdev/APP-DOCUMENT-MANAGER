import 'package:flutter/material.dart';
import '../data/trabajadores_data.dart';
import '../data/contratos_data.dart';
import 'rrhh_ui.dart';

class TrabajadoresPage extends StatefulWidget {
  const TrabajadoresPage({super.key});

  @override
  State<TrabajadoresPage> createState() => _TrabajadoresPageState();
}

class _TrabajadoresPageState extends State<TrabajadoresPage> {
  static const List<String> _estados = [
    'Todos',
    'Vigente',
    'Por finiquitar',
    'Finiquitado',
    'Vencido',
  ];

  String _estadoSeleccionado = 'Todos';

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> trabajadores =
        TrabajadoresData.obtenerTrabajadores();
    final trabajadoresFiltrados = trabajadores.where((trabajador) {
      final rut = (trabajador['rut'] ?? '').toString();
      final contratoBase = ContratosData.obtenerContratoBasePreferido(rut);
      final estadoContrato =
          (trabajador['estado'] ?? contratoBase?['estado'] ?? 'Sin contrato')
              .toString();

      return _estadoSeleccionado == 'Todos' ||
          _estadoSeleccionado == estadoContrato;
    }).toList();

    return Scaffold(
      appBar: RrhhUi.appBar('Trabajadores'),
      backgroundColor: RrhhUi.background,
      body: trabajadores.isEmpty
          ? const Center(
              child: Text('No hay trabajadores registrados'),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: RrhhUi.cardDecoration(),
                    child: Column(
                      children: [
                        DropdownButtonFormField<String>(
                          initialValue: _estadoSeleccionado,
                          decoration: RrhhUi.inputDecoration(
                            'Filtrar por estado',
                            icon: Icons.flag_outlined,
                          ),
                          items: _estados
                              .map(
                                (estado) => DropdownMenuItem(
                                  value: estado,
                                  child: Text(estado),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() => _estadoSeleccionado = value);
                          },
                        ),
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            _estadoSeleccionado == 'Todos'
                                ? 'Mostrando todos los trabajadores (${trabajadoresFiltrados.length}).'
                                : 'Mostrando ${trabajadoresFiltrados.length} trabajador(es) con estado ${_estadoSeleccionado.toLowerCase()}.',
                            style: const TextStyle(
                              fontSize: 12,
                              color: RrhhUi.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: trabajadoresFiltrados.isEmpty
                      ? const Center(
                          child: Text(
                            'No hay trabajadores para el estado seleccionado.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          itemCount: trabajadoresFiltrados.length,
                          itemBuilder: (_, index) {
                            final trabajador = trabajadoresFiltrados[index];

                            final String rut = trabajador['rut'] ?? '';
                            final String nombres = trabajador['nombres'] ?? '';
                            final String apellidos =
                                trabajador['apellidos'] ?? '';

                            // Fuente única de verdad del contrato
                            final contratoBase =
                                ContratosData.obtenerContratoBasePreferido(rut);

                            final String tipoContrato =
                                contratoBase?['tipo'] ?? 'Sin contrato';

                            final String estadoContrato =
                                (trabajador['estado'] ??
                                        contratoBase?['estado'] ??
                                        'Sin contrato')
                                    .toString();
                            final String obra =
                                (trabajador['hito'] ?? contratoBase?['hito'] ?? '')
                                    .toString();

                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: RrhhUi.cardDecoration(),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(22),
                                onTap: () {
                                  Navigator.pushNamed(
                                    context,
                                    '/trabajador_detalle',
                                    arguments: rut,
                                  ).then((_) => setState(() {}));
                                },
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        height: 50,
                                        width: 50,
                                        decoration: BoxDecoration(
                                          color: RrhhUi.surfaceSoft,
                                          borderRadius: BorderRadius.circular(16),
                                        ),
                                        child: const Icon(
                                          Icons.person_rounded,
                                          color: RrhhUi.primaryDark,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '$nombres $apellidos',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 16,
                                                color: RrhhUi.textPrimary,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'RUT: $rut',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: RrhhUi.textMuted,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'Contrato: $tipoContrato',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: RrhhUi.textMuted,
                                              ),
                                            ),
                                            if (obra.isNotEmpty) ...[
                                              const SizedBox(height: 4),
                                              Text(
                                                'Obra: $obra',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  color: RrhhUi.textMuted,
                                                ),
                                              ),
                                            ],
                                            const SizedBox(height: 10),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 10,
                                                vertical: 6,
                                              ),
                                              decoration: BoxDecoration(
                                                color: RrhhUi.statusTint(
                                                  estadoContrato,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                              ),
                                              child: Text(
                                                estadoContrato,
                                                style: TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 12,
                                                  color: RrhhUi.statusColor(
                                                    estadoContrato,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.edit_outlined,
                                          color: RrhhUi.textMuted,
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
                ),
              ],
            ),
    );
  }
}
