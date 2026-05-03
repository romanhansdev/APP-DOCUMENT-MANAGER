import 'package:flutter/material.dart';

import '../data/prevencion_session.dart';
import '../data/zonas_restringidas_data.dart';
import '../models/zona_restringida_model.dart';

class NuevaZonaRestringidaPage extends StatefulWidget {
  const NuevaZonaRestringidaPage({super.key});

  @override
  State<NuevaZonaRestringidaPage> createState() =>
      _NuevaZonaRestringidaPageState();
}

class _NuevaZonaRestringidaPageState extends State<NuevaZonaRestringidaPage> {
  final _formKey = GlobalKey<FormState>();

  final _nombreController = TextEditingController();
  final _ubicacionController = TextEditingController();
  final _motivoController = TextEditingController();
  final _responsableController = TextEditingController();
  final _medidasController = TextEditingController();
  final _comentarioController = TextEditingController();

  TipoRestriccion _tipoSeleccionado = TipoRestriccion.accesoTotal;
  DateTime? _vigenteHasta;
  late final String _idGenerado;

  @override
  void initState() {
    super.initState();
    _idGenerado = ZonasRestringidasRepository.instance.generarNuevoId();
    final usuario = PrevencionSession.instance.usuarioActivo;
    if (usuario != null) {
      _responsableController.text = usuario.nombre;
    }
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _ubicacionController.dispose();
    _motivoController.dispose();
    _responsableController.dispose();
    _medidasController.dispose();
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
        borderSide: const BorderSide(color: Color(0xFFE67E22), width: 1.4),
      ),
    );
  }

  Future<void> _seleccionarVigencia() async {
    final now = DateTime.now();
    final fecha = await showDatePicker(
      context: context,
      initialDate: _vigenteHasta ?? now,
      firstDate: now,
      lastDate: DateTime(now.year + 5),
      helpText: 'Selecciona vigencia',
    );

    if (fecha == null) {
      return;
    }

    setState(() {
      _vigenteHasta = fecha;
    });
  }

  void _guardarZona() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final session = PrevencionSession.instance;
    final obra = session.obraActiva;
    final usuario = session.usuarioActivo;

    if (obra == null || usuario == null) {
      return;
    }

    final zona = ZonaRestringida(
      id: _idGenerado,
      obraId: obra.id,
      obraNombre: obra.nombre,
      registradoPor: usuario.nombre,
      nombre: _nombreController.text.trim(),
      ubicacion: _ubicacionController.text.trim(),
      motivo: _motivoController.text.trim(),
      tipoRestriccion: _tipoSeleccionado,
      responsable: _responsableController.text.trim(),
      medidasControl: _medidasController.text.trim(),
      comentario: _comentarioController.text.trim(),
      fechaRegistro: DateTime.now(),
      vigenteHasta: _vigenteHasta,
    );

    Navigator.pop(context, zona);
  }

  @override
  Widget build(BuildContext context) {
    final session = PrevencionSession.instance;
    final obra = session.obraActiva;
    final usuario = session.usuarioActivo;

    final vigenciaTexto = _vigenteHasta == null
        ? 'Sin fecha definida'
        : '${_vigenteHasta!.day.toString().padLeft(2, '0')}/'
            '${_vigenteHasta!.month.toString().padLeft(2, '0')}/'
            '${_vigenteHasta!.year}';

    return Scaffold(
      backgroundColor: const Color(0xFFF6F4F7),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        title: const Text('Nueva zona restringida'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                'Registrar zona',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1F1F1F),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Define el sector restringido, el nivel de acceso permitido y las medidas de control para el equipo en obra.',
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
                  color: const Color(0xFFFFF4E9),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFF2D3AC)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.pin_outlined,
                      color: Color(0xFFE67E22),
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
                              color: Color(0xFF7B6241),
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
                controller: _nombreController,
                textCapitalization: TextCapitalization.sentences,
                decoration: _inputDecoration(
                  label: 'Nombre de la zona',
                  hint:
                      'Ej: Excavación abierta, tablero eléctrico, bodega de químicos',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Ingresa el nombre de la zona';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _ubicacionController,
                textCapitalization: TextCapitalization.sentences,
                decoration: _inputDecoration(
                  label: 'Ubicación',
                  hint: 'Ej: Subterráneo, acceso norte, torre A',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Indica dónde está ubicada la zona';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<TipoRestriccion>(
                initialValue: _tipoSeleccionado,
                decoration: _inputDecoration(label: 'Tipo de restricción'),
                items: TipoRestriccion.values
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
              TextFormField(
                controller: _motivoController,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 4,
                decoration: _inputDecoration(
                  label: 'Motivo de la restricción',
                  hint:
                      'Explica el peligro o la condición que obliga a restringir el acceso',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Describe el motivo de la restricción';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _medidasController,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 3,
                decoration: _inputDecoration(
                  label: 'Medidas de control',
                  hint:
                      'Ej: barreras, señalética, bloqueo físico, control de ingreso',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Indica las medidas de control';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _responsableController,
                textCapitalization: TextCapitalization.words,
                decoration: _inputDecoration(
                  label: 'Responsable',
                  hint: 'Nombre de quien controla la zona',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Ingresa un responsable';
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
                  hint: 'Observaciones para cuadrillas o turno siguiente',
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
                      'Vigencia de la restricción',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1F1F1F),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      vigenciaTexto,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF666666),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _seleccionarVigencia,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFFE67E22),
                              side: const BorderSide(color: Color(0xFFE67E22)),
                              minimumSize: const Size.fromHeight(48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: const Icon(Icons.event_outlined),
                            label: const Text('Seleccionar fecha'),
                          ),
                        ),
                        if (_vigenteHasta != null) ...[
                          const SizedBox(width: 10),
                          IconButton(
                            onPressed: () {
                              setState(() {
                                _vigenteHasta = null;
                              });
                            },
                            style: IconButton.styleFrom(
                              backgroundColor: const Color(0xFFF3F3F3),
                            ),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              ElevatedButton.icon(
                onPressed: _guardarZona,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE67E22),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 56),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.save_outlined),
                label: const Text(
                  'Guardar zona',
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
