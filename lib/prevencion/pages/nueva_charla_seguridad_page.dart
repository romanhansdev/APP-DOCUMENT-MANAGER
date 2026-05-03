import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data/charlas_seguridad_catalogo_data.dart';
import '../data/charlas_seguridad_data.dart';
import '../data/prevencion_session.dart';
import '../models/charla_seguridad_catalogo_model.dart';
import '../models/charla_seguridad_model.dart';

class NuevaCharlaSeguridadPage extends StatefulWidget {
  const NuevaCharlaSeguridadPage({super.key});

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

  final List<String> _asistentes = [];
  final List<PlantillaCharlaSeguridad> _plantillas =
      CharlasSeguridadCatalogoRepository.instance.todas;
  String? _evidenciaPath;
  String? _plantillaSeleccionadaId;
  bool _procesandoFoto = false;
  late final String _idGenerado;

  @override
  void initState() {
    super.initState();
    _idGenerado = CharlasSeguridadRepository.instance.generarNuevoId();
    final usuario = PrevencionSession.instance.usuarioActivo;
    if (usuario != null) {
      _supervisorController.text = usuario.nombre;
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

  InputDecoration _inputDecoration({
    required String label,
    String? hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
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
        borderSide: const BorderSide(color: Color(0xFF8E44AD), width: 1.4),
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
    final nombre = _asistenteController.text.trim();

    if (nombre.isEmpty) {
      return;
    }

    setState(() {
      _asistentes.add(nombre);
      _asistenteController.clear();
    });
  }

  void _quitarAsistente(String nombre) {
    setState(() {
      _asistentes.remove(nombre);
    });
  }

  Future<void> _seleccionarFuenteFoto() async {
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

    await _agregarFoto(source);
  }

  Future<void> _agregarFoto(ImageSource source) async {
    setState(() {
      _procesandoFoto = true;
    });

    try {
      final foto = await _picker.pickImage(
        source: source,
        imageQuality: 85,
      );

      if (foto == null) {
        return;
      }

      setState(() {
        _evidenciaPath = foto.path;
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

    final session = PrevencionSession.instance;
    final obra = session.obraActiva;
    final usuario = session.usuarioActivo;

    if (obra == null || usuario == null) {
      return;
    }

    final charla = CharlaSeguridad(
      id: _idGenerado,
      obraId: obra.id,
      obraNombre: obra.nombre,
      registradoPor: usuario.nombre,
      plantillaId: _plantillaSeleccionada?.id,
      categoria: _plantillaSeleccionada?.categoria,
      supervisor: _supervisorController.text.trim(),
      sector: _sectorController.text.trim(),
      tema: _temaController.text.trim(),
      objetivo: _objetivoController.text.trim(),
      acuerdos: _acuerdosController.text.trim(),
      asistentes: List<String>.from(_asistentes),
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
      evidenciaPath: _evidenciaPath,
      fecha: DateTime.now(),
      estado: EstadoCharla.realizada,
    );

    Navigator.pop(context, charla);
  }

  @override
  Widget build(BuildContext context) {
    final session = PrevencionSession.instance;
    final obra = session.obraActiva;
    final usuario = session.usuarioActivo;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F4F7),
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
              const Text(
                'Charla diaria de seguridad',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1F1F1F),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Registra la charla del supervisor, los asistentes del turno y una foto de evidencia del registro o del grupo. Puedes partir desde una plantilla base y luego editarla.',
                style: TextStyle(
                  fontSize: 15,
                  color: Color(0xFF6B6B6B),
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
                      color: Color(0xFF8E44AD),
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
                              color: Color(0xFF1F1F1F),
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Catálogo base con referencias preventivas sugeridas',
                            style: TextStyle(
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
                    border: Border.all(color: const Color(0xFFE4E4E4)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Obra: ${obra.nombre}',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1F1F1F),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Registrado por: ${usuario.nombre}',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF6B6B6B),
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
                ),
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
                ),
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
                onChanged: _aplicarPlantilla,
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
                ),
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
                ),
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
                ),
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
                  border: Border.all(color: const Color(0xFFE4E4E4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Asistentes',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1F1F1F),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Agrégalos manualmente para mantener este módulo de Prevención independiente.',
                      style: TextStyle(
                        fontSize: 14,
                        color: Color(0xFF6B6B6B),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _asistenteController,
                            textCapitalization: TextCapitalization.words,
                            decoration: _inputDecoration(
                              label: 'Nombre del asistente',
                              hint: 'Ingresa un trabajador o colaborador',
                            ),
                            onFieldSubmitted: (_) => _agregarAsistente(),
                          ),
                        ),
                        const SizedBox(width: 10),
                        ElevatedButton(
                          onPressed: _agregarAsistente,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF8E44AD),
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
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _asistentes
                            .map(
                              (nombre) => Chip(
                                label: Text(nombre),
                                onDeleted: () => _quitarAsistente(nombre),
                                backgroundColor: const Color(0xFFF3ECF7),
                                deleteIconColor: const Color(0xFF7B5B89),
                                labelStyle: const TextStyle(
                                  color: Color(0xFF503A5D),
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
                  border: Border.all(color: const Color(0xFFE4E4E4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Evidencia fotográfica',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1F1F1F),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Adjunta una foto del registro firmado o del grupo presente en la charla.',
                      style: TextStyle(
                        fontSize: 14,
                        color: Color(0xFF6B6B6B),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      onPressed:
                          _procesandoFoto ? null : _seleccionarFuenteFoto,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF8E44AD),
                        side: const BorderSide(color: Color(0xFF8E44AD)),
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
                            : _evidenciaPath == null
                                ? 'Agregar foto'
                                : 'Cambiar foto',
                      ),
                    ),
                    if (_evidenciaPath != null) ...[
                      const SizedBox(height: 14),
                      Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.file(
                              File(_evidenciaPath!),
                              width: double.infinity,
                              height: 190,
                              fit: BoxFit.cover,
                            ),
                          ),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  _evidenciaPath = null;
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
              ),
              const SizedBox(height: 28),
              ElevatedButton.icon(
                onPressed: _guardarCharla,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF8E44AD),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 56),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.save_outlined),
                label: const Text(
                  'Guardar charla',
                  style: TextStyle(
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
