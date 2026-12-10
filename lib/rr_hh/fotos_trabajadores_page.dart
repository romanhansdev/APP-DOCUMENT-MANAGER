import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../core/platform/file_bytes_reader.dart';
import '../data/planilla_sueldos_data.dart';
import 'data/rrhh_session.dart';
import 'rrhh_ui.dart';
import 'package:document_manager/core/platform/escritorio.dart';

class FotosTrabajadoresPage extends StatefulWidget {
  const FotosTrabajadoresPage({
    super.key,
    this.obraInicial,
    this.fechaInicial,
  });

  final String? obraInicial;
  final DateTime? fechaInicial;

  @override
  State<FotosTrabajadoresPage> createState() => _FotosTrabajadoresPageState();
}

class _FotosTrabajadoresPageState extends State<FotosTrabajadoresPage> {
  final PlanillaSueldosRepository _repository =
      PlanillaSueldosRepository.instance;
  final RrhhSession _session = RrhhSession.instance;

  late DateTime _fechaSeleccionada;
  String? _obraSeleccionada;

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
    super.dispose();
  }

  void _refrescar() {
    if (mounted) {
      setState(() {});
    }
  }

  bool get _puedeSubirFoto => _session.esSupervisorObra;

  Color _colorEstado(EstadoAsistenciaPlanilla estado) {
    switch (estado) {
      case EstadoAsistenciaPlanilla.presente:
        return const Color(0xFF2E8B57);
      case EstadoAsistenciaPlanilla.medioDia:
        return const Color(0xFF3A4D78);
      case EstadoAsistenciaPlanilla.ausente:
        return const Color(0xFFC75A5A);
      case EstadoAsistenciaPlanilla.aPrestamo:
        return const Color(0xFF3A4D78);
      case EstadoAsistenciaPlanilla.pendiente:
        return const Color(0xFF8A7A99);
    }
  }

  String _fechaEtiqueta(DateTime fecha) {
    return DateFormat('EEEE dd MMMM yyyy', 'es_CL').format(fecha);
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
    });
  }

  Future<void> _subirFotoGrupal() async {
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
                            'Subir foto grupal del personal',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: RrhhUi.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Guarda una foto grupal donde salga todo el personal presente de $obraActual para la fecha seleccionada.',
                            style: const TextStyle(
                              color: RrhhUi.textMuted,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 18),
                          TextFormField(
                            initialValue: obraActual,
                            enabled: false,
                            decoration: RrhhUi.inputDecoration(
                              'Obra',
                              icon: Icons.apartment_rounded,
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            initialValue: _fechaEtiqueta(_fechaSeleccionada),
                            enabled: false,
                            decoration: RrhhUi.inputDecoration(
                              'Fecha de asistencia',
                              icon: Icons.calendar_month_outlined,
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: observacionController,
                            maxLines: 3,
                            decoration: RrhhUi.inputDecoration(
                              'Observacion',
                              icon: Icons.notes_rounded,
                              helper:
                                  'Ej: Equipo completo antes del ingreso a obra.',
                            ),
                          ),
                          const SizedBox(height: 14),
                          OutlinedButton.icon(
                            onPressed: () => seleccionarFoto(setDialogState),
                            style: RrhhUi.secondaryButtonStyle,
                            icon: const Icon(Icons.group_outlined),
                            label: Text(
                              fotoNombre == null
                                  ? 'Seleccionar foto grupal'
                                  : 'Cambiar foto',
                            ),
                          ),
                          if (fotoNombre != null) ...[
                            const SizedBox(height: 10),
                            Text(
                              'Archivo: $fotoNombre',
                              style: const TextStyle(
                                color: RrhhUi.textMuted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                          if (errorCargaFoto != null) ...[
                            const SizedBox(height: 10),
                            Text(
                              errorCargaFoto!,
                              style: const TextStyle(
                                color: Color(0xFFC75A5A),
                                fontSize: 12,
                              ),
                            ),
                          ],
                          if (fotoBytes != null) ...[
                            const SizedBox(height: 14),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(18),
                              child: Image.memory(
                                fotoBytes!,
                                width: double.infinity,
                                height: 220,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ],
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  style: RrhhUi.secondaryButtonStyle,
                                  child: const Text('Cancelar'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () {
                                    if (fotoBytes == null ||
                                        fotoBytes!.isEmpty) {
                                      setDialogState(() {
                                        errorCargaFoto =
                                            'Selecciona una foto grupal antes de guardar.';
                                      });
                                      return;
                                    }
                                    Navigator.pop(context, true);
                                  },
                                  style: RrhhUi.primaryButtonStyle,
                                  icon: const Icon(Icons.cloud_upload_outlined),
                                  label: const Text('Guardar foto'),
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

    if (creado != true || fotoBytes == null || fotoBytes!.isEmpty) {
      return;
    }

    _repository.agregarFotoPersonalGrupal(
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
        content: Text('Foto grupal del personal guardada correctamente.'),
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
    final fotosGrupales = _repository.obtenerFotosPersonalGrupal(
      _fechaSeleccionada,
      obra: _obraSeleccionada,
      dia: _fechaSeleccionada.day,
    );
    final fotoPrincipal = fotosGrupales.isEmpty ? null : fotosGrupales.first;
    final dia = _fechaSeleccionada.day;

    return Scaffold(
      appBar: RrhhUi.appBar('Foto grupal del personal'),
      backgroundColor: RrhhUi.background,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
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
                  'Registro visual del equipo',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: RrhhUi.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _puedeSubirFoto
                      ? 'Aqui puedes subir una foto grupal del personal presente en la obra para dejar evidencia visual del equipo completo.'
                      : 'Aqui puedes revisar la foto grupal cargada por el supervisor como respaldo visual del equipo presente en la obra.',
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
                    _metric('${trabajadores.length} trabajadores'),
                    _metric('Dia $dia'),
                    _metric('${fotosGrupales.length} fotos grupales'),
                  ],
                ),
                if (_puedeSubirFoto) ...[
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed:
                          _obraSeleccionada == null ? null : _subirFotoGrupal,
                      style: RrhhUi.primaryButtonStyle,
                      icon: const Icon(Icons.group_add_outlined),
                      label: const Text('Subir foto grupal del personal'),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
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
                        'Foto grupal del dia',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: RrhhUi.textPrimary,
                        ),
                      ),
                    ),
                    if (fotoPrincipal != null)
                      _metric(
                        DateFormat('HH:mm').format(fotoPrincipal.fechaRegistro),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Esta imagen debe mostrar al equipo completo presente en la obra durante la jornada seleccionada.',
                  style: TextStyle(
                    color: RrhhUi.textMuted,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                if (fotoPrincipal == null)
                  _emptyCard(
                    _puedeSubirFoto
                        ? 'Todavia no has subido la foto grupal del personal para esta obra y fecha.'
                        : 'Todavia no hay una foto grupal cargada por el supervisor para esta obra y fecha.',
                  )
                else
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Image.memory(
                          fotoPrincipal.fotoBytes!,
                          width: double.infinity,
                          height: 280,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          _metric(fotoPrincipal.obra),
                          _metric(
                            DateFormat(
                              'dd/MM/yyyy HH:mm',
                              'es_CL',
                            ).format(fotoPrincipal.fechaRegistro),
                          ),
                          if ((fotoPrincipal.fotoNombre ?? '').isNotEmpty)
                            _metric(fotoPrincipal.fotoNombre!),
                        ],
                      ),
                      if ((fotoPrincipal.observacion ?? '')
                          .trim()
                          .isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: RrhhUi.surfaceSoft,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: RrhhUi.border),
                          ),
                          child: Text(
                            fotoPrincipal.observacion!,
                            style: const TextStyle(
                              color: RrhhUi.textMuted,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (trabajadores.isEmpty)
            _emptyCard(
              'No hay trabajadores asociados a la obra seleccionada para esta fecha.',
            )
          else
            ...trabajadores.map(
              (item) {
                final estado = item.estadoDia(dia);
                final solicitud = _repository.obtenerSolicitudPendiente(
                  _fechaSeleccionada,
                  rut: item.rut,
                  dia: dia,
                );
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: RrhhUi.cardDecoration(),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 32,
                          backgroundColor: RrhhUi.surfaceSoft,
                          foregroundColor: RrhhUi.primaryDark,
                          child: Text(
                            item.nombreCompleto.isEmpty
                                ? '?'
                                : item.nombreCompleto[0],
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.nombreCompleto,
                                style: const TextStyle(
                                  fontSize: 16,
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
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  _metric(
                                    estado.etiqueta,
                                    background: _colorEstado(estado)
                                        .withValues(alpha: 0.12),
                                    foreground: _colorEstado(estado),
                                  ),
                                  if (solicitud != null)
                                    _metric(
                                      'Objecion pendiente',
                                      background: const Color(0xFFFFF1D9),
                                      foreground: const Color(0xFF9A6A12),
                                    ),
                                  _metric('Rut ${item.rut}'),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _metric(
    String text, {
    Color background = Colors.white,
    Color foreground = RrhhUi.primaryDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: RrhhUi.border),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: foreground,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _emptyCard(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: RrhhUi.border),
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
