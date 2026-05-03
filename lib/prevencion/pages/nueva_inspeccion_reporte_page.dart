import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data/inspecciones_reportes_data.dart';
import '../data/prevencion_session.dart';
import '../models/inspeccion_reporte_model.dart';

class NuevaInspeccionReportePage extends StatefulWidget {
  const NuevaInspeccionReportePage({super.key});

  @override
  State<NuevaInspeccionReportePage> createState() =>
      _NuevaInspeccionReportePageState();
}

class _NuevaInspeccionReportePageState
    extends State<NuevaInspeccionReportePage> {
  final _formKey = GlobalKey<FormState>();

  final _inspectorController = TextEditingController();
  final _sectorController = TextEditingController();
  final _descripcionController = TextEditingController();
  final _accionesController = TextEditingController();
  final _comentarioController = TextEditingController();

  final ImagePicker _picker = ImagePicker();

  TipoInspeccion _tipoSeleccionado = TipoInspeccion.rutina;
  ResultadoInspeccion _resultadoSeleccionado =
      ResultadoInspeccion.conObservaciones;
  late final String _idGenerado;
  final List<String> _fotoPaths = [];
  bool _procesandoFoto = false;

  final List<_ChecklistFormItem> _checklist = [
    _ChecklistFormItem(titulo: 'Uso correcto de EPP'),
    _ChecklistFormItem(titulo: 'Señalización visible y vigente'),
    _ChecklistFormItem(titulo: 'Orden y limpieza del sector'),
    _ChecklistFormItem(titulo: 'Accesos y rutas despejadas'),
    _ChecklistFormItem(titulo: 'Controles preventivos instalados'),
  ];

  @override
  void initState() {
    super.initState();
    _idGenerado = InspeccionesReportesRepository.instance.generarNuevoId();
    final usuario = PrevencionSession.instance.usuarioActivo;
    if (usuario != null) {
      _inspectorController.text = usuario.nombre;
    }
  }

  @override
  void dispose() {
    _inspectorController.dispose();
    _sectorController.dispose();
    _descripcionController.dispose();
    _accionesController.dispose();
    _comentarioController.dispose();
    super.dispose();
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
        borderSide: const BorderSide(color: Color(0xFF2980B9), width: 1.4),
      ),
    );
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

  void _guardarInspeccion() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final session = PrevencionSession.instance;
    final obra = session.obraActiva;
    final usuario = session.usuarioActivo;

    if (obra == null || usuario == null) {
      return;
    }

    final inspeccion = InspeccionReporte(
      id: _idGenerado,
      obraId: obra.id,
      obraNombre: obra.nombre,
      registradoPor: usuario.nombre,
      inspector: _inspectorController.text.trim(),
      sector: _sectorController.text.trim(),
      tipo: _tipoSeleccionado,
      resultado: _resultadoSeleccionado,
      descripcionGeneral: _descripcionController.text.trim(),
      accionesInmediatas: _accionesController.text.trim(),
      comentario: _comentarioController.text.trim(),
      checklist: _checklist
          .map(
            (item) => ItemChecklistInspeccion(
              titulo: item.titulo,
              cumplido: item.cumplido,
            ),
          )
          .toList(),
      fotoPaths: List<String>.from(_fotoPaths),
      fecha: DateTime.now(),
      estado: EstadoInspeccion.abierta,
    );

    Navigator.pop(context, inspeccion);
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
        title: const Text('Nueva inspección'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                'Inspección y reporte',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1F1F1F),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Registra la revisión del sector, el checklist preventivo, el resultado general y la evidencia fotográfica.',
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
                  color: const Color(0xFFEAF4FB),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFC8E0F1)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.fact_check_outlined,
                      color: Color(0xFF2980B9),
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
                              color: Color(0xFF5A7184),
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
                controller: _inspectorController,
                textCapitalization: TextCapitalization.words,
                decoration: _inputDecoration(
                  label: 'Inspector o supervisor',
                  hint: 'Nombre del responsable de la revisión',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Ingresa el nombre del inspector';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _sectorController,
                textCapitalization: TextCapitalization.sentences,
                decoration: _inputDecoration(
                  label: 'Sector inspeccionado',
                  hint: 'Ej: bodega, frente norte, subterráneo, andamios',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Indica el sector inspeccionado';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<TipoInspeccion>(
                initialValue: _tipoSeleccionado,
                decoration: _inputDecoration(label: 'Tipo de inspección'),
                items: TipoInspeccion.values
                    .map(
                      (tipo) => DropdownMenuItem(
                        value: tipo,
                        child: Text(tipo.etiqueta),
                      ),
                    )
                    .toList(),
                onChanged: (tipo) {
                  if (tipo == null) {
                    return;
                  }
                  setState(() {
                    _tipoSeleccionado = tipo;
                  });
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<ResultadoInspeccion>(
                initialValue: _resultadoSeleccionado,
                decoration: _inputDecoration(label: 'Resultado general'),
                items: ResultadoInspeccion.values
                    .map(
                      (resultado) => DropdownMenuItem(
                        value: resultado,
                        child: Text(resultado.etiqueta),
                      ),
                    )
                    .toList(),
                onChanged: (resultado) {
                  if (resultado == null) {
                    return;
                  }
                  setState(() {
                    _resultadoSeleccionado = resultado;
                  });
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descripcionController,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 4,
                decoration: _inputDecoration(
                  label: 'Descripción general',
                  hint:
                      'Resume qué se revisó y cuáles fueron los principales hallazgos',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Describe la inspección realizada';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _accionesController,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 3,
                decoration: _inputDecoration(
                  label: 'Acciones inmediatas',
                  hint:
                      'Qué se debe corregir, señalizar o controlar después de la revisión',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Indica las acciones inmediatas';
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
                      'Observaciones para el siguiente turno o seguimiento posterior',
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
                      'Checklist preventivo',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1F1F1F),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Marca los puntos revisados para dejar trazabilidad del estado del sector.',
                      style: TextStyle(
                        fontSize: 14,
                        color: Color(0xFF6B6B6B),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ..._checklist.map(
                      (item) => CheckboxListTile(
                        value: item.cumplido,
                        contentPadding: EdgeInsets.zero,
                        activeColor: const Color(0xFF2980B9),
                        title: Text(item.titulo),
                        onChanged: (value) {
                          setState(() {
                            item.cumplido = value ?? false;
                          });
                        },
                      ),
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
                      'Adjunta fotos del sector inspeccionado, del hallazgo o del control instalado.',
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
                        foregroundColor: const Color(0xFF2980B9),
                        side: const BorderSide(color: Color(0xFF2980B9)),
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
                onPressed: _guardarInspeccion,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2980B9),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 56),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.save_outlined),
                label: const Text(
                  'Guardar inspección',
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

class _ChecklistFormItem {
  _ChecklistFormItem({
    required this.titulo,
  });

  final String titulo;
  bool cumplido = false;
}
