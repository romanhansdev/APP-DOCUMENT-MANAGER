import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/prevencion_session.dart';
import '../data/zonas_restringidas_data.dart';
import '../models/usuario_prevencion_model.dart';
import '../models/zona_restringida_model.dart';
import 'nueva_zona_restringida_page.dart';

enum FiltroZona {
  todas,
  activas,
  monitoreo,
  liberadas,
}

class ZonasRestringidasPage extends StatefulWidget {
  const ZonasRestringidasPage({super.key});

  @override
  State<ZonasRestringidasPage> createState() => _ZonasRestringidasPageState();
}

class _ZonasRestringidasPageState extends State<ZonasRestringidasPage> {
  final ZonasRestringidasRepository _repository =
      ZonasRestringidasRepository.instance;
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');
  final GlobalKey _resultadosKey = GlobalKey();

  FiltroZona _filtroSeleccionado = FiltroZona.todas;
  bool _soloNoLiberadas = false;
  bool _soloAccesoTotal = false;

  @override
  void initState() {
    super.initState();
    _repository.addListener(_refrescarPantalla);
  }

  @override
  void dispose() {
    _repository.removeListener(_refrescarPantalla);
    super.dispose();
  }

  void _refrescarPantalla() {
    if (mounted) {
      setState(() {});
    }
  }

  List<ZonaRestringida> _zonasBase() {
    final obraId = PrevencionSession.instance.obraActivaId;
    if (obraId == null) {
      return _repository.todas;
    }

    return _repository.obtenerPorObra(obraId);
  }

  List<ZonaRestringida> _zonasFiltradas() {
    var zonas = switch (_filtroSeleccionado) {
      FiltroZona.todas => _zonasBase(),
      FiltroZona.activas =>
        _zonasBase().where((zona) => zona.estado == EstadoZona.activa).toList(),
      FiltroZona.monitoreo => _zonasBase()
          .where((zona) => zona.estado == EstadoZona.enMonitoreo)
          .toList(),
      FiltroZona.liberadas => _zonasBase()
          .where((zona) => zona.estado == EstadoZona.liberada)
          .toList(),
    };

    if (_soloNoLiberadas) {
      zonas =
          zonas.where((zona) => zona.estado != EstadoZona.liberada).toList();
    }

    if (_soloAccesoTotal) {
      zonas = zonas
          .where(
            (zona) => zona.tipoRestriccion == TipoRestriccion.accesoTotal,
          )
          .toList();
    }

    return zonas;
  }

  void _aplicarResumenFiltro(VoidCallback actualizar) {
    setState(actualizar);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = _resultadosKey.currentContext;
      if (context != null) {
        Scrollable.ensureVisible(
          context,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
          alignment: 0.08,
        );
      }
    });
  }

  Future<void> _crearNuevaZona() async {
    final nuevaZona = await Navigator.push<ZonaRestringida>(
      context,
      MaterialPageRoute(
        builder: (_) => const NuevaZonaRestringidaPage(),
      ),
    );

    if (nuevaZona == null) {
      return;
    }

    _repository.agregarZona(nuevaZona);

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Zona restringida registrada correctamente'),
      ),
    );
  }

  Future<void> _confirmarEliminacion(ZonaRestringida zona) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Eliminar zona'),
        content: const Text(
          '¿Deseas eliminar este registro de zona restringida? Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmar == true) {
      _repository.eliminarZona(zona.id);
    }
  }

  Color _colorTipo(TipoRestriccion tipo) {
    switch (tipo) {
      case TipoRestriccion.accesoTotal:
        return const Color(0xFFD94B4B);
      case TipoRestriccion.accesoParcial:
        return const Color(0xFFF4B400);
      case TipoRestriccion.accesoControlado:
        return const Color(0xFFE67E22);
    }
  }

  Color _colorEstado(EstadoZona estado) {
    switch (estado) {
      case EstadoZona.activa:
        return const Color(0xFFFFE8D8);
      case EstadoZona.enMonitoreo:
        return const Color(0xFFFFF2D8);
      case EstadoZona.liberada:
        return const Color(0xFFDAF4E4);
    }
  }

  IconData _iconoTipo(TipoRestriccion tipo) {
    switch (tipo) {
      case TipoRestriccion.accesoTotal:
        return Icons.block;
      case TipoRestriccion.accesoParcial:
        return Icons.warning_amber_rounded;
      case TipoRestriccion.accesoControlado:
        return Icons.admin_panel_settings_outlined;
    }
  }

  String _textoBotonEstado(EstadoZona estado) {
    switch (estado) {
      case EstadoZona.activa:
        return 'Pasar a monitoreo';
      case EstadoZona.enMonitoreo:
        return 'Liberar zona';
      case EstadoZona.liberada:
        return 'Zona liberada';
    }
  }

  Widget _buildResumenCard({
    required String titulo,
    required String valor,
    required Color color,
    required IconData icono,
    required VoidCallback onTap,
    bool isSelected = false,
  }) {
    return Material(
      color: isSelected ? color.withValues(alpha: 0.08) : Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icono, color: color),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      valor,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1F1F1F),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      titulo,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF6B6B6B),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                isSelected
                    ? Icons.radio_button_checked_rounded
                    : Icons.touch_app_outlined,
                size: 18,
                color: isSelected ? color : const Color(0xFF9A9A9A),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFiltroChip({
    required FiltroZona filtro,
    required String label,
  }) {
    final isSelected = _filtroSeleccionado == filtro;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (_) {
          setState(() {
            _filtroSeleccionado = filtro;
            _soloNoLiberadas = false;
            _soloAccesoTotal = false;
          });
        },
        labelStyle: TextStyle(
          fontWeight: FontWeight.w600,
          color: isSelected ? Colors.white : const Color(0xFF444444),
        ),
        selectedColor: const Color(0xFFE67E22),
        backgroundColor: Colors.white,
        side: BorderSide(
          color: isSelected ? const Color(0xFFE67E22) : const Color(0xFFE2E2E2),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
    );
  }

  Widget _buildInfoPill({
    required IconData icono,
    required String texto,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F3F3),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 16, color: const Color(0xFF666666)),
          const SizedBox(width: 6),
          Text(
            texto,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF4A4A4A),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildZonaCard(ZonaRestringida zona) {
    final colorTipo = _colorTipo(zona.tipoRestriccion);
    final tieneComentario = zona.comentario.trim().isNotEmpty;
    final vigenciaTexto = zona.vigenteHasta == null
        ? 'Sin fecha límite'
        : 'Vigente hasta ${_dateFormat.format(zona.vigenteHasta!)}';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: colorTipo.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  _iconoTipo(zona.tipoRestriccion),
                  color: colorTipo,
                  size: 28,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F3F3),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        zona.id,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF5A5A5A),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      zona.nombre,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1F1F1F),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      zona.ubicacion,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF6B6B6B),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: colorTipo.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  zona.tipoRestriccion.etiqueta,
                  style: TextStyle(
                    color: colorTipo,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            zona.motivo,
            style: const TextStyle(
              fontSize: 15,
              color: Color(0xFF333333),
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8F8F8),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Medidas de control',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: colorTipo,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  zona.medidasControl,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF444444),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          if (tieneComentario) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7EB),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Comentario',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: colorTipo,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    zona.comentario,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF444444),
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildInfoPill(
                icono: Icons.person_outline,
                texto: zona.responsable,
              ),
              _buildInfoPill(
                icono: Icons.badge_outlined,
                texto: zona.registradoPor,
              ),
              _buildInfoPill(
                icono: Icons.event_note_outlined,
                texto: vigenciaTexto,
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: _colorEstado(zona.estado),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  zona.estado.etiqueta,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF333333),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: zona.estado == EstadoZona.liberada
                      ? null
                      : () => _repository.avanzarEstado(zona.id),
                  style: ElevatedButton.styleFrom(
                    elevation: 0,
                    backgroundColor: colorTipo,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: const Color(0xFFE4E4E4),
                    disabledForegroundColor: const Color(0xFF6F6F6F),
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.task_alt_outlined),
                  label: Text(_textoBotonEstado(zona.estado)),
                ),
              ),
              const SizedBox(width: 10),
              IconButton(
                onPressed: () => _confirmarEliminacion(zona),
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0xFFF3F3F3),
                  minimumSize: const Size(48, 48),
                ),
                icon: const Icon(
                  Icons.delete_outline,
                  color: Color(0xFF7A7A7A),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: const Column(
        children: [
          Icon(
            Icons.gpp_maybe_outlined,
            size: 42,
            color: Color(0xFFE67E22),
          ),
          SizedBox(height: 12),
          Text(
            'No hay zonas para este filtro',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1F1F1F),
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 8),
          Text(
            'Registra una nueva zona restringida o cambia el filtro para revisar otros sectores.',
            style: TextStyle(
              fontSize: 14,
              color: Color(0xFF6B6B6B),
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = PrevencionSession.instance;
    final usuario = session.usuarioActivo;
    final obra = session.obraActiva;

    if (usuario?.rol == RolPrevencion.supervisor) {
      return Scaffold(
        backgroundColor: const Color(0xFFF6F4F7),
        appBar: AppBar(
          elevation: 0,
          backgroundColor: Colors.white,
          foregroundColor: Colors.black87,
          title: const Text('Zonas Restringidas'),
        ),
        body: const SafeArea(
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'El perfil Supervisor no administra zonas restringidas. Usa este acceso para riesgos, charlas e inspecciones.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  color: Color(0xFF4F4F4F),
                  height: 1.4,
                ),
              ),
            ),
          ),
        ),
      );
    }

    final zonasBase = _zonasBase();
    final zonas = _zonasFiltradas();
    final activas =
        zonasBase.where((zona) => zona.estado != EstadoZona.liberada).length;
    final accesoTotal = zonasBase
        .where((zona) => zona.tipoRestriccion == TipoRestriccion.accesoTotal)
        .length;
    final liberadas =
        zonasBase.where((zona) => zona.estado == EstadoZona.liberada).length;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F4F7),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        title: const Text('Zonas Restringidas'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _crearNuevaZona,
        backgroundColor: const Color(0xFFE67E22),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_location_alt_outlined),
        label: const Text('Nueva zona'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
          children: [
            const Text(
              'Control de accesos y sectores críticos',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1F1F1F),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Mantén trazabilidad de los sectores restringidos, el motivo de cierre y el estado de liberación para cada cuadrilla.',
              style: TextStyle(
                fontSize: 15,
                color: Color(0xFF6B6B6B),
                height: 1.4,
              ),
            ),
            if (obra != null) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE4E4E4)),
                ),
                child: Text(
                  'Obra activa: ${obra.nombre}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1F1F1F),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 22),
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth > 720;
                final cardWidth = isWide
                    ? (constraints.maxWidth - 12) / 2
                    : constraints.maxWidth;

                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SizedBox(
                      width: cardWidth,
                      child: _buildResumenCard(
                        titulo: 'Zonas registradas',
                        valor: zonasBase.length.toString(),
                        color: const Color(0xFF2980B9),
                        icono: Icons.map_outlined,
                        isSelected: _filtroSeleccionado == FiltroZona.todas &&
                            !_soloNoLiberadas &&
                            !_soloAccesoTotal,
                        onTap: () {
                          _aplicarResumenFiltro(() {
                            _filtroSeleccionado = FiltroZona.todas;
                            _soloNoLiberadas = false;
                            _soloAccesoTotal = false;
                          });
                        },
                      ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      child: _buildResumenCard(
                        titulo: 'Activas o en monitoreo',
                        valor: activas.toString(),
                        color: const Color(0xFFE67E22),
                        icono: Icons.gpp_maybe_outlined,
                        isSelected: _filtroSeleccionado == FiltroZona.todas &&
                            _soloNoLiberadas &&
                            !_soloAccesoTotal,
                        onTap: () {
                          _aplicarResumenFiltro(() {
                            _filtroSeleccionado = FiltroZona.todas;
                            _soloNoLiberadas = true;
                            _soloAccesoTotal = false;
                          });
                        },
                      ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      child: _buildResumenCard(
                        titulo: 'Acceso total',
                        valor: accesoTotal.toString(),
                        color: const Color(0xFFD94B4B),
                        icono: Icons.block,
                        isSelected: _filtroSeleccionado == FiltroZona.todas &&
                            !_soloNoLiberadas &&
                            _soloAccesoTotal,
                        onTap: () {
                          _aplicarResumenFiltro(() {
                            _filtroSeleccionado = FiltroZona.todas;
                            _soloNoLiberadas = false;
                            _soloAccesoTotal = true;
                          });
                        },
                      ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      child: _buildResumenCard(
                        titulo: 'Liberadas',
                        valor: liberadas.toString(),
                        color: const Color(0xFF2E9E62),
                        icono: Icons.verified_outlined,
                        isSelected:
                            _filtroSeleccionado == FiltroZona.liberadas &&
                                !_soloNoLiberadas &&
                                !_soloAccesoTotal,
                        onTap: () {
                          _aplicarResumenFiltro(() {
                            _filtroSeleccionado = FiltroZona.liberadas;
                            _soloNoLiberadas = false;
                            _soloAccesoTotal = false;
                          });
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 24),
            Container(key: _resultadosKey),
            const Text(
              'Estado de las zonas',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1F1F1F),
              ),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFiltroChip(
                    filtro: FiltroZona.todas,
                    label: 'Todas',
                  ),
                  _buildFiltroChip(
                    filtro: FiltroZona.activas,
                    label: 'Activas',
                  ),
                  _buildFiltroChip(
                    filtro: FiltroZona.monitoreo,
                    label: 'Monitoreo',
                  ),
                  _buildFiltroChip(
                    filtro: FiltroZona.liberadas,
                    label: 'Liberadas',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            if (zonas.isEmpty)
              _buildEmptyState()
            else
              ...zonas.map(_buildZonaCard),
          ],
        ),
      ),
    );
  }
}
