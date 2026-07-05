import 'package:flutter/material.dart';

import '../models/casa_model.dart';
import '../models/partida_model.dart';
import '../models/proyecto_calidad_model.dart';
import '../services/calidad_avance_service.dart';
import 'calidad_galeria_page.dart';

class CalidadAvancesPage extends StatefulWidget {
  const CalidadAvancesPage({super.key});

  @override
  State<CalidadAvancesPage> createState() => _CalidadAvancesPageState();
}

class _CalidadAvancesPageState extends State<CalidadAvancesPage> {
  final CalidadAvanceService _avanceService = CalidadAvanceService.instance;

  ProyectoCalidadModel? _proyectoSeleccionado;
  CasaModel? _casaSeleccionada;
  PartidaCalidadModel? _partidaSeleccionada;

  @override
  Widget build(BuildContext context) {
    final tipo =
        ModalRoute.of(context)!.settings.arguments as TipoVistaAvanceCalidad;
    final proyectos = _avanceService.proyectos;
    final casas = _avanceService.casas;
    final partidas = _avanceService.partidas;

    _proyectoSeleccionado ??= proyectos.isNotEmpty ? proyectos.first : null;
    _casaSeleccionada ??= casas.isNotEmpty ? casas.first : null;
    _partidaSeleccionada ??= partidas.isNotEmpty ? partidas.first : null;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: AppBar(
        title: Text(tipo.titulo),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF274055),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (tipo == TipoVistaAvanceCalidad.general)
            _buildGeneralView()
          else if (tipo == TipoVistaAvanceCalidad.porProyecto &&
              _proyectoSeleccionado != null)
            _buildProyectoView(
              proyectos: proyectos,
              proyecto: _proyectoSeleccionado!,
            )
          else if (tipo == TipoVistaAvanceCalidad.porCasa &&
              _casaSeleccionada != null)
            _buildCasaView(
              casas: casas,
              casa: _casaSeleccionada!,
            )
          else if (tipo == TipoVistaAvanceCalidad.porPartida &&
              _partidaSeleccionada != null)
            _buildPartidaView(
              partidas: partidas,
              partida: _partidaSeleccionada!,
            ),
        ],
      ),
    );
  }

  Widget _buildProyectoView({
    required List<ProyectoCalidadModel> proyectos,
    required ProyectoCalidadModel proyecto,
  }) {
    final resumen = _avanceService.avancePorProyecto();
    final casasProyecto = _avanceService.casas
        .where((casa) => casa.proyectoId == proyecto.id)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSelectorCard(
          titulo: 'Selecciona el proyecto',
          child: DropdownButtonFormField<ProyectoCalidadModel>(
            initialValue: proyecto,
            decoration: _inputDecoration('Proyecto'),
            items: proyectos
                .map(
                  (item) => DropdownMenuItem(
                    value: item,
                    child: Text(item.nombre),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value == null) return;
              setState(() {
                _proyectoSeleccionado = value;
              });
            },
          ),
        ),
        const SizedBox(height: 18),
        _buildHero(
          titulo: 'Avance de ${proyecto.nombre}',
          descripcion:
              'Promedio del avance de las unidades asociadas a este proyecto.',
          porcentaje: _avanceService.porcentajeProyecto(proyecto),
        ),
        const SizedBox(height: 18),
        if (casasProyecto.isEmpty)
          _buildEmptyCard(
            'Todavía no hay unidades cargadas en este proyecto.',
          )
        else
          ...casasProyecto.map(
            (casa) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _buildProgressCard(
                titulo: casa.nombre,
                subtitulo: '${casa.tipo} · ${casa.estadoGeneral.etiqueta}',
                porcentaje: _avanceService.porcentajeCasa(casa),
              ),
            ),
          ),
        const SizedBox(height: 8),
        ...resumen.entries.where((entry) => entry.key.id != proyecto.id).map(
              (entry) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _buildProgressCard(
                  titulo: entry.key.nombre,
                  subtitulo: entry.key.descripcion ?? 'Sin descripción',
                  porcentaje: entry.value,
                ),
              ),
            ),
      ],
    );
  }

  Widget _buildGeneralView() {
    final casas = _avanceService.casas;
    final general = _avanceService.porcentajeGeneral();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHero(
          titulo: 'Avance general del proyecto',
          descripcion:
              'Promedio de avance de las casas según el estado de sus partidas revisadas.',
          porcentaje: general,
        ),
        const SizedBox(height: 18),
        ...casas.map(
          (casa) => Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _buildProgressCard(
              titulo: casa.nombre,
              subtitulo: '${casa.tipo} · ${casa.estadoGeneral.etiqueta}',
              porcentaje: _avanceService.porcentajeCasa(casa),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCasaView({
    required List<CasaModel> casas,
    required CasaModel casa,
  }) {
    final resumen = _avanceService.avancePorPartidaCasa(casa);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSelectorCard(
          titulo: 'Selecciona la casa',
          child: DropdownButtonFormField<CasaModel>(
            initialValue: casa,
            decoration: _inputDecoration('Casa'),
            items: casas
                .map(
                  (item) => DropdownMenuItem(
                    value: item,
                    child: Text(item.nombre),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value == null) return;
              setState(() {
                _casaSeleccionada = value;
              });
            },
          ),
        ),
        const SizedBox(height: 18),
        _buildHero(
          titulo: 'Avance de ${casa.nombre}',
          descripcion: 'Cada partida aporta al porcentaje total de la casa.',
          porcentaje: _avanceService.porcentajeCasa(casa),
        ),
        const SizedBox(height: 18),
        ...resumen.entries.map(
          (entry) => Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _buildProgressCard(
              titulo: entry.key.nombre,
              subtitulo: entry.key.descripcion,
              porcentaje: entry.value,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPartidaView({
    required List<PartidaCalidadModel> partidas,
    required PartidaCalidadModel partida,
  }) {
    final resumen = _avanceService.avancePorPartidaGlobal(partida.id);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSelectorCard(
          titulo: 'Selecciona la partida',
          child: DropdownButtonFormField<PartidaCalidadModel>(
            initialValue: partida,
            decoration: _inputDecoration('Partida'),
            items: partidas
                .map(
                  (item) => DropdownMenuItem(
                    value: item,
                    child: Text(item.nombre),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value == null) return;
              setState(() {
                _partidaSeleccionada = value;
              });
            },
          ),
        ),
        const SizedBox(height: 18),
        _buildHero(
          titulo: 'Avance por partida',
          descripcion:
              'Comparación de ${partida.nombre} entre las distintas casas.',
          porcentaje: resumen.isEmpty
              ? 0
              : resumen.values.fold<double>(0, (acc, item) => acc + item) /
                  resumen.length,
        ),
        const SizedBox(height: 18),
        ...resumen.entries.map(
          (entry) => Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _buildProgressCard(
              titulo: entry.key.nombre,
              subtitulo: entry.key.tipo,
              porcentaje: entry.value,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHero({
    required String titulo,
    required String descripcion,
    required double porcentaje,
  }) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: [
            Color(0xFFEEF5FB),
            Color(0xFFD9E9F6),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: Color(0xFF22313F),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            descripcion,
            style: const TextStyle(
              fontSize: 14,
              height: 1.45,
              color: Color(0xFF66788A),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '${porcentaje.toStringAsFixed(1)}%',
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              color: Color(0xFF2B5876),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectorCard({
    required String titulo,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE1EAF2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF22313F),
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _buildEmptyCard(String texto) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE1EAF2)),
      ),
      child: Text(
        texto,
        style: const TextStyle(
          fontSize: 13,
          color: Color(0xFF66788A),
        ),
      ),
    );
  }

  Widget _buildProgressCard({
    required String titulo,
    required String subtitulo,
    required double porcentaje,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE1EAF2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: Color(0xFF22313F),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitulo,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF66788A),
            ),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: porcentaje / 100,
              minHeight: 12,
              backgroundColor: const Color(0xFFEAF3FA),
              valueColor: const AlwaysStoppedAnimation(Color(0xFF2B5876)),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '${porcentaje.toStringAsFixed(1)}%',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Color(0xFF2B5876),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      filled: true,
      fillColor: const Color(0xFFF8FBFE),
    );
  }
}
