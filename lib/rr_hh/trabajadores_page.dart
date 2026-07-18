import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/trabajadores_data.dart';
import '../data/contratos_data.dart';
import '../data/historial_busquedas_data.dart';
import '../data/rrhh_fecha_ingreso_helper.dart';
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
    'Finiquito en proceso',
    'Finiquitado',
    'Por finiquitar',
    'Por renovar',
    'Vencido',
  ];

  String _estadoSeleccionado = 'Todos';
  String _obraSeleccionada = 'Todas las obras';

  Future<void> _solicitarFiniquito(
    BuildContext context, {
    required String rut,
    required String nombreCompleto,
    required String estadoActual,
  }) async {
    if (estadoActual == 'Finiquito en proceso' ||
        estadoActual == 'Finiquitado') {
      final fechaProgramada =
          ContratosData.obtenerFechaFiniquitoProgramada(rut);
      final fechaTexto = fechaProgramada == null
          ? ''
          : ' para ${_formatearFecha(fechaProgramada)}';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            estadoActual == 'Finiquitado'
                ? '$nombreCompleto ya figura como finiquitado.'
                : '$nombreCompleto ya tiene un finiquito solicitado$fechaTexto.',
          ),
          backgroundColor: const Color(0xFFC8862F),
        ),
      );
      return;
    }

    final formKey = GlobalKey<FormState>();
    final motivoController = TextEditingController();
    final fechaController = TextEditingController();
    DateTime? fechaFiniquito;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Solicitar finiquito'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Indica el motivo y la fecha en que debe ejecutarse el finiquito de $nombreCompleto.',
                    style: const TextStyle(
                      color: RrhhUi.textMuted,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: motivoController,
                    maxLines: 4,
                    decoration: RrhhUi.inputDecoration(
                      'Motivo del finiquito',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Escribe el motivo del finiquito.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: fechaController,
                    readOnly: true,
                    decoration: RrhhUi.inputDecoration(
                      'Fecha programada del finiquito',
                      icon: Icons.event_outlined,
                    ),
                    onTap: () async {
                      final seleccion = await showDatePicker(
                        context: dialogContext,
                        initialDate:
                            DateTime.now().add(const Duration(days: 1)),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (seleccion == null) {
                        return;
                      }
                      fechaFiniquito = seleccion;
                      setDialogState(() {
                        fechaController.text = _formatearFecha(seleccion);
                      });
                    },
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Selecciona la fecha del finiquito.';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState?.validate() != true ||
                    fechaFiniquito == null) {
                  return;
                }
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Pedir finiquito'),
            ),
          ],
        ),
      ),
    );

    if (confirmar != true) {
      return;
    }
    if (!context.mounted) {
      return;
    }

    final actualizado = ContratosData.solicitarFiniquito(
      rut: rut,
      motivo: motivoController.text,
      fechaFiniquito: fechaFiniquito!,
    );
    if (!actualizado) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('No se encontro un contrato base para este trabajador.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    TrabajadoresData.actualizarEstadoTrabajador(
      rut,
      ContratosData.obtenerEstadoLaboral(rut),
      motivoFiniquito: motivoController.text.trim(),
      fechaFiniquitoProgramada: fechaFiniquito,
      fechaSolicitudFiniquito: DateTime.now(),
    );
    if (!context.mounted) {
      return;
    }
    setState(() {});

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '$nombreCompleto quedo con finiquito programado para ${_formatearFecha(fechaFiniquito!)}.',
        ),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> trabajadores =
        TrabajadoresData.obtenerTrabajadores();
    final obrasDisponibles = [
      'Todas las obras',
      ...TrabajadoresData.obtenerObrasDisponibles(),
    ];
    final trabajadoresFiltrados = trabajadores.where((trabajador) {
      final rut = (trabajador['rut'] ?? '').toString();
      final contratoBase = ContratosData.obtenerContratoBasePreferido(rut);
      final estadoContrato = ContratosData.obtenerDecisionRrhh(
        rut,
        trabajador: trabajador,
      );
      final obra =
          (trabajador['hito'] ?? contratoBase?['hito'] ?? '').toString().trim();

      final coincideObra =
          _obraSeleccionada == 'Todas las obras' || obra == _obraSeleccionada;

      final coincideEstado = _estadoSeleccionado == 'Todos' ||
          _estadoSeleccionado == estadoContrato ||
          (_estadoSeleccionado == 'Vencido' && estadoContrato == 'Por renovar');

      return coincideObra && coincideEstado;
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
                          initialValue: _obraSeleccionada,
                          decoration: RrhhUi.inputDecoration(
                            'Filtrar por obra',
                            icon: Icons.apartment_rounded,
                          ),
                          items: obrasDisponibles
                              .map(
                                (obra) => DropdownMenuItem(
                                  value: obra,
                                  child: Text(obra),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() => _obraSeleccionada = value);
                          },
                        ),
                        const SizedBox(height: 10),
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
                            _buildResumenFiltro(trabajadoresFiltrados.length),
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
                                ContratosData.obtenerDecisionRrhh(
                              rut,
                              trabajador: trabajador,
                            );
                            final String fechaIngreso =
                                formatearFechaIngresoTrabajador(
                              trabajador,
                              contratoBase: contratoBase,
                            );
                            final DateTime? fechaFiniquito =
                                ContratosData.obtenerFechaFiniquitoProgramada(
                              rut,
                            );
                            final String obra = (trabajador['hito'] ??
                                    contratoBase?['hito'] ??
                                    '')
                                .toString();

                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: RrhhUi.cardDecoration(),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(22),
                                onTap: () {
                                  HistorialBusquedasData
                                      .registrarTrabajadorConsultado(
                                    rut: rut,
                                    nombreCompleto: '$nombres $apellidos',
                                    estado: estadoContrato,
                                    obra: obra,
                                    origen: 'Listado de trabajadores',
                                  );
                                  Navigator.pushNamed(
                                    context,
                                    '/trabajador_detalle',
                                    arguments: rut,
                                  ).then((_) => setState(() {}));
                                },
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        height: 50,
                                        width: 50,
                                        decoration: BoxDecoration(
                                          color: RrhhUi.surfaceSoft,
                                          borderRadius:
                                              BorderRadius.circular(16),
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
                                            const SizedBox(height: 4),
                                            Text(
                                              'Ingreso: $fechaIngreso',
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
                                            if (fechaFiniquito != null) ...[
                                              const SizedBox(height: 4),
                                              Text(
                                                'Finiquito: ${_formatearFecha(fechaFiniquito)}',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  color: RrhhUi.textMuted,
                                                ),
                                              ),
                                            ],
                                            const SizedBox(height: 10),
                                            Wrap(
                                              spacing: 10,
                                              runSpacing: 10,
                                              crossAxisAlignment:
                                                  WrapCrossAlignment.center,
                                              children: [
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 10,
                                                    vertical: 6,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: RrhhUi.statusTint(
                                                      estadoContrato,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            999),
                                                  ),
                                                  child: Text(
                                                    estadoContrato,
                                                    style: TextStyle(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      fontSize: 12,
                                                      color: RrhhUi.statusColor(
                                                        estadoContrato,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                                OutlinedButton.icon(
                                                  onPressed: () =>
                                                      _solicitarFiniquito(
                                                    context,
                                                    rut: rut,
                                                    nombreCompleto:
                                                        '$nombres $apellidos',
                                                    estadoActual:
                                                        estadoContrato,
                                                  ),
                                                  icon: const Icon(
                                                    Icons
                                                        .assignment_return_outlined,
                                                    size: 18,
                                                  ),
                                                  label: const Text(
                                                      'Pedir finiquito'),
                                                  style:
                                                      OutlinedButton.styleFrom(
                                                    foregroundColor:
                                                        const Color(0xFF9F5A0A),
                                                    side: const BorderSide(
                                                      color: Color(0xFFF0D49A),
                                                    ),
                                                    shape:
                                                        RoundedRectangleBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              999),
                                                    ),
                                                  ),
                                                ),
                                              ],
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

  String _buildResumenFiltro(int total) {
    final partes = <String>['Mostrando $total trabajador(es)'];

    if (_obraSeleccionada != 'Todas las obras') {
      partes.add('obra ${_obraSeleccionada.toLowerCase()}');
    } else {
      partes.add('todas las obras');
    }

    if (_estadoSeleccionado != 'Todos') {
      partes.add('estado ${_estadoSeleccionado.toLowerCase()}');
    }

    return '${partes.join(' · ')}.';
  }

  static String _formatearFecha(DateTime fecha) {
    return DateFormat('dd/MM/yyyy', 'es_CL').format(fecha);
  }
}
