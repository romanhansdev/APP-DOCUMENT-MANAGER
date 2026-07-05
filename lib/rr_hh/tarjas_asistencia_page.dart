import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/planilla_sueldos_data.dart';
import 'rrhh_ui.dart';

class TarjasAsistenciaPage extends StatefulWidget {
  const TarjasAsistenciaPage({
    super.key,
    this.obraInicial,
  });

  final String? obraInicial;

  @override
  State<TarjasAsistenciaPage> createState() => _TarjasAsistenciaPageState();
}

class _TarjasAsistenciaPageState extends State<TarjasAsistenciaPage> {
  final PlanillaSueldosRepository _repository =
      PlanillaSueldosRepository.instance;

  String? _obraSeleccionada;

  @override
  void initState() {
    super.initState();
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

  @override
  Widget build(BuildContext context) {
    final obras = _repository.obtenerObrasDisponibles(DateTime.now());
    if (_obraSeleccionada != null && !obras.contains(_obraSeleccionada)) {
      _obraSeleccionada = null;
    }
    final tarjas = _repository.obtenerTodasLasTarjas(
      obra: _obraSeleccionada,
    );

    return Scaffold(
      appBar: RrhhUi.appBar('Tarjas'),
      backgroundColor: RrhhUi.background,
      body: ListView(
        padding: const EdgeInsets.all(20),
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
                  'Historial de tarjas diarias',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: RrhhUi.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Aqui se revisan todas las tarjas cargadas por dia, con su obra, fecha de asistencia y respaldo fotografico.',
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
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _metric('${tarjas.length} tarjas'),
                    if (_obraSeleccionada != null) _metric(_obraSeleccionada!),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (tarjas.isEmpty)
            _emptyCard(
              'Todavia no hay tarjas cargadas${_obraSeleccionada == null ? '' : ' para la obra seleccionada'}.',
            )
          else
            ...tarjas.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _buildTarjaCard(item),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTarjaCard(TarjaAsistenciaDiaria item) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: RrhhUi.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (item.fotoBytes != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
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
                    color: RrhhUi.surfaceSoft,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.image_outlined,
                    color: RrhhUi.primaryDark,
                  ),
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
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: RrhhUi.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _metric(item.obra),
                        _metric(
                          DateFormat(
                            'EEEE dd MMM yyyy',
                            'es_CL',
                          ).format(item.fechaAsistencia),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Registrada el ${DateFormat('dd/MM/yyyy HH:mm').format(item.fechaRegistro)}',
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
        ],
      ),
    );
  }

  Widget _metric(String text) {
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
