import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/platform/file_bytes_reader.dart';
import '../core/platform/binary_file_exporter.dart';
import '../data/planilla_sueldos_data.dart';
import 'data/rrhh_session.dart';
import 'services/planilla_excel_service.dart';
import 'rrhh_ui.dart';

class SueldosPlanillaPage extends StatefulWidget {
  const SueldosPlanillaPage({
    super.key,
    this.obraInicial,
    this.fechaInicial,
  });

  final String? obraInicial;
  final DateTime? fechaInicial;

  @override
  State<SueldosPlanillaPage> createState() => _SueldosPlanillaPageState();
}

class _SueldosPlanillaPageState extends State<SueldosPlanillaPage> {
  final PlanillaSueldosRepository _repository =
      PlanillaSueldosRepository.instance;
  final RrhhSession _session = RrhhSession.instance;
  final NumberFormat _currencyFormat = NumberFormat.currency(
    locale: 'es_CL',
    symbol: r'$',
    decimalDigits: 0,
  );
  final Map<String, TextEditingController> _horaControllers = {};
  final Map<String, TextEditingController> _diaControllers = {};
  final Map<String, TextEditingController> _anticipoControllers = {};

  DateTime _mesSeleccionado = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    1,
  );
  String? _obraSeleccionada;

  @override
  void initState() {
    super.initState();
    final fechaBase = widget.fechaInicial ?? DateTime.now();
    _mesSeleccionado = DateTime(fechaBase.year, fechaBase.month, 1);
    _obraSeleccionada = widget.obraInicial;
    _repository.addListener(_refrescar);
  }

  @override
  void dispose() {
    _repository.removeListener(_refrescar);
    for (final controller in _horaControllers.values) {
      controller.dispose();
    }
    for (final controller in _diaControllers.values) {
      controller.dispose();
    }
    for (final controller in _anticipoControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _refrescar() {
    if (mounted) {
      setState(() {});
    }
  }

  int _diasDelMes(DateTime mes) {
    return DateUtils.getDaysInMonth(mes.year, mes.month);
  }

  String _mesEtiqueta(DateTime fecha) {
    return DateFormat('MMMM yyyy', 'es_CL').format(fecha);
  }

  String _horaMarcacionEtiqueta(DateTime fecha) {
    return DateFormat('dd/MM HH:mm', 'es_CL').format(fecha);
  }

  String _diaEtiqueta(int dia) {
    final fecha = DateTime(_mesSeleccionado.year, _mesSeleccionado.month, dia);
    final etiqueta = DateFormat('EE', 'es_CL').format(fecha);
    return etiqueta.replaceAll('.', '').substring(0, 2).toUpperCase();
  }

  String _jornadaEtiqueta(double valor) {
    if (valor == valor.roundToDouble()) {
      return valor.toInt().toString();
    }
    return valor.toStringAsFixed(1);
  }

  TextEditingController _controllerFor({
    required Map<String, TextEditingController> store,
    required String key,
    required String text,
  }) {
    final controller = store.putIfAbsent(
      key,
      () => TextEditingController(text: text),
    );
    if (!controller.selection.isValid && controller.text != text) {
      controller.text = text;
    }
    return controller;
  }

  double _parseMonto(String text) {
    final limpio = text.replaceAll('.', '').replaceAll(',', '.').trim();
    return double.tryParse(limpio) ?? 0;
  }

  double _valorHoraDesdeDia(double valorDia) {
    return valorDia <= 0 ? 0 : valorDia / 8;
  }

  void _guardarValores(RegistroPlanillaTrabajador item) {
    final keyBase = '${_repository.claveMes(_mesSeleccionado)}-${item.rut}';
    final valorDia = _parseMonto(_diaControllers[keyBase]?.text ?? '0');
    final valorHora = _valorHoraDesdeDia(valorDia);
    final anticipo = _parseMonto(_anticipoControllers[keyBase]?.text ?? '0');
    final horaController = _horaControllers[keyBase];
    if (horaController != null) {
      horaController.text = valorHora.toStringAsFixed(0);
    }

    _repository.actualizarValoresTrabajador(
      fecha: _mesSeleccionado,
      rut: item.rut,
      valorHora: valorHora,
      valorDia: valorDia,
      anticipo: anticipo,
    );
  }

  Future<void> _mostrarDetalleAsistencia({
    required RegistroPlanillaTrabajador item,
    required int dia,
  }) async {
    final solicitudPendiente = _repository.obtenerSolicitudPendiente(
      _mesSeleccionado,
      rut: item.rut,
      dia: dia,
    );
    if (solicitudPendiente != null) {
      await _revisarSolicitudCambioAsistencia(
        solicitud: solicitudPendiente,
      );
      return;
    }

    final estadoActual = item.estadoDia(dia);
    final fechaMarcacionActual = item.fechaMarcacionDia(dia);

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Asistencia del dia $dia',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: RrhhUi.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                item.nombreCompleto,
                style: const TextStyle(
                  color: RrhhUi.textMuted,
                  height: 1.35,
                ),
              ),
              if (fechaMarcacionActual != null) ...[
                const SizedBox(height: 6),
                Text(
                  'Ultima marcacion: ${_horaMarcacionEtiqueta(fechaMarcacionActual)}',
                  style: const TextStyle(
                    color: RrhhUi.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: RrhhUi.surfaceSoft,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: RrhhUi.border),
                ),
                child: Row(
                  children: [
                    Icon(
                      _iconoEstadoAsistencia(estadoActual),
                      color: _stateAccentColor(estadoActual),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Estado actual: ${estadoActual.etiqueta}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: RrhhUi.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'El administrador visualiza la asistencia cargada por supervisores y solo interviene cuando hay una solicitud de cambio pendiente.',
                style: TextStyle(
                  color: RrhhUi.textMuted,
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 18),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  style: RrhhUi.primaryButtonStyle,
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Entendido'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _revisarSolicitudCambioAsistencia({
    required SolicitudCambioAsistenciaPlanilla solicitud,
  }) async {
    final accion = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Solicitud de cambio de asistencia',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: RrhhUi.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${solicitud.nombreTrabajador} · ${solicitud.obra}',
                style: const TextStyle(
                  color: RrhhUi.textMuted,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _buildMetricPill('Dia ${solicitud.dia}'),
                  _buildMetricPill(
                    '${solicitud.estadoActual.etiqueta} -> ${solicitud.estadoSolicitado.etiqueta}',
                  ),
                  _buildMetricPill(solicitud.estadoSolicitud.etiqueta),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Motivo de la solicitud',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: RrhhUi.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8EA),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFF0D49A)),
                ),
                child: Text(
                  solicitud.justificacion,
                  style: const TextStyle(
                    color: RrhhUi.textMuted,
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Solicitado el ${DateFormat('dd/MM/yyyy HH:mm').format(solicitud.fechaSolicitud)}',
                style: const TextStyle(
                  color: RrhhUi.textMuted,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  ElevatedButton.icon(
                    onPressed: () => Navigator.pop(context, 'aprobar'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2E8B57),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.verified_rounded),
                    label: const Text('Aprobar cambio'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.pop(context, 'rechazar'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFC75A5A),
                      side: const BorderSide(color: Color(0xFFC75A5A)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.close_rounded),
                    label: const Text('Rechazar cambio'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (accion == 'aprobar') {
      _repository.aprobarSolicitudCambioAsistencia(
        fecha: _mesSeleccionado,
        solicitudId: solicitud.id,
      );
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Cambio aprobado para ${solicitud.nombreTrabajador}, dia ${solicitud.dia}.',
          ),
        ),
      );
    } else if (accion == 'rechazar') {
      _repository.rechazarSolicitudCambioAsistencia(
        fecha: _mesSeleccionado,
        solicitudId: solicitud.id,
      );
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Solicitud rechazada para ${solicitud.nombreTrabajador}, dia ${solicitud.dia}.',
          ),
        ),
      );
    }
  }

  Future<void> _agregarRespaldoTarifa() async {
    final formKey = GlobalKey<FormState>();
    final referenciaController = TextEditingController();
    final montoController = TextEditingController();
    var frecuencia = FrecuenciaTarifaPlanilla.semanal;
    var origen = OrigenTarifaPlanilla.digital;
    PlatformFile? archivo;
    Uint8List? fotoBytes;

    Future<void> seleccionarFoto(StateSetter setDialogState) async {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        withData: true,
      );
      if (result == null || result.files.isEmpty) {
        return;
      }

      final seleccionado = result.files.single;
      Uint8List? bytes = seleccionado.bytes;
      if ((bytes == null || bytes.isEmpty) && seleccionado.path != null) {
        bytes = await readFileBytesFromPath(seleccionado.path!);
      }

      setDialogState(() {
        archivo = seleccionado;
        fotoBytes = bytes;
      });
    }

    final creado = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Subir tarifa semanal o diaria'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<FrecuenciaTarifaPlanilla>(
                    initialValue: frecuencia,
                    decoration: RrhhUi.inputDecoration('Tipo de carga'),
                    items: FrecuenciaTarifaPlanilla.values
                        .map(
                          (item) => DropdownMenuItem(
                            value: item,
                            child: Text(item.etiqueta),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value == null) return;
                      setDialogState(() {
                        frecuencia = value;
                      });
                    },
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<OrigenTarifaPlanilla>(
                    initialValue: origen,
                    decoration: RrhhUi.inputDecoration('Soporte'),
                    items: OrigenTarifaPlanilla.values
                        .map(
                          (item) => DropdownMenuItem(
                            value: item,
                            child: Text(item.etiqueta),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value == null) return;
                      setDialogState(() {
                        origen = value;
                      });
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: referenciaController,
                    decoration: RrhhUi.inputDecoration(
                      'Referencia',
                      helper: 'Ej: Semana 1 mayo / Tarifa dia 06-05',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Ingresa una referencia.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: montoController,
                    keyboardType: TextInputType.number,
                    decoration: RrhhUi.inputDecoration('Monto de la tarifa'),
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: () => seleccionarFoto(setDialogState),
                    style: RrhhUi.secondaryButtonStyle,
                    icon: const Icon(Icons.add_a_photo_outlined),
                    label: Text(
                      archivo == null
                          ? 'Subir foto de la tarifa'
                          : 'Cambiar foto',
                    ),
                  ),
                  if (fotoBytes != null) ...[
                    const SizedBox(height: 14),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.memory(
                        fotoBytes!,
                        height: 150,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ],
                  if (archivo != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      archivo!.name,
                      style: const TextStyle(
                        color: RrhhUi.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () {
                if (formKey.currentState?.validate() != true) {
                  return;
                }
                Navigator.pop(context, true);
              },
              style: RrhhUi.primaryButtonStyle,
              child: const Text('Guardar tarifa'),
            ),
          ],
        ),
      ),
    );

    if (creado != true) {
      return;
    }

    _repository.agregarRespaldoTarifa(
      fecha: _mesSeleccionado,
      referencia: referenciaController.text,
      frecuencia: frecuencia,
      origen: origen,
      monto: _parseMonto(montoController.text),
      fotoBytes: fotoBytes,
      fotoNombre: archivo?.name,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Tarifa y respaldo guardados correctamente.'),
      ),
    );
  }

  Future<void> _exportarExcel({
    required List<RegistroPlanillaTrabajador> planilla,
  }) async {
    if (planilla.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No hay trabajadores para exportar en esta planilla.'),
        ),
      );
      return;
    }

    try {
      final tarjas = _repository.obtenerTarjasAsistenciaDiaria(
        _mesSeleccionado,
        obra: _obraSeleccionada,
      );
      final export = PlanillaExcelService.build(
        mes: _mesSeleccionado,
        planilla: planilla,
        tarjas: tarjas,
        obra: _obraSeleccionada,
      );

      await exportBinaryFile(
        bytes: export.bytes,
        filename: export.filename,
        mimeType:
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      );

      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Planilla exportada: ${export.filename}'),
        ),
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo exportar la planilla a Excel.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_session.esSupervisorObra) {
      return Scaffold(
        appBar: RrhhUi.appBar('Sueldos y planilla'),
        backgroundColor: RrhhUi.background,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 520),
              padding: const EdgeInsets.all(24),
              decoration: RrhhUi.cardDecoration(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.lock_outline_rounded,
                    size: 42,
                    color: RrhhUi.primaryDark,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Acceso solo para administradores',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: RrhhUi.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'La pantalla de sueldos y planilla queda reservada para administracion. Como supervisor debes trabajar desde Cargar asistencia.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: RrhhUi.textMuted,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pushReplacementNamed(
                        context,
                        '/cargar_asistencia',
                      );
                    },
                    style: RrhhUi.primaryButtonStyle,
                    icon: const Icon(Icons.fact_check_rounded),
                    label: const Text('Ir a cargar asistencia'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final planillaCompleta = _repository.obtenerPlanillaMes(_mesSeleccionado);
    final obras = _repository.obtenerObrasDisponibles(_mesSeleccionado);
    if (_obraSeleccionada != null && !obras.contains(_obraSeleccionada)) {
      _obraSeleccionada = null;
    }
    final planilla = _repository.obtenerPlanillaMesPorObra(
      _mesSeleccionado,
      obra: _obraSeleccionada,
    );
    final respaldos = _repository.obtenerRespaldosMes(_mesSeleccionado);
    final diasMes = _diasDelMes(_mesSeleccionado);
    final totalBruto = planilla.fold<double>(
      0,
      (total, item) => total + item.totalBruto,
    );
    final totalDescuentos = planilla.fold<double>(
      0,
      (total, item) => total + item.descuentoAplicado,
    );
    final totalSaldoAnticipo = planilla.fold<double>(
      0,
      (total, item) => total + item.saldoAnticipoPendiente,
    );
    final totalPagar = planilla.fold<double>(
      0,
      (total, item) => total + item.totalPagar,
    );
    final totalDias = planilla.fold<double>(
      0,
      (total, item) => total + item.totalDias,
    );
    final tarifasSemanales = respaldos
        .where((item) => item.frecuencia == FrecuenciaTarifaPlanilla.semanal)
        .length;
    final tarifasDiarias = respaldos
        .where((item) => item.frecuencia == FrecuenciaTarifaPlanilla.diaria)
        .length;
    final tarifasDigitales = respaldos
        .where((item) => item.origen == OrigenTarifaPlanilla.digital)
        .length;
    final tarifasFisicas = respaldos
        .where((item) => item.origen == OrigenTarifaPlanilla.fisica)
        .length;

    return Scaffold(
      appBar: RrhhUi.appBar('Sueldos y planilla'),
      backgroundColor: RrhhUi.background,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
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
                const Text(
                  'Planilla de sueldos y jornales',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: RrhhUi.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Controla valor dia, anticipos, tickets trabajados y respaldos de tarifa fisica o digital en un solo lugar. La asistencia marcada por el supervisor se refleja aqui automaticamente.',
                  style: TextStyle(
                    color: RrhhUi.textMuted,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 18),
                DropdownButtonFormField<String?>(
                  initialValue: _obraSeleccionada,
                  decoration: RrhhUi.inputDecoration('Obra'),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Todas las obras'),
                    ),
                    ...obras.map(
                      (obra) => DropdownMenuItem<String?>(
                        value: obra,
                        child: Text(obra),
                      ),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _obraSeleccionada = value;
                    });
                  },
                ),
                const SizedBox(height: 14),
                if (_obraSeleccionada != null) ...[
                  _buildMetricPill('Obra ${_obraSeleccionada!}'),
                  const SizedBox(height: 14),
                ],
                Row(
                  children: [
                    IconButton(
                      onPressed: () {
                        setState(() {
                          _mesSeleccionado = DateTime(_mesSeleccionado.year,
                              _mesSeleccionado.month - 1, 1);
                        });
                      },
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Expanded(
                      child: Text(
                        _mesEtiqueta(_mesSeleccionado),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: RrhhUi.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        setState(() {
                          _mesSeleccionado = DateTime(_mesSeleccionado.year,
                              _mesSeleccionado.month + 1, 1);
                        });
                      },
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _exportarExcel(planilla: planilla),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: RrhhUi.primaryDark,
                        side: const BorderSide(color: RrhhUi.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: const Icon(Icons.table_view_rounded),
                      label: const Text('Exportar Excel'),
                    ),
                    _buildMetricPill(
                      '${planilla.length}/${planillaCompleta.length} trabajadores',
                    ),
                    _buildMetricPill(
                      '${_jornadaEtiqueta(totalDias)} jornales marcados',
                    ),
                    _buildMetricPill(
                        'Bruto ${_currencyFormat.format(totalBruto)}'),
                    _buildMetricPill(
                        'Liquido ${_currencyFormat.format(totalPagar)}'),
                    _buildMetricPill('${respaldos.length} respaldos'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          ...planilla.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _buildTrabajadorCard(
                item: item,
                diasMes: diasMes,
              ),
            ),
          ),
          if (planilla.isEmpty)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: RrhhUi.surfaceSoft,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Text(
                'No hay trabajadores asociados a la obra seleccionada en esta planilla mensual.',
                style: TextStyle(
                  color: RrhhUi.textMuted,
                  height: 1.35,
                ),
              ),
            ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: RrhhUi.cardDecoration(
              color: RrhhUi.surfaceSoft,
              highlighted: true,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Cierre mensual estimado',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: RrhhUi.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Este cierre acumula los dias trabajados del mes y calcula cuanto corresponde pagar segun jornal y descuento por anticipo.',
                  style: TextStyle(
                    color: RrhhUi.textMuted,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _buildMetricPill(
                        'Bruto ${_currencyFormat.format(totalBruto)}'),
                    _buildMetricPill(
                      'Descuento ${_currencyFormat.format(totalDescuentos)}',
                    ),
                    _buildMetricPill(
                      'Liquido ${_currencyFormat.format(totalPagar)}',
                    ),
                    if (totalSaldoAnticipo > 0)
                      _buildMetricPill(
                        'Saldo anticipo ${_currencyFormat.format(totalSaldoAnticipo)}',
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: RrhhUi.cardDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Tarifas y respaldos del mes',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: RrhhUi.textPrimary,
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: _agregarRespaldoTarifa,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: RrhhUi.primaryDark,
                        side: const BorderSide(color: RrhhUi.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: const Icon(Icons.upload_file_outlined),
                      label: const Text('Subir'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Sube aqui la tarifa semanal o diaria y deja marcado si corresponde a respaldo fisico o digital, adjuntando su foto cuando la tengas.',
                  style: TextStyle(
                    color: RrhhUi.textMuted,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _buildMetricPill('$tarifasSemanales semanales'),
                    _buildMetricPill('$tarifasDiarias diarias'),
                    _buildMetricPill('$tarifasDigitales digitales'),
                    _buildMetricPill('$tarifasFisicas fisicas'),
                  ],
                ),
                const SizedBox(height: 16),
                if (respaldos.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: RrhhUi.surfaceSoft,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Text(
                      'Todavia no has subido respaldos de tarifa para este mes.',
                      style: TextStyle(
                        color: RrhhUi.textMuted,
                      ),
                    ),
                  )
                else
                  ...respaldos.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildRespaldoCard(item),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrabajadorCard({
    required RegistroPlanillaTrabajador item,
    required int diasMes,
  }) {
    final keyBase = '${_repository.claveMes(_mesSeleccionado)}-${item.rut}';
    final horaController = _controllerFor(
      store: _horaControllers,
      key: keyBase,
      text: item.valorHora.toStringAsFixed(0),
    );
    final diaController = _controllerFor(
      store: _diaControllers,
      key: keyBase,
      text: item.valorDia.toStringAsFixed(0),
    );
    final anticipoController = _controllerFor(
      store: _anticipoControllers,
      key: keyBase,
      text: item.anticipo.toStringAsFixed(0),
    );
    final solicitudesPendientes = _repository.obtenerSolicitudesTrabajador(
      _mesSeleccionado,
      rut: item.rut,
      soloPendientes: true,
    );
    final totalPresentes =
        _contarEstado(item, diasMes, EstadoAsistenciaPlanilla.presente);
    final totalMedioDia =
        _contarEstado(item, diasMes, EstadoAsistenciaPlanilla.medioDia);
    final totalAusentes =
        _contarEstado(item, diasMes, EstadoAsistenciaPlanilla.ausente);
    final totalPendientes =
        _contarEstado(item, diasMes, EstadoAsistenciaPlanilla.pendiente);
    final fechasMarcacion = item.marcacionPorDia.values.toList()
      ..sort((a, b) => b.compareTo(a));
    final ultimaMarcacion =
        fechasMarcacion.isEmpty ? null : fechasMarcacion.first;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: RrhhUi.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: RrhhUi.surfaceSoft,
                foregroundColor: RrhhUi.primaryDark,
                child: Text(
                  item.nombreCompleto.isEmpty ? '?' : item.nombreCompleto[0],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.nombreCompleto,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: RrhhUi.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${item.cargo} · ${item.obra}',
                      style: const TextStyle(
                        color: RrhhUi.textMuted,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: RrhhUi.surfaceSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${_jornadaEtiqueta(item.totalDias)} jornales',
                  style: const TextStyle(
                    color: RrhhUi.primaryDark,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Linea salarial editable',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: RrhhUi.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'El valor hora se calcula automaticamente segun el valor dia. Aqui ajustas valor dia y anticipo por trabajador.',
            style: TextStyle(
              color: RrhhUi.textMuted,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _buildMoneyField(
                label: 'Valor hora',
                controller: horaController,
                readOnly: true,
                helperText: 'Calculado desde valor dia',
              ),
              _buildMoneyField(
                label: 'Valor dia',
                controller: diaController,
                onSaved: () => _guardarValores(item),
                onChanged: (value) {
                  horaController.text = _valorHoraDesdeDia(
                    _parseMonto(value),
                  ).toStringAsFixed(0);
                  _guardarValores(item);
                },
              ),
              _buildMoneyField(
                label: 'Anticipo',
                controller: anticipoController,
                onSaved: () => _guardarValores(item),
                onChanged: (_) => _guardarValores(item),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: RrhhUi.surfaceSoft,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: RrhhUi.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 42,
                      width: 42,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: RrhhUi.border),
                      ),
                      child: const Icon(
                        Icons.fact_check_outlined,
                        color: RrhhUi.primaryDark,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Panel de asistencia validada',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: RrhhUi.textPrimary,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Aqui ves la asistencia cargada por supervisores con un resumen mensual y alertas de objeciones pendientes.',
                            style: TextStyle(
                              color: RrhhUi.textMuted,
                              fontSize: 12,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (solicitudesPendientes.isNotEmpty)
                      _buildAttendanceSummaryChip(
                        label: 'Objeciones',
                        value: solicitudesPendientes.length.toString(),
                        foreground: const Color(0xFF9A6A12),
                        background: const Color(0xFFFFF1D9),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _buildAttendanceSummaryChip(
                      label: 'Presentes',
                      value: totalPresentes.toString(),
                      foreground: const Color(0xFF2E8B57),
                      background: const Color(0xFFE5F4EC),
                    ),
                    _buildAttendanceSummaryChip(
                      label: 'Medio dia',
                      value: totalMedioDia.toString(),
                      foreground: const Color(0xFF4A7BB7),
                      background: const Color(0xFFE8F1FF),
                    ),
                    _buildAttendanceSummaryChip(
                      label: 'Ausentes',
                      value: totalAusentes.toString(),
                      foreground: const Color(0xFFC75A5A),
                      background: const Color(0xFFFBE5E5),
                    ),
                    _buildAttendanceSummaryChip(
                      label: 'Pendientes',
                      value: totalPendientes.toString(),
                      foreground: RrhhUi.textMuted,
                      background: Colors.white,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    _buildAttendanceLegendItem(
                      label: 'Presente',
                      color: const Color(0xFF2E8B57),
                    ),
                    _buildAttendanceLegendItem(
                      label: 'Medio dia',
                      color: const Color(0xFF4A7BB7),
                    ),
                    _buildAttendanceLegendItem(
                      label: 'Ausente',
                      color: const Color(0xFFC75A5A),
                    ),
                    _buildAttendanceLegendItem(
                      label: 'Pendiente',
                      color: RrhhUi.textMuted,
                    ),
                    _buildAttendanceLegendItem(
                      label: 'Con objecion',
                      color: const Color(0xFF9A6A12),
                    ),
                  ],
                ),
                if (solicitudesPendientes.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF8EA),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFF0D49A)),
                    ),
                    child: const Text(
                      'Los tickets amarillos tienen una objecion del supervisor. Al tocarlos puedes revisar el motivo y aprobar o rechazar el cambio.',
                      style: TextStyle(
                        color: Color(0xFF9A6A12),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: List.generate(diasMes, (index) {
                      final dia = index + 1;
                      final solicitudPendiente =
                          _repository.obtenerSolicitudPendiente(
                        _mesSeleccionado,
                        rut: item.rut,
                        dia: dia,
                      );
                      final estadoActual = item.estadoDia(dia);
                      final ticketColor = solicitudPendiente != null
                          ? const Color(0xFF9A6A12)
                          : _stateAccentColor(estadoActual);
                      final ticketBackground = solicitudPendiente != null
                          ? const Color(0xFFFFF1D9)
                          : _stateSoftColor(estadoActual);
                      final ticketBorder = solicitudPendiente != null
                          ? const Color(0xFFE59B2F)
                          : ticketColor.withValues(alpha: 0.28);
                      final ticketTextColor = solicitudPendiente != null
                          ? const Color(0xFF9A6A12)
                          : estadoActual == EstadoAsistenciaPlanilla.presente
                              ? Colors.white
                              : ticketColor;

                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: InkWell(
                          onTap: () {
                            _mostrarDetalleAsistencia(
                              item: item,
                              dia: dia,
                            );
                          },
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            width: 62,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: estadoActual ==
                                          EstadoAsistenciaPlanilla.presente &&
                                      solicitudPendiente == null
                                  ? ticketColor
                                  : ticketBackground,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: ticketBorder),
                              boxShadow: [
                                BoxShadow(
                                  color: ticketColor.withValues(alpha: 0.10),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                Text(
                                  dia.toString().padLeft(2, '0'),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: ticketTextColor,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _diaEtiqueta(dia),
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: estadoActual ==
                                                EstadoAsistenciaPlanilla
                                                    .presente &&
                                            solicitudPendiente == null
                                        ? Colors.white70
                                        : ticketTextColor,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Icon(
                                  solicitudPendiente != null
                                      ? Icons.hourglass_top_rounded
                                      : _iconoEstadoAsistencia(estadoActual),
                                  size: 18,
                                  color: estadoActual ==
                                              EstadoAsistenciaPlanilla
                                                  .presente &&
                                          solicitudPendiente == null
                                      ? Colors.white
                                      : ticketTextColor,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (solicitudesPendientes.isNotEmpty) ...[
            const Text(
              'Solicitudes pendientes de aprobacion',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: RrhhUi.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            ...solicitudesPendientes.map(
              (solicitud) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _buildSolicitudCard(solicitud),
              ),
            ),
            const SizedBox(height: 6),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _buildMetricPill(
                  'Bruto ${_currencyFormat.format(item.totalBruto)}'),
              _buildMetricPill(
                'Descuento ${_currencyFormat.format(item.descuentoAplicado)}',
              ),
              _buildMetricPill(
                'Liquido ${_currencyFormat.format(item.totalPagar)}',
              ),
              if (item.totalHorasExtras > 0)
                _buildMetricPill('HE ${item.totalHorasExtras} h'),
              if (item.totalDiasExtraordinarios > 0)
                _buildMetricPill(
                  'Extraordinarios ${item.totalDiasExtraordinarios}',
                ),
              if (ultimaMarcacion != null)
                _buildMetricPill(
                  'Ultima marcacion ${_horaMarcacionEtiqueta(ultimaMarcacion)}',
                ),
              if (solicitudesPendientes.isNotEmpty)
                _buildMetricPill(
                  'Objeciones ${solicitudesPendientes.length}',
                ),
              if (item.saldoAnticipoPendiente > 0)
                _buildMetricPill(
                  'Saldo anticipo ${_currencyFormat.format(item.saldoAnticipoPendiente)}',
                ),
            ],
          ),
        ],
      ),
    );
  }

  Color stateOrTextColor(EstadoAsistenciaPlanilla estado) {
    switch (estado) {
      case EstadoAsistenciaPlanilla.presente:
        return Colors.white70;
      case EstadoAsistenciaPlanilla.medioDia:
        return const Color(0xFF4A7BB7);
      case EstadoAsistenciaPlanilla.ausente:
        return const Color(0xFFC75A5A);
      case EstadoAsistenciaPlanilla.aPrestamo:
        return const Color(0xFF7B61A8);
      case EstadoAsistenciaPlanilla.pendiente:
        return RrhhUi.textMuted;
    }
  }

  int _contarEstado(
    RegistroPlanillaTrabajador item,
    int diasMes,
    EstadoAsistenciaPlanilla estado,
  ) {
    return List.generate(diasMes, (index) => index + 1)
        .where((dia) => item.estadoDia(dia) == estado)
        .length;
  }

  Color _stateAccentColor(EstadoAsistenciaPlanilla estado) {
    switch (estado) {
      case EstadoAsistenciaPlanilla.presente:
        return RrhhUi.primaryDark;
      case EstadoAsistenciaPlanilla.medioDia:
        return const Color(0xFF4A7BB7);
      case EstadoAsistenciaPlanilla.ausente:
        return const Color(0xFFC75A5A);
      case EstadoAsistenciaPlanilla.aPrestamo:
        return const Color(0xFF7B61A8);
      case EstadoAsistenciaPlanilla.pendiente:
        return RrhhUi.textMuted;
    }
  }

  Color _stateSoftColor(EstadoAsistenciaPlanilla estado) {
    switch (estado) {
      case EstadoAsistenciaPlanilla.presente:
        return RrhhUi.surfaceSoft;
      case EstadoAsistenciaPlanilla.medioDia:
        return const Color(0xFFE8F1FF);
      case EstadoAsistenciaPlanilla.ausente:
        return const Color(0xFFFBE5E5);
      case EstadoAsistenciaPlanilla.aPrestamo:
        return const Color(0xFFF0EAFF);
      case EstadoAsistenciaPlanilla.pendiente:
        return Colors.white;
    }
  }

  IconData _iconoEstadoAsistencia(EstadoAsistenciaPlanilla estado) {
    switch (estado) {
      case EstadoAsistenciaPlanilla.presente:
        return Icons.check_circle_rounded;
      case EstadoAsistenciaPlanilla.medioDia:
        return Icons.adjust_rounded;
      case EstadoAsistenciaPlanilla.ausente:
        return Icons.cancel_rounded;
      case EstadoAsistenciaPlanilla.aPrestamo:
        return Icons.swap_horiz_rounded;
      case EstadoAsistenciaPlanilla.pendiente:
        return Icons.radio_button_unchecked_rounded;
    }
  }

  Widget _buildAttendanceSummaryChip({
    required String label,
    required String value,
    required Color foreground,
    required Color background,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: foreground.withValues(alpha: 0.18)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              color: foreground,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: foreground,
              fontWeight: FontWeight.w600,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAttendanceLegendItem({
    required String label,
    required Color color,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            color: RrhhUi.textMuted,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildMoneyField({
    required String label,
    required TextEditingController controller,
    VoidCallback? onSaved,
    ValueChanged<String>? onChanged,
    bool readOnly = false,
    String? helperText,
  }) {
    return SizedBox(
      width: 190,
      child: TextField(
        controller: controller,
        readOnly: readOnly,
        keyboardType: TextInputType.number,
        decoration: RrhhUi.inputDecoration(label, helper: helperText),
        onChanged: onChanged,
        onSubmitted: onSaved == null ? null : (_) => onSaved(),
        onEditingComplete: onSaved,
      ),
    );
  }

  Widget _buildSolicitudCard(SolicitudCambioAsistenciaPlanilla solicitud) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8EA),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF0D49A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Dia ${solicitud.dia}: ${solicitud.estadoActual.etiqueta} -> ${solicitud.estadoSolicitado.etiqueta}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: RrhhUi.textPrimary,
                  ),
                ),
              ),
              _buildMetricPill(solicitud.estadoSolicitud.etiqueta),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            solicitud.justificacion,
            style: const TextStyle(
              color: RrhhUi.textMuted,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            DateFormat('dd/MM/yyyy HH:mm').format(solicitud.fechaSolicitud),
            style: const TextStyle(
              color: RrhhUi.textMuted,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ElevatedButton.icon(
                onPressed: () {
                  _repository.aprobarSolicitudCambioAsistencia(
                    fecha: _mesSeleccionado,
                    solicitudId: solicitud.id,
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2E8B57),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.verified_rounded),
                label: const Text('Aprobar'),
              ),
              OutlinedButton.icon(
                onPressed: () {
                  _repository.rechazarSolicitudCambioAsistencia(
                    fecha: _mesSeleccionado,
                    solicitudId: solicitud.id,
                  );
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFC75A5A),
                  side: const BorderSide(color: Color(0xFFC75A5A)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.close_rounded),
                label: const Text('Rechazar'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRespaldoCard(TarifaRespaldoPlanilla item) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: RrhhUi.surfaceSoft,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: RrhhUi.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (item.fotoBytes != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.memory(
                item.fotoBytes!,
                width: 88,
                height: 88,
                fit: BoxFit.cover,
              ),
            )
          else
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.image_outlined,
                color: RrhhUi.primary,
              ),
            ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.referencia,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: RrhhUi.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _buildMetricPill(item.frecuencia.etiqueta),
                    _buildMetricPill(item.origen.etiqueta),
                    if (item.monto != null && item.monto! > 0)
                      _buildMetricPill(_currencyFormat.format(item.monto)),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  DateFormat('dd/MM/yyyy HH:mm').format(item.fechaRegistro),
                  style: const TextStyle(
                    color: RrhhUi.textMuted,
                    fontSize: 12,
                  ),
                ),
                if (item.fotoNombre?.trim().isNotEmpty == true) ...[
                  const SizedBox(height: 4),
                  Text(
                    item.fotoNombre!,
                    style: const TextStyle(
                      color: RrhhUi.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricPill(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: RrhhUi.border),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: RrhhUi.primaryDark,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }
}
