import 'package:flutter/material.dart';

import '../../core/marca/marca.dart';
import '../../core/marca/ui_marca.dart';
import '../data/charlas_seguridad_data.dart';
import '../data/prevencion_session.dart';
import '../data/riesgos_data.dart';
import '../models/charla_seguridad_model.dart';
import '../models/riesgo_model.dart';
import '../models/usuario_prevencion_model.dart';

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
          return PaginaMarca(
            titulo: 'Panel de obra',
            children: [
              const AvisoMarca(
                'Primero ingresa al módulo de Prevención con tu usuario.',
                color: Marca.navy,
              ),
              const SizedBox(height: 12),
              BotonMarca(
                texto: 'Ir a Prevención',
                onPressed: () =>
                    Navigator.pushReplacementNamed(context, '/prevencion'),
              ),
            ],
          );
        }

        return PaginaMarca(
          titulo: 'Panel de obra',
          subtitulo: '${usuario.nombre} · ${usuario.rol.etiqueta}',
          cuerpo: PrevencionObraContent(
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
    final charlas = CharlasSeguridadRepository.instance.obtenerPorObra(obra.id);
    final prevencionista = session.obtenerPrevencionistaDeObra(obra.id);

    final riesgosActivos =
        riesgos.where((item) => item.estado != EstadoRiesgo.controlado).length;
    final charlasPendientes =
        charlas.where((item) => item.estado == EstadoCharla.pendiente).length;
    final charlasRealizadas =
        charlas.where((item) => item.estado != EstadoCharla.pendiente).length;

    final menuCards = <_ModuloCardData>[
      if (usuario.rol == RolPrevencion.jefePrevencion)
        _ModuloCardData(
          titulo: 'Gestión de usuarios',
          subtitulo:
              'Altas y asignación de administradores, prevencionistas y supervisores.',
          icono: Icons.manage_accounts_outlined,
          color: Marca.navy,
          ruta: '/prevencion_usuarios',
        ),
      _ModuloCardData(
        titulo: 'Base de Riesgos',
        subtitulo: 'Historial diario, semanal y mensual con patrones.',
        icono: Icons.analytics_outlined,
        color: const Color(0xFF3A4D78),
        ruta: '/base_riesgos',
      ),
      if (usuario.rol != RolPrevencion.supervisor)
        _ModuloCardData(
          titulo: 'Entrega de EPP',
          subtitulo:
              'Ficha por trabajador: entrega, firma con clave y devolución.',
          icono: Icons.health_and_safety_outlined,
          color: Marca.naranja,
          ruta: '/epp',
        ),
      _ModuloCardData(
        titulo: 'Registro de Riesgos',
        subtitulo: 'Inspecciones, hallazgos y levantamientos por obra.',
        icono: Icons.warning_amber_rounded,
        color: Marca.error,
        ruta: '/riesgos',
      ),
      if (usuario.rol != RolPrevencion.supervisor)
        _ModuloCardData(
          titulo: 'Cargar Charlas Diarias',
          subtitulo: 'Programa charlas del mes desde catálogo por obra.',
          icono: Icons.event_available_outlined,
          color: const Color(0xFF1F2E4D),
          ruta: '/cargar_charlas_diarias',
        ),
      if (usuario.rol != RolPrevencion.supervisor)
        _ModuloCardData(
          titulo: 'Charlas realizadas',
          subtitulo: 'Revisa asistencia, firmas, evidencia y PDF por jornada.',
          icono: Icons.groups,
          color: const Color(0xFF1F2E4D),
          ruta: '/charlas_realizadas',
        )
      else
        _ModuloCardData(
          titulo: 'Charlas realizadas',
          subtitulo:
              'Consulta las charlas ejecutadas y su evidencia de terreno.',
          icono: Icons.groups,
          color: const Color(0xFF1F2E4D),
          ruta: '/charlas_realizadas',
        ),
    ];

    final esSupervisor = usuario.rol == RolPrevencion.supervisor;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
      children: [
        HeroMarca(
          etiqueta: '${obra.ubicacion} · ${obra.mandante}',
          titulo: obra.nombre,
          detalle:
              'Prevencionista: ${prevencionista?.nombre ?? 'sin asignar'}',
          icono: Icons.apartment_outlined,
        ),
        if (mostrarSelectorObra &&
            !esSupervisor &&
            session.obrasUsuarioActivo.length > 1) ...[
          const SizedBox(height: 12),
          TarjetaMarca(
            padding: const EdgeInsets.all(12),
            child: DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: obra.id,
              decoration: decoracionCampoMarca(
                label: 'Obra a visualizar',
                icono: Icons.swap_horiz_rounded,
              ),
              items: session.obrasUsuarioActivo
                  .map(
                    (item) => DropdownMenuItem(
                      value: item.id,
                      child: Text(item.nombre, overflow: TextOverflow.ellipsis),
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
        const TituloSeccionMarca('Resumen'),
        GrillaMarca(
          children: [
            MosaicoMarca(
              icono: Icons.warning_amber_rounded,
              titulo: riesgosActivos.toString(),
              detalle: 'Riesgos activos',
              color: Marca.error,
              onTap: () => Navigator.pushNamed(context, '/riesgos'),
            ),
            MosaicoMarca(
              icono: Icons.groups_outlined,
              titulo: esSupervisor
                  ? charlasRealizadas.toString()
                  : charlasPendientes.toString(),
              detalle:
                  esSupervisor ? 'Charlas realizadas' : 'Charlas pendientes',
              color: Marca.naranja,
              onTap: () => Navigator.pushNamed(
                context,
                esSupervisor ? '/charlas_realizadas' : '/charlas_seguridad',
              ),
            ),
          ],
        ),
        const TituloSeccionMarca('Módulos de la obra'),
        ...menuCards.map(
          (item) => FilaMarca(
            icono: item.icono,
            titulo: item.titulo,
            detalle: item.subtitulo,
            color: item.color,
            onTap: () => Navigator.pushNamed(context, item.ruta),
          ),
        ),
        if (esSupervisor) ...[
          const SizedBox(height: 6),
          const AvisoMarca(
            'Como supervisor ejecutas las charlas asignadas y reportas riesgos y hallazgos.',
            color: Marca.navy,
          ),
        ],
      ],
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
