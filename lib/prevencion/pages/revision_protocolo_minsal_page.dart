import 'package:flutter/material.dart';

import '../data/prevencion_session.dart';
import '../data/protocolos_minsal_data.dart';
import '../models/protocolo_minsal_model.dart';

/// Pantalla para actualizar una revisión del protocolo seleccionado.
class RevisionProtocoloMinsalPage extends StatefulWidget {
  const RevisionProtocoloMinsalPage({
    super.key,
    required this.protocoloId,
  });

  final String protocoloId;

  @override
  State<RevisionProtocoloMinsalPage> createState() =>
      _RevisionProtocoloMinsalPageState();
}

class _RevisionProtocoloMinsalPageState
    extends State<RevisionProtocoloMinsalPage> {
  final _formKey = GlobalKey<FormState>();
  final _observacionController = TextEditingController();
  final _responsableController = TextEditingController();

  late ProtocoloMinsalRegistro _registro;
  late EstadoProtocoloMinsal _estadoSeleccionado;
  late PeriodicidadProtocoloMinsal _periodicidadSeleccionada;
  late DateTime _fechaRevision;

  @override
  void initState() {
    super.initState();
    final registro =
        ProtocolosMinsalRepository.instance.obtenerPorId(widget.protocoloId);
    _registro = registro!;
    _estadoSeleccionado = registro.estado;
    _periodicidadSeleccionada = registro.periodicidadSegura;
    _fechaRevision = registro.fechaRevision;
    _observacionController.text = registro.observacion;
    _responsableController.text = registro.responsable;
  }

  @override
  void dispose() {
    _observacionController.dispose();
    _responsableController.dispose();
    super.dispose();
  }

  Future<void> _seleccionarFecha() async {
    final fecha = await showDatePicker(
      context: context,
      initialDate: _fechaRevision,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );

    if (fecha == null) {
      return;
    }

    setState(() {
      _fechaRevision = fecha;
    });
  }

  void _guardar() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final usuario = PrevencionSession.instance.usuarioActivo;
    final actualizado = _registro.copyWith(
      estado: _estadoSeleccionado,
      observacion: _observacionController.text.trim(),
      fechaRevision: _fechaRevision,
      responsable: _responsableController.text.trim(),
      registradoPor: usuario?.nombre ?? _registro.registradoPor,
    );

    ProtocolosMinsalRepository.instance.registrarRevision(
      registroActualizado: actualizado,
      periodicidad: _periodicidadSeleccionada,
    );
    Navigator.pop(context);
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
        borderSide: const BorderSide(color: Color(0xFF2455A6), width: 1.4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F4F7),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        title: const Text('Revisión protocolo'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                _registro.nombre,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1F1F1F),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Obra: ${_registro.obraNombre}',
                style: const TextStyle(
                  fontSize: 15,
                  color: Color(0xFF6B6B6B),
                ),
              ),
              const SizedBox(height: 20),
              DropdownButtonFormField<EstadoProtocoloMinsal>(
                initialValue: _estadoSeleccionado,
                decoration: _inputDecoration(label: 'Estado de cumplimiento'),
                items: EstadoProtocoloMinsal.values
                    .map(
                      (estado) => DropdownMenuItem(
                        value: estado,
                        child: Text(estado.etiqueta),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value == null) {
                    return;
                  }
                  setState(() {
                    _estadoSeleccionado = value;
                  });
                },
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<PeriodicidadProtocoloMinsal>(
                initialValue: _periodicidadSeleccionada,
                decoration: _inputDecoration(label: 'Tipo de registro'),
                items: PeriodicidadProtocoloMinsal.values
                    .map(
                      (periodicidad) => DropdownMenuItem(
                        value: periodicidad,
                        child: Text(periodicidad.etiqueta),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value == null) {
                    return;
                  }
                  setState(() {
                    _periodicidadSeleccionada = value;
                  });
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _observacionController,
                minLines: 3,
                maxLines: 5,
                decoration: _inputDecoration(
                  label: 'Observación',
                  hint: 'Describe el avance o hallazgo de la revisión.',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Ingresa una observación.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _responsableController,
                decoration: _inputDecoration(
                  label: 'Responsable',
                  hint: 'Nombre del responsable de seguimiento',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Ingresa el responsable.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              InkWell(
                onTap: _seleccionarFecha,
                borderRadius: BorderRadius.circular(14),
                child: InputDecorator(
                  decoration: _inputDecoration(label: 'Fecha de revisión'),
                  child: Text(
                    '${_fechaRevision.day.toString().padLeft(2, '0')}/'
                    '${_fechaRevision.month.toString().padLeft(2, '0')}/'
                    '${_fechaRevision.year}',
                  ),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _guardar,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2455A6),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.save_outlined),
                label: const Text('Guardar revisión'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
