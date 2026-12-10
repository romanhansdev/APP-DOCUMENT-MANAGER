import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data/prevencion_session.dart';
import '../data/riesgos_data.dart';
import '../models/riesgo_model.dart';
import 'package:document_manager/core/platform/escritorio.dart';

class NuevoRiesgoPage extends StatefulWidget {
  const NuevoRiesgoPage({super.key});

  @override
  State<NuevoRiesgoPage> createState() => _NuevoRiesgoPageState();
}

class _NuevoRiesgoPageState extends State<NuevoRiesgoPage> {
  final _formKey = GlobalKey<FormState>();

  final _areaController = TextEditingController();
  final _ubicacionController = TextEditingController();
  final _descripcionController = TextEditingController();
  final _responsableController = TextEditingController();
  final _accionController = TextEditingController();
  final _comentarioController = TextEditingController();

  final ImagePicker _picker = ImagePicker();

  NivelRiesgo _nivelSeleccionado = NivelRiesgo.medio;
  late final String _idGenerado;
  final List<String> _fotoPaths = [];
  bool _procesandoFoto = false;

  @override
  void initState() {
    super.initState();
    _idGenerado = RiesgosRepository.instance.generarNuevoId();
    final usuario = PrevencionSession.instance.usuarioActivo;
    if (usuario != null) {
      _responsableController.text = usuario.nombre;
    }
  }

  @override
  void dispose() {
    _areaController.dispose();
    _ubicacionController.dispose();
    _descripcionController.dispose();
    _responsableController.dispose();
    _accionController.dispose();
    _comentarioController.dispose();
    super.dispose();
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
        source: fuenteImagenSegura(source),
        imageQuality: 85,
      );

      if (foto == null) {
        return;
      }

      setState(() {
        _fotoPaths.add(foto.path);
      });
    } finally {
      if (mounted) {
        setState(() {
          _procesandoFoto = false;
        });
      }
    }
  }

  void _quitarFoto(String path) {
    setState(() {
      _fotoPaths.remove(path);
    });
  }

  void _guardarRiesgo() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_fotoPaths.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Debes adjuntar al menos una foto del hallazgo en terreno.',
          ),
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

    final riesgo = Riesgo(
      id: _idGenerado,
      obraId: obra.id,
      obraNombre: obra.nombre,
      registradoPor: usuario.nombre,
      area: _areaController.text.trim(),
      ubicacion: _ubicacionController.text.trim(),
      descripcion: _descripcionController.text.trim(),
      comentario: _comentarioController.text.trim(),
      nivel: _nivelSeleccionado,
      responsable: _responsableController.text.trim(),
      accionInmediata: _accionController.text.trim(),
      fecha: DateTime.now(),
      fotoPaths: List<String>.from(_fotoPaths),
    );

    Navigator.pop(context, riesgo);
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
        borderSide: const BorderSide(color: Color(0xFFD94B4B), width: 1.4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = PrevencionSession.instance;
    final obra = session.obraActiva;
    final usuario = session.usuarioActivo;

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F9),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        title: const Text('Nuevo hallazgo'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                'Registrar hallazgo de inspección',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1B1D2E),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Deja documentado el riesgo, su ubicación, la fotografía obligatoria y la acción inmediata que se debe ejecutar en obra.',
                style: TextStyle(
                  fontSize: 15,
                  color: Color(0xFF6B7084),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF0F0),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFF0C3C3)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.badge_outlined,
                      color: Color(0xFFD94B4B),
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
                              color: Color(0xFF7A5A5A),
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
                controller: _areaController,
                textCapitalization: TextCapitalization.sentences,
                decoration: _inputDecoration(
                  label: 'Área o frente de trabajo',
                  hint: 'Ej: Andamios, bodega, acceso norte',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Ingresa el área del hallazgo';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _ubicacionController,
                textCapitalization: TextCapitalization.sentences,
                decoration: _inputDecoration(
                  label: 'Ubicación exacta',
                  hint: 'Ej: Torre B, segundo nivel, escala 3',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Indica dónde se encontró el riesgo';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<NivelRiesgo>(
                initialValue: _nivelSeleccionado,
                decoration: _inputDecoration(label: 'Nivel de riesgo'),
                items: NivelRiesgo.values
                    .map(
                      (nivel) => DropdownMenuItem(
                        value: nivel,
                        child: Text(nivel.etiqueta),
                      ),
                    )
                    .toList(),
                onChanged: (nivel) {
                  if (nivel == null) {
                    return;
                  }
                  setState(() {
                    _nivelSeleccionado = nivel;
                  });
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descripcionController,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 4,
                decoration: _inputDecoration(
                  label: 'Descripción del riesgo',
                  hint:
                      'Explica qué se detectó y por qué representa un riesgo.',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Describe el riesgo detectado';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _accionController,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 3,
                decoration: _inputDecoration(
                  label: 'Acción inmediata',
                  hint:
                      'Ej: Señalizar, detener faena, retirar material, aislar sector',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Indica una acción inmediata';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _comentarioController,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 3,
                decoration: _inputDecoration(
                  label: 'Comentario adicional',
                  hint:
                      'Ej: quién reporta, contexto del hallazgo o seguimiento inicial',
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _responsableController,
                textCapitalization: TextCapitalization.words,
                decoration: _inputDecoration(
                  label: 'Responsable',
                  hint: 'Nombre de quien debe dar seguimiento',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Ingresa un responsable';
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
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Evidencia fotográfica',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1B1D2E),
                            ),
                          ),
                        ),
                        Text(
                          '${_fotoPaths.length} foto(s)',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF6B7084),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Puedes adjuntar una o varias fotos del hallazgo desde cámara o galería.',
                      style: TextStyle(
                        fontSize: 14,
                        color: Color(0xFF6B7084),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      onPressed:
                          _procesandoFoto ? null : _seleccionarFuenteFoto,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFD94B4B),
                        side: const BorderSide(color: Color(0xFFD94B4B)),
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
                        _procesandoFoto ? 'Procesando foto...' : 'Agregar foto',
                      ),
                    ),
                    if (_fotoPaths.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 110,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _fotoPaths.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(width: 10),
                          itemBuilder: (context, index) {
                            final path = _fotoPaths[index];

                            return Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: Image.file(
                                    File(path),
                                    width: 120,
                                    height: 110,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                Positioned(
                                  top: 6,
                                  right: 6,
                                  child: GestureDetector(
                                    onTap: () => _quitarFoto(path),
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: const BoxDecoration(
                                        color: Colors.black54,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.close,
                                        size: 16,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 28),
              ElevatedButton.icon(
                onPressed: _guardarRiesgo,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFD94B4B),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 56),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.save_outlined),
                label: const Text(
                  'Guardar riesgo',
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
