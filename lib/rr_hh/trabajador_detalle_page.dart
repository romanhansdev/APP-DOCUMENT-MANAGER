import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';

import '../data/documentos_trabajador_data.dart';
import '../data/trabajadores_data.dart';
import '../data/contratos_data.dart';
import '../data/rrhh_fecha_ingreso_helper.dart';
import 'rrhh_ui.dart';

class TrabajadorDetallePage extends StatelessWidget {
  final String rutTrabajador;

  const TrabajadorDetallePage({
    super.key,
    required this.rutTrabajador,
  });

  Future<void> _solicitarFiniquito(
    BuildContext context, {
    required String rut,
    required String nombreCompleto,
    required String estadoActual,
  }) async {
    if (estadoActual == 'Finiquito en proceso' ||
        estadoActual == 'Por finiquitar' ||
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

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '$nombreCompleto quedo con finiquito programado para ${_formatearFecha(fechaFiniquito!)}.',
        ),
        backgroundColor: Colors.green,
      ),
    );

    Navigator.pushReplacementNamed(
      context,
      '/trabajador_detalle',
      arguments: rut,
    );
  }

  Future<void> _cargarFiniquito(
    BuildContext context, {
    required String rut,
    required String nombreCompleto,
  }) async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: false,
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
    );

    if (result == null || result.files.isEmpty) {
      return;
    }

    final file = result.files.single;
    DocumentosTrabajadorData.agregarDocumento(
      rutTrabajador: rut,
      tipoDocumento: 'Finiquito',
      nombreArchivo: file.name,
      archivoPath: file.path,
      descripcion: 'Finiquito cargado desde ficha del trabajador',
    );

    final contratoActualizado = ContratosData.marcarFiniquitado(rut);
    TrabajadoresData.actualizarEstadoTrabajador(
      rut,
      'Finiquitado',
      fechaFiniquitoProgramada:
          ContratosData.obtenerFechaFiniquitoProgramada(rut) ?? DateTime.now(),
    );

    if (!context.mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          contratoActualizado
              ? 'Finiquito cargado y $nombreCompleto quedo finiquitado.'
              : 'Finiquito cargado como documento del trabajador.',
        ),
        backgroundColor: Colors.green,
      ),
    );

    Navigator.pushReplacementNamed(
      context,
      '/trabajador_detalle',
      arguments: rut,
    );
  }

  @override
  Widget build(BuildContext context) {
    // ============================
    // OBTENER TRABAJADOR DESDE DATA
    // ============================
    final trabajador = TrabajadoresData.obtenerTrabajadores().firstWhere(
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
    final String email = trabajador['email'] ?? '';
    final String direccion = trabajador['direccion'] ?? '';
    final String cargo = trabajador['cargo'] ?? '';
    final String obra = trabajador['hito'] ?? '';

    // ============================
    // CONTRATO BASE (SI EXISTE)
    // ============================
    final contratoBase =
        ContratosData.obtenerContratoBasePreferido(rutTrabajador);

    final String tipoContrato = contratoBase?['tipo'] ?? 'Sin contrato';
    final String estadoContrato = ContratosData.obtenerEstadoLaboral(
      rutTrabajador,
      trabajador: trabajador,
    );
    final String fechaIngreso = formatearFechaIngresoTrabajador(
      trabajador,
      contratoBase: contratoBase,
    );
    final String motivoFiniquito =
        ContratosData.obtenerMotivoFiniquito(rutTrabajador);
    final DateTime? fechaFiniquito =
        ContratosData.obtenerFechaFiniquitoProgramada(rutTrabajador);
    final DateTime? fechaSolicitudFiniquito =
        ContratosData.obtenerFechaSolicitudFiniquito(rutTrabajador);
    final bool puedeCargarFiniquito =
        estadoContrato == 'Finiquito en proceso' ||
            estadoContrato == 'Por finiquitar' ||
            estadoContrato == 'Finiquitado' ||
            fechaFiniquito != null ||
            motivoFiniquito.isNotEmpty;

    return Scaffold(
      appBar: RrhhUi.appBar('Detalle del trabajador'),
      backgroundColor: RrhhUi.background,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: RrhhUi.cardDecoration(
                color: RrhhUi.surfaceSoft,
                highlighted: true,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$nombres $apellidos',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: RrhhUi.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'RUT: $rutTrabajador',
                    style: const TextStyle(color: RrhhUi.textMuted),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: RrhhUi.statusTint(estadoContrato),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      estadoContrato,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: RrhhUi.statusColor(estadoContrato),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: RrhhUi.cardDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Ficha del trabajador',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      color: RrhhUi.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _infoRow('Empresa', empresa),
                  _infoRow('Tipo empresa', tipoEmpresa),
                  _infoRow('Nacionalidad', nacionalidad),
                  if (email.isNotEmpty) _infoRow('Correo', email),
                  if (direccion.isNotEmpty) _infoRow('Direccion', direccion),
                  if (cargo.isNotEmpty) _infoRow('Cargo', cargo),
                  _infoRow('Fecha ingreso', fechaIngreso),
                  if (obra.isNotEmpty) _infoRow('Obra / hito', obra),
                  _infoRow('Contrato', tipoContrato),
                ],
              ),
            ),
            if (fechaFiniquito != null || motivoFiniquito.isNotEmpty) ...[
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: RrhhUi.cardDecoration(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Seguimiento de finiquito',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: RrhhUi.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (fechaSolicitudFiniquito != null)
                      _infoRow(
                        'Solicitado',
                        _formatearFecha(fechaSolicitudFiniquito),
                      ),
                    if (fechaFiniquito != null)
                      _infoRow(
                        'Fecha finiquito',
                        _formatearFecha(fechaFiniquito),
                      ),
                    if (motivoFiniquito.isNotEmpty)
                      _infoRow('Motivo', motivoFiniquito),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            const Text(
              'Acciones',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 16,
                color: RrhhUi.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            _actionCard(
              icon: Icons.description_outlined,
              title: 'Contratos y anexos',
              subtitle: 'Revisa el historial contractual y adjunta archivos',
              onTap: () {
                Navigator.pushNamed(
                  context,
                  '/contratos_trabajador',
                  arguments: rutTrabajador,
                );
              },
            ),
            const SizedBox(height: 10),
            _actionCard(
              icon: Icons.folder_open_outlined,
              title: 'Documentos del trabajador',
              subtitle: 'Antecedentes, certificados y respaldos',
              onTap: () {
                Navigator.pushNamed(
                  context,
                  '/documentos_trabajador',
                  arguments: rutTrabajador,
                );
              },
            ),
            const SizedBox(height: 10),
            _actionCard(
              icon: Icons.edit_outlined,
              title: 'Editar trabajador',
              subtitle: 'Actualiza datos base y condiciones del vinculo',
              onTap: () {
                Navigator.pushNamed(
                  context,
                  '/editar_trabajador',
                  arguments: rutTrabajador,
                );
              },
            ),
            const SizedBox(height: 10),
            _actionCard(
              icon: Icons.assignment_return_outlined,
              title: 'Pedir finiquito',
              subtitle:
                  'Solicita motivo y fecha programada para cerrar el vinculo.',
              onTap: () => _solicitarFiniquito(
                context,
                rut: rutTrabajador,
                nombreCompleto: '$nombres $apellidos',
                estadoActual: estadoContrato,
              ),
            ),
            if (puedeCargarFiniquito) ...[
              const SizedBox(height: 10),
              _actionCard(
                icon: Icons.upload_file_rounded,
                title: 'Cargar finiquito',
                subtitle:
                    'Adjunta el archivo firmado y guardalo en la carpeta del trabajador.',
                onTap: () => _cargarFiniquito(
                  context,
                  rut: rutTrabajador,
                  nombreCompleto: '$nombres $apellidos',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(
                color: RrhhUi.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: RrhhUi.textPrimary),
            ),
          ),
        ],
      ),
    );
  }

  static String _formatearFecha(DateTime fecha) {
    return DateFormat('dd/MM/yyyy', 'es_CL').format(fecha);
  }

  Widget _actionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: RrhhUi.cardDecoration(),
        child: Row(
          children: [
            Container(
              height: 48,
              width: 48,
              decoration: BoxDecoration(
                color: RrhhUi.surfaceSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: RrhhUi.primaryDark),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: RrhhUi.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: RrhhUi.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: RrhhUi.textMuted),
          ],
        ),
      ),
    );
  }
}
