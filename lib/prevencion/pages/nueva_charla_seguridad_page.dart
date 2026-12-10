import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../cumplimiento/cumplimiento_api.dart';
import '../../cumplimiento/cumplimiento_sesion.dart';
import '../../cumplimiento/widgets/firma_trabajador_sheet.dart';
import '../../cumplimiento/widgets/requiere_sesion_empresa.dart';
import '../data/charlas_seguridad_catalogo_data.dart';
import '../data/charlas_seguridad_data.dart';
import '../data/prevencion_session.dart';
import '../models/asistente_charla_model.dart';
import '../models/charla_seguridad_catalogo_model.dart';
import '../models/charla_seguridad_model.dart';
import '../models/obra_prevencion_model.dart';
import '../services/cruce_rrhh_prevencion_service.dart';
import 'package:document_manager/core/platform/escritorio.dart';

class NuevaCharlaSeguridadPage extends StatefulWidget {
  const NuevaCharlaSeguridadPage({
    super.key,
    this.charlaPlanificada,
  });

  final CharlaSeguridad? charlaPlanificada;

  @override
  State<NuevaCharlaSeguridadPage> createState() =>
      _NuevaCharlaSeguridadPageState();
}

class _NuevaCharlaSeguridadPageState extends State<NuevaCharlaSeguridadPage> {
  final _formKey = GlobalKey<FormState>();

  final _supervisorController = TextEditingController();
  final _sectorController = TextEditingController();
  final _temaController = TextEditingController();
  final _objetivoController = TextEditingController();
  final _acuerdosController = TextEditingController();
  final _asistenteController = TextEditingController();

  final ImagePicker _picker = ImagePicker();

  final List<AsistenteCharla> _asistentes = [];
  final CruceRrhhPrevencionService _cruceService = CruceRrhhPrevencionService();
  final List<PlantillaCharlaSeguridad> _plantillas =
      CharlasSeguridadCatalogoRepository.instance.todas;
  String? _fotoPersonalPath;
  String? _fotoRegistroFirmadoPath;
  String? _plantillaSeleccionadaId;
  bool _procesandoFoto = false;
  late final String _idGenerado;

  @override
  void initState() {
    super.initState();
    final charlaPlanificada = widget.charlaPlanificada;
    _idGenerado = charlaPlanificada?.id ??
        CharlasSeguridadRepository.instance.generarNuevoId();
    final usuario = PrevencionSession.instance.usuarioActivo;
    if (charlaPlanificada != null) {
      _supervisorController.text = charlaPlanificada.supervisor;
      _sectorController.text = charlaPlanificada.sector;
      _temaController.text = charlaPlanificada.tema;
      _objetivoController.text = charlaPlanificada.objetivo;
      _acuerdosController.text = charlaPlanificada.acuerdos;
      _plantillaSeleccionadaId = charlaPlanificada.plantillaId;
      _fotoPersonalPath = charlaPlanificada.fotoPersonalPath;
      _fotoRegistroFirmadoPath = charlaPlanificada.fotoRegistroFirmadoSegura;
      _asistentes.addAll(charlaPlanificada.asistentesDetalle);
    } else if (usuario != null) {
      _supervisorController.text = usuario.nombre;
    }
    if (_asistentes.isEmpty) {
      _precargarAsistentesRrhh();
    }
  }

  @override
  void dispose() {
    _supervisorController.dispose();
    _sectorController.dispose();
    _temaController.dispose();
    _objetivoController.dispose();
    _acuerdosController.dispose();
    _asistenteController.dispose();
    super.dispose();
  }

  PlantillaCharlaSeguridad? get _plantillaSeleccionada {
    final plantillaId = _plantillaSeleccionadaId;
    if (plantillaId == null) {
      return null;
    }

    return CharlasSeguridadCatalogoRepository.instance
        .obtenerPorId(plantillaId);
  }

  DateTime get _fechaCruce {
    return widget.charlaPlanificada?.fecha ?? DateTime.now();
  }

  ObraPrevencion? get _obraContexto {
    final session = PrevencionSession.instance;
    final obraActiva = session.obraActiva;
    if (obraActiva != null) {
      return obraActiva;
    }

    final charlaPlanificada = widget.charlaPlanificada;
    if (charlaPlanificada == null) {
      return null;
    }

    return session.obtenerObraPorId(charlaPlanificada.obraId);
  }

  InputDecoration _inputDecoration({
    required String label,
    String? hint,
    String? helper,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: helper,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE1E1E1)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF1F2E4D), width: 1.4),
      ),
    );
  }

  void _aplicarPlantilla(String? plantillaId) {
    setState(() {
      _plantillaSeleccionadaId = plantillaId;
    });

    final plantilla = _plantillaSeleccionada;
    if (plantilla == null) {
      return;
    }

    _temaController.text = plantilla.tema;
    _objetivoController.text = plantilla.objetivo;
    _acuerdosController.text = plantilla.acuerdos;
  }

  void _agregarAsistente() {
    final texto = _asistenteController.text.trim();

    if (texto.isEmpty) {
      return;
    }

    final obra = _obraContexto;
    final asistenteRrhh = obra == null
        ? null
        : _cruceService.resolverAsistentePorRut(
            obra: obra,
            fecha: _fechaCruce,
            rut: texto,
          );

    setState(() {
      _asistentes.add(
        asistenteRrhh ??
            AsistenteCharla(
              nombre: texto,
              tipo: TipoAsistenteCharla.visita,
              observacion: 'Agregado manualmente en Prevención',
            ),
      );
      _asistenteController.clear();
    });
  }

  void _precargarAsistentesRrhh() {
    final obra = _obraContexto;
    if (obra == null) {
      return;
    }

    _asistentes
      ..clear()
      ..addAll(
        _cruceService.asistentesEsperados(
          obra: obra,
          fecha: _fechaCruce,
        ),
      );
  }

  void _quitarAsistente(AsistenteCharla asistente) {
    setState(() {
      _asistentes.remove(asistente);
    });
  }

  /// Cada trabajador firma su asistencia con su propia clave (no se dibuja en el teléfono
  /// del supervisor). La charla se registra en el servidor la primera vez que alguien firma.
  Future<void> _firmarAsistente(AsistenteCharla asistente) async {
    if (asistente.tieneFirmaDigital) return;
    final rut = asistente.rut?.trim();
    if (rut == null || rut.isEmpty) {
      _avisar('Sin RUT no hay firma con clave: este asistente firma la hoja en papel.');
      return;
    }
    if (!await asegurarSesionEmpresa(context) || !mounted) return;
    final sesion = CumplimientoSesion.instance;
    try {
      final charlaId = await _asegurarCharlaServidor(sesion);
      if (charlaId == null || !mounted) return;
      if (!_trabajadoresServidor.containsKey(_normalizarRut(rut))) {
        _avisar('${asistente.nombre} no estaba en la lista cuando se abrió la firma: firma la hoja en papel.');
        return;
      }
      final r = await pedirFirmaTrabajador(
        context,
        titulo: 'Asistencia de ${asistente.nombre}',
        detalle: 'Confirmo que asistí a la charla "${_temaController.text.trim()}".',
        rutTrabajador: rut,
        firmar: (token, clave) => sesion.api.firmarCharla(token, charlaId, clave),
      );
      if (r == null || !mounted) return;
      setState(() {
        final index = _asistentes.indexOf(asistente);
        if (index == -1) return;
        _asistentes[index] = asistente.copyWith(firmaPath: 'clave:${r.documentoId}:${r.sha256}');
      });
    } on CumplimientoError catch (e) {
      sesion.manejarError(e);
      _avisar(e.mensaje);
    } catch (_) {
      _avisar('No hay conexión con el servidor.');
    }
  }

  String? _charlaServidorId;
  final Map<String, String> _trabajadoresServidor = {};

  static String _normalizarRut(String rut) => rut.replaceAll(RegExp(r'[^0-9kK]'), '').toUpperCase();

  Future<String?> _asegurarCharlaServidor(CumplimientoSesion sesion) async {
    if (_charlaServidorId != null) return _charlaServidorId;
    final token = sesion.token!;
    for (final a in _asistentes) {
      final rut = a.rut?.trim();
      if (rut == null || rut.isEmpty) continue;
      final encontrados = await sesion.api.trabajadores(token, q: rut);
      for (final t in encontrados) {
        if (_normalizarRut(t['rut'].toString()) == _normalizarRut(rut)) {
          _trabajadoresServidor[_normalizarRut(rut)] = t['id'].toString();
        }
      }
    }
    if (_trabajadoresServidor.isEmpty) {
      _avisar('Ninguno de los asistentes está registrado para firmar con clave. Usa la hoja en papel.');
      return null;
    }
    final obra = _obraContexto;
    final r = await sesion.api.crearCharla(
      token,
      tema: _temaController.text.trim().isEmpty ? 'Charla de seguridad' : _temaController.text.trim(),
      contenido: [_objetivoController.text.trim(), _acuerdosController.text.trim()].where((t) => t.isNotEmpty).join('\n\n'),
      relator: _supervisorController.text.trim().isEmpty ? 'Supervisor' : _supervisorController.text.trim(),
      lugar: _sectorController.text.trim().isEmpty ? (obra?.nombre ?? 'Obra') : _sectorController.text.trim(),
      obra: obra?.nombre ?? 'Obra',
      fecha: widget.charlaPlanificada?.fecha ?? DateTime.now(),
      trabajadorIds: _trabajadoresServidor.values.toSet().toList(),
    );
    _charlaServidorId = r['id'].toString();
    return _charlaServidorId;
  }

  void _avisar(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  CruceCharlaRrhh? _cruceActual() {
    final obra = _obraContexto;
    if (obra == null) {
      return null;
    }

    return _cruceService.construirCruce(
      obra: obra,
      fecha: _fechaCruce,
      asistentesCharla: _asistentes,
    );
  }

  Widget _buildCrucePill({
    required IconData icono,
    required String texto,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 16, color: const Color(0xFF6E5681)),
          const SizedBox(width: 6),
          Text(
            texto,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF503A5D),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _seleccionarFuenteFoto({
    required _TipoEvidenciaCharla tipo,
  }) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.white,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.camera_alt_outlined),
                  title: const Text('Tomar foto'),
                  onTap: () => Navigator.pop(context, ImageSource.camera),
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library_outlined),
                  title: const Text('Elegir desde galería'),
                  onTap: () => Navigator.pop(context, ImageSource.gallery),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (source == null) {
      return;
    }

    await _agregarFoto(source, tipo: tipo);
  }

  Future<void> _agregarFoto(
    ImageSource source, {
    required _TipoEvidenciaCharla tipo,
  }) async {
    setState(() {
      _procesandoFoto = true;
    });

    try {
      final foto = await _picker.pickImage(
        source: fuenteImagenSegura(source),
        imageQuality: 85,
      );

      if (foto == null) {
        return;
      }

      setState(() {
        switch (tipo) {
          case _TipoEvidenciaCharla.personal:
            _fotoPersonalPath = foto.path;
            break;
          case _TipoEvidenciaCharla.registroFirmado:
            _fotoRegistroFirmadoPath = foto.path;
            break;
        }
      });
    } finally {
      if (mounted) {
        setState(() {
          _procesandoFoto = false;
        });
      }
    }
  }

  void _guardarCharla() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_asistentes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Agrega al menos un asistente a la charla'),
        ),
      );
      return;
    }

    if (_fotoPersonalPath == null || _fotoRegistroFirmadoPath == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Debes adjuntar foto del personal y foto de la charla física firmada.',
          ),
        ),
      );
      return;
    }

    final session = PrevencionSession.instance;
    final obra = _obraContexto;
    final usuario = session.usuarioActivo;

    if (obra == null || usuario == null) {
      return;
    }

    final charla = CharlaSeguridad(
      id: _idGenerado,
      obraId: obra.id,
      obraNombre: obra.nombre,
      registradoPor: usuario.nombre,
      servidorId: _charlaServidorId,
      supervisorId: widget.charlaPlanificada?.supervisorId,
      plantillaId: _plantillaSeleccionada?.id,
      categoria: _plantillaSeleccionada?.categoria,
      supervisor: _supervisorController.text.trim(),
      sector: _sectorController.text.trim(),
      tema: _temaController.text.trim(),
      objetivo: _objetivoController.text.trim(),
      acuerdos: _acuerdosController.text.trim(),
      asistentes: _asistentes.map((asistente) => asistente.nombre).toList(),
      asistentesDetalle: List<AsistenteCharla>.from(_asistentes),
      riesgosClaves:
          List<String>.from(_plantillaSeleccionada?.riesgosClaves ?? const []),
      referenciasNormativas: List<String>.from(
        _plantillaSeleccionada?.referenciasNormativas ?? const [],
      ),
      fuentesApoyo: List<String>.from(
        _plantillaSeleccionada?.fuentes
                .map((fuente) => '${fuente.entidad}: ${fuente.titulo}')
                .toList() ??
            const [],
      ),
      evidenciaPath: _fotoRegistroFirmadoPath,
      fotoPersonalPath: _fotoPersonalPath,
      fotoRegistroFirmadoPath: _fotoRegistroFirmadoPath,
      fecha: widget.charlaPlanificada?.fecha ?? DateTime.now(),
      generadaDesdePrograma: widget.charlaPlanificada?.generadaDesdePrograma,
      programaMensualId: widget.charlaPlanificada?.programaMensualId,
      programaMensualNombre: widget.charlaPlanificada?.programaMensualNombre,
      estado: EstadoCharla.realizada,
    );

    Navigator.pop(context, charla);
  }

  Widget _buildEvidenciaRequerida({
    required String titulo,
    required String descripcion,
    required IconData icono,
    required String? path,
    required _TipoEvidenciaCharla tipo,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFBF8FD),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color:
              path == null ? const Color(0xFFE5D7EE) : const Color(0xFF1F2E4D),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icono, color: const Color(0xFF1F2E4D)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1B1D2E),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      descripcion,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF6B7084),
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _procesandoFoto
                ? null
                : () => _seleccionarFuenteFoto(tipo: tipo),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF1F2E4D),
              side: const BorderSide(color: Color(0xFF1F2E4D)),
              minimumSize: const Size(double.infinity, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: _procesandoFoto
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.add_a_photo_outlined),
            label: Text(
              _procesandoFoto
                  ? 'Procesando foto...'
                  : path == null
                      ? 'Agregar foto'
                      : 'Cambiar foto',
            ),
          ),
          if (path != null) ...[
            const SizedBox(height: 12),
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.file(
                    File(path),
                    width: double.infinity,
                    height: 180,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) {
                      return Container(
                        width: double.infinity,
                        height: 180,
                        color: const Color(0xFFF1F1F1),
                        alignment: Alignment.center,
                        child: const Text('Foto no disponible'),
                      );
                    },
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        switch (tipo) {
                          case _TipoEvidenciaCharla.personal:
                            _fotoPersonalPath = null;
                            break;
                          case _TipoEvidenciaCharla.registroFirmado:
                            _fotoRegistroFirmadoPath = null;
                            break;
                        }
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                        color: Colors.black54,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close,
                        size: 18,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = PrevencionSession.instance;
    final obra = session.obraActiva;
    final usuario = session.usuarioActivo;
    final cruce = _cruceActual();
    final esEjecucionPlanificada = widget.charlaPlanificada != null;

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F9),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        title: const Text('Nueva charla'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                esEjecucionPlanificada
                    ? 'Ejecutar charla planificada'
                    : 'Charla diaria de seguridad',
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1B1D2E),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                esEjecucionPlanificada
                    ? 'Esta charla ya fue preparada por el prevencionista dentro del programa mensual. En terreno solo confirma asistentes, extras, firmas y evidencia.'
                    : 'Registra la charla del supervisor, los asistentes del turno y una foto de evidencia del registro o del grupo. Puedes partir desde una plantilla base y luego editarla.',
                style: const TextStyle(
                  fontSize: 15,
                  color: Color(0xFF6B7084),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF4EBFA),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFD9C0EA)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.record_voice_over_outlined,
                      color: Color(0xFF1F2E4D),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'ID asignado',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF6E5681),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _idGenerado,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1B1D2E),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            esEjecucionPlanificada
                                ? 'Charla cargada desde programa mensual'
                                : 'Catálogo base con referencias preventivas sugeridas',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF6E5681),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              if (obra != null && usuario != null) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE1E4EE)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Obra: ${obra.nombre}',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1B1D2E),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Registrado por: ${usuario.nombre}',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF6B7084),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],
              TextFormField(
                controller: _supervisorController,
                textCapitalization: TextCapitalization.words,
                decoration: _inputDecoration(
                  label: 'Supervisor',
                  hint: 'Nombre del supervisor a cargo',
                  helper: esEjecucionPlanificada
                      ? 'Asignado previamente por Prevención'
                      : null,
                ),
                readOnly: esEjecucionPlanificada,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Ingresa el nombre del supervisor';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _sectorController,
                textCapitalization: TextCapitalization.sentences,
                decoration: _inputDecoration(
                  label: 'Sector o frente',
                  hint: 'Ej: Obra gruesa, acceso norte, bodega',
                  helper: esEjecucionPlanificada
                      ? 'Definido en la planificación mensual'
                      : null,
                ),
                readOnly: esEjecucionPlanificada,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Ingresa el sector de la charla';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String?>(
                initialValue: _plantillaSeleccionadaId,
                isExpanded: true,
                decoration: _inputDecoration(
                  label: 'Plantilla sugerida',
                  hint: 'Selecciona una charla base para autocompletar',
                ),
                items: [
                  if (!esEjecucionPlanificada)
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text(
                        'Tema libre',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ..._plantillas.map(
                    (plantilla) => DropdownMenuItem<String?>(
                      value: plantilla.id,
                      child: Text(
                        '${plantilla.tema} · ${plantilla.categoria}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
                onChanged: esEjecucionPlanificada ? null : _aplicarPlantilla,
              ),
              if (_plantillaSeleccionada != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7E8),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFEED28C)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _plantillaSeleccionada!.contexto,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF6A5600),
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _plantillaSeleccionada!.riesgosClaves
                            .map(
                              (riesgo) => Chip(
                                label: Text(riesgo),
                                backgroundColor: const Color(0xFFFFF1C7),
                                labelStyle: const TextStyle(
                                  color: Color(0xFF6A5600),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Referencias sugeridas',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF4D3900),
                        ),
                      ),
                      const SizedBox(height: 6),
                      ..._plantillaSeleccionada!.referenciasNormativas.map(
                        (referencia) => Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            '• $referencia',
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF6A5600),
                              height: 1.3,
                            ),
                          ),
                        ),
                      ),
                      if (_plantillaSeleccionada!.fuentes.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        const Text(
                          'Fuentes base',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF4D3900),
                          ),
                        ),
                        const SizedBox(height: 6),
                        ..._plantillaSeleccionada!.fuentes.map(
                          (fuente) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              '• ${fuente.entidad}: ${fuente.titulo}',
                              style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFF6A5600),
                                height: 1.3,
                              ),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      const Text(
                        'Referencia sugerida. Conviene validarla con el procedimiento interno de la obra y el prevencionista responsable.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF7A6800),
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              TextFormField(
                controller: _temaController,
                textCapitalization: TextCapitalization.sentences,
                decoration: _inputDecoration(
                  label: 'Tema de la charla',
                  hint: 'Ej: uso de EPP, orden y limpieza, trabajo en altura',
                  helper: esEjecucionPlanificada
                      ? 'Preparado por el prevencionista'
                      : null,
                ),
                readOnly: esEjecucionPlanificada,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Indica el tema principal';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _objetivoController,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 4,
                decoration: _inputDecoration(
                  label: 'Objetivo o mensaje principal',
                  hint:
                      'Resume qué conducta o riesgo se quiso reforzar con el equipo',
                  helper: esEjecucionPlanificada
                      ? 'Contenido definido antes del turno'
                      : null,
                ),
                readOnly: esEjecucionPlanificada,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Describe el objetivo de la charla';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _acuerdosController,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 3,
                decoration: _inputDecoration(
                  label: 'Acuerdos o instrucciones',
                  hint:
                      'Ej: revisión de EPP, rutas seguras, orden de herramientas',
                  helper: esEjecucionPlanificada
                      ? 'Instrucciones base del plan mensual'
                      : null,
                ),
                readOnly: esEjecucionPlanificada,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Ingresa los acuerdos o instrucciones';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE1E4EE)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Asistentes',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1B1D2E),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Se precargan desde RRHH según la obra activa. Si alguien no pertenece a la dotación, agrégalo manualmente como visita o préstamo.',
                      style: TextStyle(
                        fontSize: 14,
                        color: Color(0xFF6B7084),
                        height: 1.4,
                      ),
                    ),
                    if (cruce != null) ...[
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: cruce.estaCuadrado
                              ? const Color(0xFFEFF8F1)
                              : const Color(0xFFFFF7E8),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: cruce.estaCuadrado
                                ? const Color(0xFFB8DFC0)
                                : const Color(0xFFEED28C),
                          ),
                        ),
                        child: Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          children: [
                            _buildCrucePill(
                              icono: Icons.engineering_outlined,
                              texto: 'RRHH: ${cruce.totalEsperados}',
                            ),
                            _buildCrucePill(
                              icono: Icons.groups_outlined,
                              texto: 'Charla: ${cruce.totalCharla}',
                            ),
                            _buildCrucePill(
                              icono: Icons.person_off_outlined,
                              texto: 'Faltan: ${cruce.totalFaltantes}',
                            ),
                            _buildCrucePill(
                              icono: Icons.person_add_alt_1_outlined,
                              texto: 'Extras: ${cruce.totalExtras}',
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _asistenteController,
                            textCapitalization: TextCapitalization.words,
                            decoration: _inputDecoration(
                              label: 'RUT o nombre del asistente',
                              hint: 'Si existe en RRHH, se reconoce por RUT',
                            ),
                            onFieldSubmitted: (_) => _agregarAsistente(),
                          ),
                        ),
                        const SizedBox(width: 10),
                        ElevatedButton(
                          onPressed: _agregarAsistente,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1F2E4D),
                            foregroundColor: Colors.white,
                            minimumSize: const Size(52, 52),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Icon(Icons.add),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (_asistentes.isEmpty)
                      const Text(
                        'Aún no has agregado asistentes.',
                        style: TextStyle(
                          fontSize: 14,
                          color: Color(0xFF7A7A7A),
                        ),
                      )
                    else
                      Column(
                        children: _asistentes
                            .map(
                              (asistente) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: asistente.tipo ==
                                            TipoAsistenteCharla.trabajadorObra
                                        ? const Color(0xFFF8F2FB)
                                        : const Color(0xFFFFF8EB),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: asistente.tieneFirmaDigital
                                          ? const Color(0xFFB8DFC0)
                                          : const Color(0xFFE4D8EA),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        asistente.tieneFirmaDigital
                                            ? Icons.verified_outlined
                                            : asistente.tipo ==
                                                    TipoAsistenteCharla
                                                        .trabajadorObra
                                                ? Icons.badge_outlined
                                                : Icons
                                                    .person_add_alt_1_outlined,
                                        color: asistente.tieneFirmaDigital
                                            ? const Color(0xFF2E9E62)
                                            : const Color(0xFF7B5B89),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              asistente.nombre,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                color: Color(0xFF33243C),
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              [
                                                if (asistente.rut != null)
                                                  asistente.rut!,
                                                asistente.tipo.etiqueta,
                                                asistente.tieneFirmaDigital
                                                    ? 'Firmado con su clave'
                                                    : 'Firma pendiente',
                                              ].join(' · '),
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: Color(0xFF6B5A72),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      TextButton.icon(
                                        onPressed: asistente.tieneFirmaDigital
                                            ? null
                                            : () => _firmarAsistente(asistente),
                                        icon: Icon(asistente.tieneFirmaDigital
                                            ? Icons.verified_outlined
                                            : Icons.lock_outline),
                                        label: Text(
                                          asistente.tieneFirmaDigital
                                              ? 'Firmado'
                                              : 'Firmar con clave',
                                        ),
                                      ),
                                      IconButton(
                                        onPressed: asistente.tieneFirmaDigital
                                            ? null
                                            : () => _quitarAsistente(asistente),
                                        icon: const Icon(Icons.close),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE1E4EE)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Evidencia fotográfica',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1B1D2E),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Adjunta obligatoriamente una foto del personal presente y una foto de la charla física firmada en terreno.',
                      style: TextStyle(
                        fontSize: 14,
                        color: Color(0xFF6B7084),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 14),
                    _buildEvidenciaRequerida(
                      titulo: 'Foto del personal presente',
                      descripcion:
                          'Debe mostrar al equipo que participó en la charla diaria.',
                      icono: Icons.groups_rounded,
                      path: _fotoPersonalPath,
                      tipo: _TipoEvidenciaCharla.personal,
                    ),
                    const SizedBox(height: 14),
                    _buildEvidenciaRequerida(
                      titulo: 'Foto de charla física firmada',
                      descripcion:
                          'Debe mostrar el registro en papel firmado en terreno.',
                      icono: Icons.assignment_turned_in_outlined,
                      path: _fotoRegistroFirmadoPath,
                      tipo: _TipoEvidenciaCharla.registroFirmado,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              ElevatedButton.icon(
                onPressed: _guardarCharla,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1F2E4D),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 56),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.save_outlined),
                label: Text(
                  esEjecucionPlanificada
                      ? 'Guardar ejecución'
                      : 'Guardar charla',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _TipoEvidenciaCharla {
  personal,
  registroFirmado,
}
