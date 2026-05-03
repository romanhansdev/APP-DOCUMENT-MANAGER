import 'package:flutter/material.dart';

import '../data/charlas_seguridad_data.dart';
import '../data/inspecciones_reportes_data.dart';
import '../data/prevencion_session.dart';
import '../data/riesgos_data.dart';
import '../data/zonas_restringidas_data.dart';
import '../models/charla_seguridad_model.dart';
import '../models/inspeccion_reporte_model.dart';
import '../models/riesgo_model.dart';
import '../models/usuario_prevencion_model.dart';
import '../models/zona_restringida_model.dart';

class PrevencionObraPage extends StatelessWidget {
  const PrevencionObraPage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = PrevencionSession.instance;

    return AnimatedBuilder(
      animation: session,
      builder: (context, _) {
        final usuario = session.usuarioActivo;

        if (usuario == null) {
          return const Scaffold(
            body: Center(
              child: Text('No hay un usuario activo en Prevención'),
            ),
          );
        }

        return Scaffold(
          backgroundColor: const Color(0xFFF6F4F7),
          appBar: AppBar(
            elevation: 0,
            backgroundColor: Colors.white,
            foregroundColor: Colors.black87,
            title: const Text('Panel de obra'),
          ),
          body: PrevencionObraContent(
            session: session,
            usuario: usuario,
            mostrarSelectorObra: true,
          ),
        );
      },
    );
  }
}

class PrevencionObraContent extends StatelessWidget {
  const PrevencionObraContent({
    super.key,
    required this.session,
    required this.usuario,
    required this.mostrarSelectorObra,
  });

  final PrevencionSession session;
  final UsuarioPrevencion usuario;
  final bool mostrarSelectorObra;

  @override
  Widget build(BuildContext context) {
    final obra = session.obraActiva;

    if (obra == null) {
      return const Center(
        child: Text('Selecciona una obra para continuar'),
      );
    }

    final riesgos = RiesgosRepository.instance.obtenerPorObra(obra.id);
    final zonas = ZonasRestringidasRepository.instance.obtenerPorObra(obra.id);
    final charlas = CharlasSeguridadRepository.instance.obtenerPorObra(obra.id);
    final inspecciones =
        InspeccionesReportesRepository.instance.obtenerPorObra(obra.id);
    final prevencionista = session.obtenerPrevencionistaDeObra(obra.id);

    final riesgosActivos =
        riesgos.where((item) => item.estado != EstadoRiesgo.controlado).length;
    final zonasActivas =
        zonas.where((item) => item.estado != EstadoZona.liberada).length;
    final charlasPendientes =
        charlas.where((item) => item.estado == EstadoCharla.pendiente).length;
    final inspeccionesAbiertas = inspecciones
        .where((item) => item.estado != EstadoInspeccion.cerrada)
        .length;

    final menuCards = <_ModuloCardData>[
      if (usuario.rol == RolPrevencion.prevencionista)
        _ModuloCardData(
          titulo: 'Gestión de Supervisores',
          subtitulo: 'Altas de acceso para supervisión en terreno.',
          icono: Icons.manage_accounts_outlined,
          color: const Color(0xFF1F1F1F),
          ruta: '/prevencion_usuarios',
        ),
      _ModuloCardData(
        titulo: 'AST',
        subtitulo: 'Análisis Seguro de Trabajo por tarea y frente.',
        icono: Icons.assignment_turned_in_outlined,
        color: const Color(0xFF2D6A4F),
        ruta: '/ast',
      ),
      _ModuloCardData(
        titulo: 'Protocolos MINSAL',
        subtitulo: 'Checklist de PREXOR, TMERT y Radiación UV.',
        icono: Icons.rule_folder_outlined,
        color: const Color(0xFF2455A6),
        ruta: '/protocolos_minsal',
      ),
      _ModuloCardData(
        titulo: 'Programa Preventivo',
        subtitulo: 'Actividades, responsables y seguimiento del plan.',
        icono: Icons.event_note_outlined,
        color: const Color(0xFF0A6784),
        ruta: '/programa_preventivo',
      ),
      _ModuloCardData(
        titulo: 'Base de Riesgos',
        subtitulo: 'Historial diario, semanal y mensual con patrones.',
        icono: Icons.analytics_outlined,
        color: const Color(0xFF0A6784),
        ruta: '/base_riesgos',
      ),
      _ModuloCardData(
        titulo: 'Registro de Riesgos',
        subtitulo: 'Hallazgos y seguimiento por obra.',
        icono: Icons.warning_amber_rounded,
        color: const Color(0xFFD94B4B),
        ruta: '/riesgos',
      ),
      if (usuario.rol != RolPrevencion.supervisor)
        _ModuloCardData(
          titulo: 'Zonas Restringidas',
          subtitulo: 'Cierres, restricciones y sectores críticos.',
          icono: Icons.block,
          color: const Color(0xFFE67E22),
          ruta: '/zonas_restringidas',
        ),
      _ModuloCardData(
        titulo: 'Charlas de Seguridad',
        subtitulo: 'Charlas diarias y evidencia del turno.',
        icono: Icons.groups,
        color: const Color(0xFF8E44AD),
        ruta: '/charlas_seguridad',
      ),
      _ModuloCardData(
        titulo: 'Inspecciones / Reportes',
        subtitulo: 'Checklist, observaciones y fotos de revisión.',
        icono: Icons.fact_check_outlined,
        color: const Color(0xFF2980B9),
        ruta: '/inspecciones_reportes',
      ),
    ];

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            obra.nombre,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1F1F1F),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${obra.ubicacion} · ${obra.mandante}',
            style: const TextStyle(
              fontSize: 15,
              color: Color(0xFF6B6B6B),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Perfil activo: ${usuario.nombre}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1F1F1F),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  usuario.rol.etiqueta,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF6B6B6B),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Prevencionista asignado: ${prevencionista?.nombre ?? 'Sin asignar'}',
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF444444),
                  ),
                ),
                if (mostrarSelectorObra &&
                    session.obrasUsuarioActivo.length > 1)
                  Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: DropdownButtonFormField<String>(
                      initialValue: obra.id,
                      decoration: InputDecoration(
                        labelText: 'Cambiar obra',
                        filled: true,
                        fillColor: const Color(0xFFF6F6F6),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      items: session.obrasUsuarioActivo
                          .map(
                            (item) => DropdownMenuItem(
                              value: item.id,
                              child: Text(item.nombre),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          session.seleccionarObra(value);
                        }
                      },
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _buildResumenCard(
                context: context,
                titulo: 'Base de riesgos',
                valor: riesgos.length.toString(),
                color: const Color(0xFF0A6784),
                icono: Icons.analytics_outlined,
                ruta: '/base_riesgos',
              ),
              _buildResumenCard(
                context: context,
                titulo: 'Riesgos activos',
                valor: riesgosActivos.toString(),
                color: const Color(0xFFD94B4B),
                icono: Icons.warning_amber_rounded,
                ruta: '/riesgos',
              ),
              if (usuario.rol != RolPrevencion.supervisor)
                _buildResumenCard(
                  context: context,
                  titulo: 'Zonas activas',
                  valor: zonasActivas.toString(),
                  color: const Color(0xFFE67E22),
                  icono: Icons.block,
                  ruta: '/zonas_restringidas',
                ),
              _buildResumenCard(
                context: context,
                titulo: 'Charlas pendientes',
                valor: charlasPendientes.toString(),
                color: const Color(0xFF8E44AD),
                icono: Icons.groups_outlined,
                ruta: '/charlas_seguridad',
              ),
              _buildResumenCard(
                context: context,
                titulo: 'Inspecciones abiertas',
                valor: inspeccionesAbiertas.toString(),
                color: const Color(0xFF2980B9),
                icono: Icons.fact_check_outlined,
                ruta: '/inspecciones_reportes',
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (usuario.rol == RolPrevencion.prevencionista) ...[
            _buildGestionSupervisoresCard(context),
            const SizedBox(height: 24),
          ],
          const Text(
            'Módulos de la obra',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1F1F1F),
            ),
          ),
          const SizedBox(height: 14),
          ...menuCards.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _buildModuloCard(context, item),
            ),
          ),
          if (usuario.rol == RolPrevencion.supervisor) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFEAF4FB),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Text(
                'Acceso supervisor: pensado para reportar riesgos, registrar charlas y generar inspecciones sin administrar toda la operación del prevencionista.',
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF35566E),
                  height: 1.4,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildResumenCard({
    required BuildContext context,
    required String titulo,
    required String valor,
    required Color color,
    required IconData icono,
    required String ruta,
  }) {
    return SizedBox(
      width: 170,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        elevation: 1,
        shadowColor: Colors.black.withValues(alpha: 0.05),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => Navigator.pushNamed(context, ruta),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icono, color: color),
                    ),
                    const Spacer(),
                    const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 16,
                      color: Color(0xFF9A9A9A),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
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
                const SizedBox(height: 6),
                const Text(
                  'Toca para abrir',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF9A9A9A),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGestionSupervisoresCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFF1F1F1F).withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.person_add_alt_1_outlined,
              color: Color(0xFF1F1F1F),
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Gestión de supervisores',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1F1F1F),
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Crea accesos para supervisores y asígnalos a tus obras activas.',
                  style: TextStyle(
                    fontSize: 13,
                    color: Color(0xFF6B6B6B),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          ElevatedButton(
            onPressed: () {
              Navigator.pushNamed(context, '/prevencion_usuarios');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1F1F1F),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text('Abrir'),
          ),
        ],
      ),
    );
  }

  Widget _buildModuloCard(BuildContext context, _ModuloCardData item) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      elevation: 2,
      shadowColor: Colors.black.withValues(alpha: 0.06),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.pushNamed(context, item.ruta),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: item.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  item.icono,
                  color: item.color,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.titulo,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF222222),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.subtitulo,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF6F6F6F),
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 18,
                color: Color(0xFF9A9A9A),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModuloCardData {
  _ModuloCardData({
    required this.titulo,
    required this.subtitulo,
    required this.icono,
    required this.color,
    required this.ruta,
  });

  final String titulo;
  final String subtitulo;
  final IconData icono;
  final Color color;
  final String ruta;
}
