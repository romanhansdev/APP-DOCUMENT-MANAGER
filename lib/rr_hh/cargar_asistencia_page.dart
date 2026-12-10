import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../core/platform/file_bytes_reader.dart';
import '../data/planilla_sueldos_data.dart';
import 'data/rrhh_session.dart';
import 'fotos_trabajadores_page.dart';
import 'rrhh_ui.dart';
import 'tarjas_asistencia_page.dart';
import 'package:document_manager/core/platform/escritorio.dart';

enum FiltroResumenAsistencia {
  todos,
  presentes,
  medioDia,
  ausentes,
  pendientes,
}

extension FiltroResumenAsistenciaX on FiltroResumenAsistencia {
  String get etiqueta {
    switch (this) {
      case FiltroResumenAsistencia.todos:
        return 'Trabajadores';
      case FiltroResumenAsistencia.presentes:
        return 'Presentes';
      case FiltroResumenAsistencia.medioDia:
        return 'Medio dia';
      case FiltroResumenAsistencia.ausentes:
        return 'Ausentes';
      case FiltroResumenAsistencia.pendientes:
        return 'Pendientes';
    }
  }
}

class CargarAsistenciaPage extends StatefulWidget {
  const CargarAsistenciaPage({
    super.key,
    this.obraInicial,
    this.fechaInicial,
  });

  final String? obraInicial;
  final DateTime? fechaInicial;

  @override
  State<CargarAsistenciaPage> createState() => _CargarAsistenciaPageState();
}

class _CargarAsistenciaPageState extends State<CargarAsistenciaPage> {
  final PlanillaSueldosRepository _repository =
      PlanillaSueldosRepository.instance;
  final RrhhSession _session = RrhhSession.instance;
  final NumberFormat _currencyFormat = NumberFormat.currency(
    locale: 'es_CL',
    symbol: r'$',
    decimalDigits: 0,
  );
  final Map<String, TextEditingController> _valorDiaControllers = {};

  late DateTime _fechaSeleccionada;
  String? _obraSeleccionada;
  FiltroResumenAsistencia _filtroResumen = FiltroResumenAsistencia.todos;

  @override
  void initState() {
    super.initState();
    _fechaSeleccionada = widget.fechaInicial ?? DateTime.now();
    _obraSeleccionada = widget.obraInicial;
    _repository.addListener(_refrescar);
  }

  @override
  void dispose() {
    _repository.removeListener(_refrescar);
    for (final controller in _valorDiaControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _refrescar() {
    if (mounted) {
      setState(() {});
    }
  }

  String _fechaEtiqueta(DateTime fecha) {
    return DateFormat('EEEE dd MMMM yyyy', 'es_CL').format(fecha);
  }

  String _horaMarcacionEtiqueta(DateTime fecha) {
    return DateFormat('dd/MM HH:mm', 'es_CL').format(fecha);
  }

  int _diasDelMes(DateTime mes) {
    return DateUtils.getDaysInMonth(mes.year, mes.month);
  }

  String _diaEtiqueta(int dia) {
    final fecha =
        DateTime(_fechaSeleccionada.year, _fechaSeleccionada.month, dia);
    final etiqueta = DateFormat('EE', 'es_CL').format(fecha);
    return etiqueta.replaceAll('.', '').substring(0, 2).toUpperCase();
  }

  String _jornadaEtiqueta(double valor) {
    if (valor == valor.roundToDouble()) {
      return valor.toInt().toString();
    }
    return valor.toStringAsFixed(1);
  }

  double _parseMonto(String text) {
    final limpio = text.replaceAll('.', '').replaceAll(',', '.').trim();
    return double.tryParse(limpio) ?? 0;
  }

  TextEditingController _controllerFor({
    required String key,
    required String text,
  }) {
    final controller = _valorDiaControllers.putIfAbsent(
      key,
      () => TextEditingController(text: text),
    );
    if (!controller.selection.isValid && controller.text != text) {
      controller.text = text;
    }
    return controller;
  }

  Future<void> _seleccionarFecha() async {
    final seleccion = await showDatePicker(
      context: context,
      initialDate: _fechaSeleccionada,
      firstDate: DateTime(2024, 1, 1),
      lastDate: DateTime(2032, 12, 31),
      locale: const Locale('es', 'CL'),
    );

    if (seleccion == null) {
      return;
    }

    setState(() {
      _fechaSeleccionada = seleccion;
      _filtroResumen = FiltroResumenAsistencia.todos;
    });
  }

  void _abrirTarjas() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TarjasAsistenciaPage(
          obraInicial: _obraSeleccionada,
        ),
      ),
    );
  }

  void _abrirFotosTrabajadores() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FotosTrabajadoresPage(
          obraInicial: _obraSeleccionada,
          fechaInicial: _fechaSeleccionada,
        ),
      ),
    );
  }

  Future<void> _marcarAsistenciaCompleta({
    required List<RegistroPlanillaTrabajador> trabajadores,
  }) async {
    final pendientes = trabajadores
        .where(
          (item) =>
              item.estadoDia(_fechaSeleccionada.day) ==
              EstadoAsistenciaPlanilla.pendiente,
        )
        .toList(growable: false);

    if (pendientes.isEmpty) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No hay trabajadores pendientes para marcar en esta obra.',
          ),
        ),
      );
      return;
    }

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Asistencia completa'),
        content: Text(
          'Se marcaran como presentes ${pendientes.length} trabajador(es) pendientes de la obra seleccionada para el dia ${_fechaSeleccionada.day}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: RrhhUi.primaryButtonStyle,
            child: const Text('Marcar presentes'),
          ),
        ],
      ),
    );

    if (confirmar != true) {
      return;
    }

    final actualizados = _repository.definirAsistenciaMasiva(
      fecha: _fechaSeleccionada,
      ruts: pendientes.map((item) => item.rut).toList(growable: false),
      dia: _fechaSeleccionada.day,
      estado: EstadoAsistenciaPlanilla.presente,
      soloPendientes: true,
    );

    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Asistencia completa aplicada a $actualizados trabajador(es).',
        ),
      ),
    );
  }

  Future<void> _enviarAPrestamo(RegistroPlanillaTrabajador item) async {
    final obrasDestino = _repository
        .obtenerObrasDisponibles(_fechaSeleccionada)
        .where((obra) => obra != item.obra)
        .toList();

    if (obrasDestino.isEmpty) {
      return;
    }

    final observacionController = TextEditingController();
    var obraDestino = obrasDestino.first;
    var estadoDestino = EstadoAsistenciaPlanilla.presente;

    final guardado = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Enviar a prestamo'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.nombreCompleto,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: RrhhUi.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Desde ${item.obra} para el dia ${_fechaSeleccionada.day}.',
                  style: const TextStyle(color: RrhhUi.textMuted),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: obraDestino,
                  decoration: RrhhUi.inputDecoration('Obra destino'),
                  items: obrasDestino
                      .map(
                        (obra) => DropdownMenuItem(
                          value: obra,
                          child: Text(obra),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value == null) {
                      return;
                    }
                    setDialogState(() {
                      obraDestino = value;
                    });
                  },
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<EstadoAsistenciaPlanilla>(
                  initialValue: estadoDestino,
                  decoration: RrhhUi.inputDecoration('Jornada en destino'),
                  items: const [
                    DropdownMenuItem(
                      value: EstadoAsistenciaPlanilla.presente,
                      child: Text('Dia completo'),
                    ),
                    DropdownMenuItem(
                      value: EstadoAsistenciaPlanilla.medioDia,
                      child: Text('Medio dia'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value == null) {
                      return;
                    }
                    setDialogState(() {
                      estadoDestino = value;
                    });
                  },
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: observacionController,
                  minLines: 2,
                  maxLines: 3,
                  decoration: RrhhUi.inputDecoration(
                    'Observacion',
                    helper: 'Motivo, cuadrilla o autorizacion interna.',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: RrhhUi.primaryButtonStyle,
              child: const Text('Confirmar prestamo'),
            ),
          ],
        ),
      ),
    );

    if (guardado != true) {
      observacionController.dispose();
      return;
    }

    final usuario = _session.usuarioActivo?.nombre ?? 'Supervisor RRHH';
    final registrado = _repository.registrarPrestamoTrabajador(
      fecha: _fechaSeleccionada,
      rut: item.rut,
      obraDestino: obraDestino,
      estadoDestino: estadoDestino,
      autorizadoPor: usuario,
      observacion: observacionController.text,
    );
    observacionController.dispose();

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          registrado
              ? '${item.nombreCompleto} fue enviado a prestamo a $obraDestino.'
              : 'No se pudo registrar el prestamo para este trabajador.',
        ),
      ),
    );
  }

  bool _coincideFiltroTrabajador(
    RegistroPlanillaTrabajador item,
    int dia,
  ) {
    switch (_filtroResumen) {
      case FiltroResumenAsistencia.todos:
        return true;
      case FiltroResumenAsistencia.presentes:
        return item.estadoDia(dia) == EstadoAsistenciaPlanilla.presente;
      case FiltroResumenAsistencia.medioDia:
        return item.estadoDia(dia) == EstadoAsistenciaPlanilla.medioDia;
      case FiltroResumenAsistencia.ausentes:
        return item.estadoDia(dia) == EstadoAsistenciaPlanilla.ausente;
      case FiltroResumenAsistencia.pendientes:
        return item.estadoDia(dia) == EstadoAsistenciaPlanilla.pendiente;
    }
  }

  void _guardarValorDia(RegistroPlanillaTrabajador item) {
    final key = '${_repository.claveMes(_fechaSeleccionada)}-${item.rut}';
    final valorDia = _parseMonto(_valorDiaControllers[key]?.text ?? '0');
    _repository.actualizarValoresTrabajador(
      fecha: _fechaSeleccionada,
      rut: item.rut,
      valorHora: item.valorHora,
      valorDia: valorDia,
      anticipo: item.anticipo,
    );
  }

  bool get _puedeEditarAsistencia => _session.esSupervisorObra;

  Future<void> _editarDetalleJornada(RegistroPlanillaTrabajador item) async {
    final dia = _fechaSeleccionada.day;
    final detalle = item.detalleDia(dia);
    final horarioController = TextEditingController(text: detalle.horario);
    final horasExtrasController = TextEditingController(
      text: detalle.horasExtras == 0 ? '' : detalle.horasExtras.toString(),
    );
    final formKey = GlobalKey<FormState>();
    final extraordinario = item.esDiaExtraordinario(dia);

    final guardado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Horario y horas extras'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (extraordinario)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF6E8),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFF0D49A)),
                    ),
                    child: const Text(
                      'Este dia cae en sabado o domingo, asi que se considera jornada extraordinaria cuando hay asistencia.',
                      style: TextStyle(
                        color: Color(0xFF7E5A16),
                        height: 1.35,
                      ),
                    ),
                  ),
                TextFormField(
                  controller: horarioController,
                  decoration: RrhhUi.inputDecoration(
                    'Horario',
                    helper: 'Ej: 08:00 - 17:30',
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: horasExtrasController,
                  keyboardType: TextInputType.number,
                  decoration: RrhhUi.inputDecoration(
                    'Horas extras',
                    helper: 'Ej: 2 o 3.5',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return null;
                    }
                    if (_parseMonto(value) < 0) {
                      return 'Ingresa una cantidad válida.';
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
            child: const Text('Guardar detalle'),
          ),
        ],
      ),
    );

    if (guardado != true) {
      return;
    }

    _repository.actualizarDetalleJornada(
      fecha: _fechaSeleccionada,
      rut: item.rut,
      dia: dia,
      horario: horarioController.text.trim(),
      horasExtras: _parseMonto(horasExtrasController.text),
    );
  }

  Future<void> _solicitarCambioAsistencia({
    required RegistroPlanillaTrabajador item,
    required EstadoAsistenciaPlanilla estadoSolicitado,
  }) async {
    final formKey = GlobalKey<FormState>();
    final justificacionController = TextEditingController();
    final dia = _fechaSeleccionada.day;

    final creado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Solicitar cambio al administrador'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                initialValue:
                    'Dia $dia · ${item.estadoDia(dia).etiqueta} -> ${estadoSolicitado.etiqueta}',
                enabled: false,
                decoration: RrhhUi.inputDecoration('Cambio solicitado'),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: justificacionController,
                maxLines: 4,
                decoration: RrhhUi.inputDecoration(
                  'Justificacion',
                  helper:
                      'Explica por que se debe corregir esta asistencia diaria.',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Ingresa una justificacion.';
                  }
                  return null;
                },
              ),
            ],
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
            child: const Text('Enviar aprobacion'),
          ),
        ],
      ),
    );

    if (creado != true) {
      return;
    }

    final guardado = _repository.registrarSolicitudCambioAsistencia(
      fecha: _fechaSeleccionada,
      rut: item.rut,
      dia: dia,
      estadoSolicitado: estadoSolicitado,
      justificacion: justificacionController.text,
    );

    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          guardado
              ? 'Solicitud enviada. Quedo en proceso de aprobacion.'
              : 'Ya existe una solicitud pendiente para este dia.',
        ),
      ),
    );
  }

  Future<void> _gestionarCambioEstado({
    required RegistroPlanillaTrabajador item,
    required EstadoAsistenciaPlanilla estadoSolicitado,
  }) async {
    final dia = _fechaSeleccionada.day;
    final solicitudPendiente = _repository.obtenerSolicitudPendiente(
      _fechaSeleccionada,
      rut: item.rut,
      dia: dia,
    );
    if (solicitudPendiente != null) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Este cambio ya esta en proceso de aprobacion.'),
        ),
      );
      return;
    }

    final estadoActual = item.estadoDia(dia);
    if (estadoActual == estadoSolicitado) {
      return;
    }
    if (estadoActual == EstadoAsistenciaPlanilla.pendiente) {
      _repository.definirAsistenciaDia(
        fecha: _fechaSeleccionada,
        rut: item.rut,
        dia: dia,
        estado: estadoSolicitado,
      );
      return;
    }
    await _solicitarCambioAsistencia(
      item: item,
      estadoSolicitado: estadoSolicitado,
    );
  }

  Future<void> _subirTarjaDiaria() async {
    final obras = _repository.obtenerObrasDisponibles(_fechaSeleccionada);
    final obraActual = _obraSeleccionada ??
        (obras.isNotEmpty ? obras.first : 'Sin obra asignada');
    final formKey = GlobalKey<FormState>();
    final observacionController = TextEditingController();
    final imagePicker = ImagePicker();
    String? fotoNombre;
    Uint8List? fotoBytes;
    String? errorCargaFoto;

    Future<void> seleccionarFoto(StateSetter setDialogState) async {
      try {
        Uint8List bytes = Uint8List(0);
        String? nombre;

        if (kIsWeb) {
          final result = await FilePicker.platform.pickFiles(
            type: FileType.image,
            withData: true,
            allowMultiple: false,
          );
          if (result == null || result.files.isEmpty) {
            return;
          }
          final seleccionado = result.files.single;
          bytes = seleccionado.bytes ?? Uint8List(0);
          if (bytes.isEmpty && seleccionado.path != null) {
            bytes = await readFileBytesFromPath(seleccionado.path!);
          }
          nombre = seleccionado.name;
        } else {
          final seleccionado = await imagePicker.pickImage(
            source: fuenteImagenSegura(ImageSource.gallery),
            imageQuality: 85,
          );
          if (seleccionado == null) {
            return;
          }

          bytes = await seleccionado.readAsBytes();
          if (bytes.isEmpty && seleccionado.path.isNotEmpty) {
            bytes = await readFileBytesFromPath(seleccionado.path);
          }
          nombre = seleccionado.name;
        }

        setDialogState(() {
          fotoNombre = nombre;
          fotoBytes = bytes.isEmpty ? null : bytes;
          errorCargaFoto =
              bytes.isEmpty ? 'No se pudo leer la imagen seleccionada.' : null;
        });
      } catch (_) {
        setDialogState(() {
          errorCargaFoto =
              'No se pudo abrir la imagen. Intenta nuevamente con otra foto.';
        });
      }
    }

    final creado = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 16,
            top: 24,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
                clipBehavior: Clip.antiAlias,
                child: SafeArea(
                  top: false,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                    child: Form(
                      key: formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Cargar tarja diaria',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: RrhhUi.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Adjunta la foto de la tarja y deja una observacion breve para el respaldo del dia.',
                            style: TextStyle(
                              color: RrhhUi.textMuted,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 18),
                          TextFormField(
                            initialValue: obraActual,
                            enabled: false,
                            decoration: RrhhUi.inputDecoration('Obra'),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            initialValue: DateFormat(
                              'dd/MM/yyyy',
                            ).format(_fechaSeleccionada),
                            enabled: false,
                            decoration:
                                RrhhUi.inputDecoration('Fecha de asistencia'),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: observacionController,
                            decoration: RrhhUi.inputDecoration(
                              'Observacion',
                              helper:
                                  'Ej: Tarja manuscrita del turno manana / ajuste de cuadrilla',
                            ),
                            maxLines: 3,
                          ),
                          const SizedBox(height: 14),
                          OutlinedButton.icon(
                            onPressed: () => seleccionarFoto(setDialogState),
                            style: RrhhUi.secondaryButtonStyle,
                            icon: const Icon(Icons.add_a_photo_outlined),
                            label: Text(
                              fotoNombre == null
                                  ? 'Subir foto de la tarja'
                                  : 'Cambiar foto',
                            ),
                          ),
                          if (errorCargaFoto != null) ...[
                            const SizedBox(height: 10),
                            Text(
                              errorCargaFoto!,
                              style: const TextStyle(
                                color: Color(0xFFC75A5A),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                          if (fotoBytes != null) ...[
                            const SizedBox(height: 14),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: RrhhUi.surfaceSoft,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: RrhhUi.border),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: Image.memory(
                                  fotoBytes!,
                                  height: 220,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Container(
                                    height: 220,
                                    color: Colors.white,
                                    alignment: Alignment.center,
                                    child: const Text(
                                      'No se pudo previsualizar la imagen.',
                                      style: TextStyle(color: RrhhUi.textMuted),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            if (fotoNombre != null) ...[
                              const SizedBox(height: 8),
                              Text(
                                fotoNombre!,
                                style: const TextStyle(
                                  color: RrhhUi.textMuted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ],
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              Expanded(
                                child: TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: const Text('Cancelar'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: () {
                                    if (formKey.currentState?.validate() !=
                                        true) {
                                      return;
                                    }
                                    if (fotoBytes == null ||
                                        fotoBytes!.isEmpty) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Debes subir una foto de la tarja.',
                                          ),
                                        ),
                                      );
                                      return;
                                    }
                                    Navigator.pop(context, true);
                                  },
                                  style: RrhhUi.primaryButtonStyle,
                                  child: const Text('Guardar tarja'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (creado != true) {
      return;
    }

    _repository.agregarTarjaAsistenciaDiaria(
      fecha: _fechaSeleccionada,
      obra: obraActual,
      observacion: observacionController.text,
      fotoBytes: fotoBytes,
      fotoNombre: fotoNombre,
    );

    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Tarja diaria guardada correctamente.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final obras = _repository.obtenerObrasDisponibles(_fechaSeleccionada);
    if (_obraSeleccionada == null && obras.isNotEmpty) {
      _obraSeleccionada = obras.first;
    }
    if (_obraSeleccionada != null && !obras.contains(_obraSeleccionada)) {
      _obraSeleccionada = obras.isNotEmpty ? obras.first : null;
    }

    final trabajadores = _repository.obtenerPlanillaMesPorObra(
      _fechaSeleccionada,
      obra: _obraSeleccionada,
    );
    final dia = _fechaSeleccionada.day;
    final presentes = trabajadores
        .where(
            (item) => item.estadoDia(dia) == EstadoAsistenciaPlanilla.presente)
        .length;
    final mediosDias = trabajadores
        .where(
          (item) => item.estadoDia(dia) == EstadoAsistenciaPlanilla.medioDia,
        )
        .length;
    final ausentes = trabajadores
        .where(
            (item) => item.estadoDia(dia) == EstadoAsistenciaPlanilla.ausente)
        .length;
    final prestamosBase = trabajadores
        .where(
            (item) => item.estadoDia(dia) == EstadoAsistenciaPlanilla.aPrestamo)
        .length;
    final pendientes =
        trabajadores.length - presentes - mediosDias - ausentes - prestamosBase;
    final prestamosDestino = _repository.obtenerPrestamosMes(
      _fechaSeleccionada,
      obraDestino: _obraSeleccionada,
      dia: dia,
    );
    final tarjasDia = _repository.obtenerTarjasAsistenciaDiaria(
      _fechaSeleccionada,
      obra: _obraSeleccionada,
      dia: dia,
    );
    final fotosGrupalesDia = _repository.obtenerFotosPersonalGrupal(
      _fechaSeleccionada,
      obra: _obraSeleccionada,
      dia: dia,
    );
    final trabajadoresFiltrados = trabajadores
        .where((item) => _coincideFiltroTrabajador(item, dia))
        .toList(growable: false);

    return Scaffold(
      appBar: RrhhUi.appBar(
        _puedeEditarAsistencia ? 'Cargar asistencia' : 'Asistencia',
      ),
      backgroundColor: RrhhUi.background,
      floatingActionButton: _puedeEditarAsistencia
          ? FloatingActionButton.extended(
              onPressed: _subirTarjaDiaria,
              backgroundColor: RrhhUi.primaryDark,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.photo_camera_back_outlined),
              label: const Text('Subir tarja diaria'),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: RrhhUi.cardDecoration(
              color: RrhhUi.surfaceSoft,
              highlighted: true,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Verificacion diaria por obra',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: RrhhUi.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _puedeEditarAsistencia
                      ? 'Aqui el supervisor puede marcar asistencia, definir horario, agregar horas extras, subir la tarja diaria y adjuntar una foto grupal del personal presente.'
                      : 'Aqui el administrador revisa la asistencia diaria cargada por los supervisores, con el mismo detalle por obra, trabajador y respaldo.',
                  style: const TextStyle(
                    color: RrhhUi.textMuted,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 18),
                DropdownButtonFormField<String>(
                  initialValue: _obraSeleccionada,
                  decoration: RrhhUi.inputDecoration('Obra'),
                  items: obras
                      .map(
                        (obra) => DropdownMenuItem(
                          value: obra,
                          child: Text(obra),
                        ),
                      )
                      .toList(),
                  onChanged: obras.isEmpty
                      ? null
                      : (value) {
                          setState(() {
                            _obraSeleccionada = value;
                          });
                        },
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: _seleccionarFecha,
                  style: RrhhUi.secondaryButtonStyle,
                  icon: const Icon(Icons.calendar_month_outlined),
                  label: Text(_fechaEtiqueta(_fechaSeleccionada)),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    if (!DateUtils.isSameDay(
                        _fechaSeleccionada, DateTime.now()))
                      OutlinedButton.icon(
                        onPressed: () {
                          setState(() {
                            _fechaSeleccionada = DateTime.now();
                            _filtroResumen = FiltroResumenAsistencia.todos;
                          });
                        },
                        style: RrhhUi.secondaryButtonStyle,
                        icon: const Icon(Icons.today_outlined),
                        label: const Text('Hoy'),
                      ),
                    OutlinedButton.icon(
                      onPressed: _abrirTarjas,
                      style: RrhhUi.secondaryButtonStyle,
                      icon: const Icon(Icons.photo_library_outlined),
                      label: const Text('Tarjas'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _abrirFotosTrabajadores,
                      style: RrhhUi.secondaryButtonStyle,
                      icon: const Icon(Icons.groups_rounded),
                      label: const Text('Foto grupal'),
                    ),
                    if (_puedeEditarAsistencia)
                      OutlinedButton.icon(
                        onPressed: trabajadores.isEmpty
                            ? null
                            : () => _marcarAsistenciaCompleta(
                                  trabajadores: trabajadores,
                                ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF2E8B57),
                          side: const BorderSide(
                            color: Color(0xFF2E8B57),
                          ),
                          backgroundColor: Colors.white,
                          minimumSize: const Size(0, 52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: const Icon(Icons.done_all_rounded),
                        label: const Text('Asistencia completa'),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _metric(
                      'Trabajadores ${trabajadores.length}',
                      activo: _filtroResumen == FiltroResumenAsistencia.todos,
                      onTap: () {
                        setState(() {
                          _filtroResumen = FiltroResumenAsistencia.todos;
                        });
                      },
                    ),
                    _metric(
                      'Presentes $presentes',
                      activo:
                          _filtroResumen == FiltroResumenAsistencia.presentes,
                      onTap: () {
                        setState(() {
                          _filtroResumen = FiltroResumenAsistencia.presentes;
                        });
                      },
                    ),
                    _metric(
                      'Medio dia $mediosDias',
                      activo:
                          _filtroResumen == FiltroResumenAsistencia.medioDia,
                      onTap: () {
                        setState(() {
                          _filtroResumen = FiltroResumenAsistencia.medioDia;
                        });
                      },
                    ),
                    _metric(
                      'Ausentes $ausentes',
                      activo:
                          _filtroResumen == FiltroResumenAsistencia.ausentes,
                      onTap: () {
                        setState(() {
                          _filtroResumen = FiltroResumenAsistencia.ausentes;
                        });
                      },
                    ),
                    _metric(
                      'Prestamos ${prestamosBase + prestamosDestino.length}',
                    ),
                    _metric(
                      'Pendientes $pendientes',
                      activo:
                          _filtroResumen == FiltroResumenAsistencia.pendientes,
                      onTap: () {
                        setState(() {
                          _filtroResumen = FiltroResumenAsistencia.pendientes;
                        });
                      },
                    ),
                    _metric(
                      'Tarjas ${tarjasDia.length}',
                      onTap: _abrirTarjas,
                    ),
                    _metric(
                      'Foto grupal ${fotosGrupalesDia.length}',
                      onTap: _abrirFotosTrabajadores,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (obras.isEmpty)
            _emptyCard(
              'No hay obras disponibles todavia para cargar asistencia.',
            )
          else if (trabajadores.isEmpty)
            _emptyCard(
              'No hay trabajadores asociados a la obra seleccionada para este mes.',
            )
          else if (trabajadoresFiltrados.isEmpty)
            _emptyCard(
              'No hay ${_filtroResumen.etiqueta.toLowerCase()} para la fecha seleccionada.',
            )
          else
            ...trabajadoresFiltrados.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _buildTrabajadorCard(item, dia),
              ),
            ),
          const SizedBox(height: 8),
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
                        'Tarja diaria y respaldos',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: RrhhUi.textPrimary,
                        ),
                      ),
                    ),
                    if (_puedeEditarAsistencia)
                      OutlinedButton.icon(
                        onPressed: _subirTarjaDiaria,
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
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: _abrirTarjas,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: RrhhUi.primaryDark,
                        side: const BorderSide(color: RrhhUi.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: const Icon(Icons.collections_outlined),
                      label: const Text('Tarjas'),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: _abrirFotosTrabajadores,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: RrhhUi.primaryDark,
                        side: const BorderSide(color: RrhhUi.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: const Icon(Icons.groups_rounded),
                      label: const Text('Foto grupal'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  _puedeEditarAsistencia
                      ? 'Guarda aqui la tarja hecha a mano, el respaldo digital del dia seleccionado y la foto grupal donde salga todo el personal presente.'
                      : 'Aqui se visualizan las tarjas, respaldos digitales y la foto grupal cargada por los supervisores para el dia seleccionado.',
                  style: const TextStyle(
                    color: RrhhUi.textMuted,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                if (tarjasDia.isEmpty)
                  _emptyCard(
                    'Todavia no hay tarjas cargadas para esta obra en la fecha seleccionada.',
                  )
                else
                  ...tarjasDia.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildTarjaCard(item),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrabajadorCard(RegistroPlanillaTrabajador item, int dia) {
    final key = '${_repository.claveMes(_fechaSeleccionada)}-${item.rut}';
    final valorDiaController = _controllerFor(
      key: key,
      text: item.valorDia.toStringAsFixed(0),
    );
    final estado = item.estadoDia(dia);
    final solicitudPendiente = _repository.obtenerSolicitudPendiente(
      _fechaSeleccionada,
      rut: item.rut,
      dia: dia,
    );
    final prestamoDia = _repository.obtenerPrestamoTrabajador(
      fecha: _fechaSeleccionada,
      rut: item.rut,
      dia: dia,
    );
    final fechaMarcacion = item.fechaMarcacionDia(dia);
    final diasMes = _diasDelMes(_fechaSeleccionada);
    final estaPrestadoDesdeObra =
        item.estadoDia(dia) == EstadoAsistenciaPlanilla.aPrestamo;
    final esRegistroDestinoPrestamo = prestamoDia?.obraDestino == item.obra;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: RrhhUi.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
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
            'Linea diaria editable',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: RrhhUi.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'El valor hora se calcula automaticamente segun el valor dia. Aqui el supervisor registra la asistencia del dia seleccionado.',
            style: TextStyle(
              color: RrhhUi.textMuted,
              fontSize: 12,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8EA),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFF0D49A)),
            ),
            child: const Text(
              'Regla de cambio: el supervisor puede marcar un dia pendiente libremente. Desde la segunda correccion en adelante, cualquier cambio debe enviarse como solicitud al administrador.',
              style: TextStyle(
                color: Color(0xFF7E5A16),
                fontSize: 12,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              SizedBox(
                width: 190,
                child: _buildReadOnlyField(
                  label: 'Valor hora',
                  value: item.valorHora.toStringAsFixed(0),
                  helperText: 'Calculado desde valor dia',
                ),
              ),
              SizedBox(
                width: 190,
                child: TextField(
                  controller: valorDiaController,
                  readOnly: !_puedeEditarAsistencia,
                  keyboardType: TextInputType.number,
                  decoration: RrhhUi.inputDecoration('Valor dia'),
                  onSubmitted: _puedeEditarAsistencia
                      ? (_) => _guardarValorDia(item)
                      : null,
                  onEditingComplete: _puedeEditarAsistencia
                      ? () => _guardarValorDia(item)
                      : null,
                ),
              ),
              SizedBox(
                width: 220,
                child: _buildReadOnlyField(
                  label: 'Estado del dia',
                  value: estado.etiqueta,
                  helperText: estado == EstadoAsistenciaPlanilla.presente
                      ? 'Se considera ${_currencyFormat.format(item.valorDia)} para el dia.'
                      : estado == EstadoAsistenciaPlanilla.medioDia
                          ? 'Se considera ${_currencyFormat.format(item.valorDia / 2)} por medio dia.'
                          : estado == EstadoAsistenciaPlanilla.ausente
                              ? 'No se suma pago en este dia.'
                              : estado == EstadoAsistenciaPlanilla.aPrestamo
                                  ? 'Trabaja en ${prestamoDia?.obraDestino ?? 'otra obra'} durante esta jornada.'
                                  : 'Pendiente de validar por supervisor.',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Tickets diarios del mes',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: RrhhUi.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Toca un ticket para dejarlo como dia activo y usa los botones para marcar presente, medio dia, ausente o limpiar.',
            style: TextStyle(
              color: RrhhUi.textMuted,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(diasMes, (index) {
                final diaMes = index + 1;
                final estadoTicket = item.estadoDia(diaMes);
                final ticketSeleccionado = diaMes == _fechaSeleccionada.day;
                final solicitudTicket = _repository.obtenerSolicitudPendiente(
                  _fechaSeleccionada,
                  rut: item.rut,
                  dia: diaMes,
                );
                final marcado =
                    estadoTicket == EstadoAsistenciaPlanilla.presente;
                final medioDia =
                    estadoTicket == EstadoAsistenciaPlanilla.medioDia;
                final ausente =
                    estadoTicket == EstadoAsistenciaPlanilla.ausente;

                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _fechaSeleccionada = DateTime(
                          _fechaSeleccionada.year,
                          _fechaSeleccionada.month,
                          diaMes,
                        );
                      });
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: 54,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: solicitudTicket != null
                            ? const Color(0xFFFFF1D9)
                            : marcado
                                ? RrhhUi.primaryDark
                                : medioDia
                                    ? const Color(0xFFE8F1FF)
                                    : ausente
                                        ? const Color(0xFFFBE5E5)
                                        : RrhhUi.surfaceSoft,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: ticketSeleccionado
                              ? RrhhUi.primaryDark
                              : solicitudTicket != null
                                  ? const Color(0xFFE59B2F)
                                  : marcado
                                      ? RrhhUi.primaryDark
                                      : medioDia
                                          ? const Color(0xFF3A4D78)
                                          : ausente
                                              ? const Color(0xFFC75A5A)
                                              : RrhhUi.border,
                          width: ticketSeleccionado ? 2 : 1,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            diaMes.toString(),
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: solicitudTicket != null
                                  ? const Color(0xFF9A6A12)
                                  : marcado
                                      ? Colors.white
                                      : medioDia
                                          ? const Color(0xFF3A4D78)
                                          : ausente
                                              ? const Color(0xFFC75A5A)
                                              : RrhhUi.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _diaEtiqueta(diaMes),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: solicitudTicket != null
                                  ? const Color(0xFF9A6A12)
                                  : marcado
                                      ? Colors.white70
                                      : medioDia
                                          ? const Color(0xFF3A4D78)
                                          : _stateOrTextColor(estadoTicket),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Icon(
                            solicitudTicket != null
                                ? Icons.hourglass_top_rounded
                                : marcado
                                    ? Icons.check_circle_rounded
                                    : medioDia
                                        ? Icons.adjust_rounded
                                        : ausente
                                            ? Icons.cancel_rounded
                                            : Icons
                                                .radio_button_unchecked_rounded,
                            size: 16,
                            color: solicitudTicket != null
                                ? const Color(0xFF9A6A12)
                                : marcado
                                    ? Colors.white
                                    : medioDia
                                        ? const Color(0xFF3A4D78)
                                        : _stateOrTextColor(estadoTicket),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ElevatedButton.icon(
                onPressed: _puedeEditarAsistencia
                    ? () => _gestionarCambioEstado(
                          item: item,
                          estadoSolicitado: EstadoAsistenciaPlanilla.presente,
                        )
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2E8B57),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.check_circle_outline_rounded),
                label: const Text('Presente'),
              ),
              OutlinedButton.icon(
                onPressed: _puedeEditarAsistencia
                    ? () => _gestionarCambioEstado(
                          item: item,
                          estadoSolicitado: EstadoAsistenciaPlanilla.medioDia,
                        )
                    : null,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF3A4D78),
                  side: const BorderSide(color: Color(0xFF3A4D78)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.adjust_rounded),
                label: const Text('Medio dia'),
              ),
              OutlinedButton.icon(
                onPressed: _puedeEditarAsistencia
                    ? () => _gestionarCambioEstado(
                          item: item,
                          estadoSolicitado: EstadoAsistenciaPlanilla.ausente,
                        )
                    : null,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFC75A5A),
                  side: const BorderSide(color: Color(0xFFC75A5A)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.cancel_outlined),
                label: const Text('Ausente'),
              ),
              TextButton.icon(
                onPressed: _puedeEditarAsistencia
                    ? () => _gestionarCambioEstado(
                          item: item,
                          estadoSolicitado: EstadoAsistenciaPlanilla.pendiente,
                        )
                    : null,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Limpiar'),
              ),
              TextButton.icon(
                onPressed: _puedeEditarAsistencia
                    ? () => _editarDetalleJornada(item)
                    : null,
                icon: const Icon(Icons.schedule_rounded),
                label: const Text('Jornada y extras'),
              ),
              OutlinedButton.icon(
                onPressed: _puedeEditarAsistencia &&
                        !estaPrestadoDesdeObra &&
                        !esRegistroDestinoPrestamo
                    ? () => _enviarAPrestamo(item)
                    : null,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF3A4D78),
                  side: const BorderSide(color: Color(0xFF3A4D78)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.swap_horiz_rounded),
                label: const Text('Enviar a prestamo'),
              ),
            ],
          ),
          if (estaPrestadoDesdeObra ||
              esRegistroDestinoPrestamo ||
              item.detalleDia(dia).horario.trim().isNotEmpty ||
              item.detalleDia(dia).horasExtras > 0 ||
              item.esDiaExtraordinario(dia)) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (estaPrestadoDesdeObra && prestamoDia != null)
                  _metric('A prestamo en ${prestamoDia.obraDestino}'),
                if (esRegistroDestinoPrestamo && prestamoDia != null)
                  _metric('Prestamo desde ${prestamoDia.obraOrigen}'),
                if (item.detalleDia(dia).horario.trim().isNotEmpty)
                  _metric('Horario ${item.detalleDia(dia).horario}'),
                if (item.detalleDia(dia).horasExtras > 0)
                  _metric('HE ${item.detalleDia(dia).horasExtras} h'),
                if (item.esDiaExtraordinario(dia))
                  _metric('Dia extraordinario'),
                if (fechaMarcacion != null)
                  _metric(
                    'Marcado ${_horaMarcacionEtiqueta(fechaMarcacion)}',
                  ),
                _metric('Dia activo $dia'),
              ],
            ),
          ],
          if (solicitudPendiente != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8EA),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFF0D49A)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Cambio en proceso de aprobacion',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: RrhhUi.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Solicitado: ${solicitudPendiente.estadoActual.etiqueta} -> ${solicitudPendiente.estadoSolicitado.etiqueta}',
                    style: const TextStyle(color: RrhhUi.textMuted),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    solicitudPendiente.justificacion,
                    style: const TextStyle(
                      color: RrhhUi.textMuted,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTarjaCard(TarjaAsistenciaDiaria item) {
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
                width: 96,
                height: 96,
                fit: BoxFit.cover,
              ),
            )
          else
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.image_outlined, color: RrhhUi.primary),
            ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.observacion?.trim().isNotEmpty == true
                      ? item.observacion!
                      : 'Tarja diaria',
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
                    _metric(
                      DateFormat('dd/MM/yyyy').format(item.fechaAsistencia),
                    ),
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

  Widget _metric(
    String text, {
    bool activo = false,
    VoidCallback? onTap,
  }) {
    final child = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: activo ? RrhhUi.primaryDark : Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: activo ? RrhhUi.primaryDark : RrhhUi.border,
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: activo ? Colors.white : RrhhUi.primaryDark,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );

    if (onTap == null) {
      return child;
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: child,
    );
  }

  Widget _buildReadOnlyField({
    required String label,
    required String value,
    String? helperText,
  }) {
    return InputDecorator(
      decoration: RrhhUi.inputDecoration(label, helper: helperText),
      child: Text(
        value,
        style: const TextStyle(
          fontSize: 18,
          color: RrhhUi.textPrimary,
        ),
      ),
    );
  }

  Color _stateOrTextColor(EstadoAsistenciaPlanilla estado) {
    switch (estado) {
      case EstadoAsistenciaPlanilla.presente:
        return Colors.white70;
      case EstadoAsistenciaPlanilla.medioDia:
        return const Color(0xFF3A4D78);
      case EstadoAsistenciaPlanilla.ausente:
        return const Color(0xFFC75A5A);
      case EstadoAsistenciaPlanilla.aPrestamo:
        return const Color(0xFF3A4D78);
      case EstadoAsistenciaPlanilla.pendiente:
        return RrhhUi.textMuted;
    }
  }

  Widget _emptyCard(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: RrhhUi.surfaceSoft,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: RrhhUi.textMuted,
          height: 1.35,
        ),
      ),
    );
  }
}
