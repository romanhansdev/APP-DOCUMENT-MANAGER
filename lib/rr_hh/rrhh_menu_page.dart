import 'package:flutter/material.dart';

import '../prevencion/data/prevencion_session.dart';
import '../prevencion/models/usuario_prevencion_model.dart';
import 'data/rrhh_session.dart';
import '../core/marca/marca.dart';
import '../core/marca/ui_marca.dart';

class RRHHMenuPage extends StatelessWidget {
  const RRHHMenuPage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = RrhhSession.instance;

    return AnimatedBuilder(
      animation: session,
      builder: (context, _) {
        final usuario = session.usuarioActivo;
        final items = [
          if (session.esAdministrador)
            (
              icon: Icons.person_add_alt_1_rounded,
              label: 'Ingresar trabajador',
              subtitle: 'Nuevo ingreso y anexos',
              route: '/ingresar_trabajador',
              color: Marca.naranja,
            ),
          (
            icon: Icons.groups_rounded,
            label: 'Trabajadores',
            subtitle: 'Listado del personal',
            route: '/trabajadores',
            color: Marca.navy,
          ),
          if (session.esAdministrador)
            (
              icon: Icons.folder_shared_rounded,
              label: 'Documentación',
              subtitle: 'Contratos, anexos y finiquitos',
              route: '/filtrar_documentos',
              color: Marca.navy,
            ),
          (
            icon: Icons.history_rounded,
            label: 'Historial',
            subtitle: 'Cargas recientes',
            route: '/historial',
            color: Marca.navyClaro,
          ),
          (
            icon: Icons.health_and_safety_outlined,
            label: 'Entrega de EPP',
            subtitle: 'Control de EPP firmado',
            route: '/epp',
            color: Marca.naranja,
          ),
          if (session.esSupervisorObra)
            (
              icon: Icons.groups_2_rounded,
              label: 'Charla diaria',
              subtitle: 'Ejecuta la charla del día',
              route: '/charlas_seguridad',
              color: Marca.naranja,
            ),
        ];

        return PaginaMarca(
          titulo: 'Recursos Humanos',
          alVolver: () => Navigator.of(context).maybePop(),
          acciones: [
            TextButton.icon(
              onPressed: () {
                session.cerrarSesion();
                Navigator.pushReplacementNamed(context, '/rrhh');
              },
              style: TextButton.styleFrom(foregroundColor: Marca.navy),
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: const Text('Salir'),
            ),
          ],
          children: [
            HeroMarca(
              etiqueta: usuario?.rol.etiqueta ?? 'Gestión de personas',
              titulo: usuario?.nombre ?? 'Gestión de personas',
              detalle:
                  'Trabajadores, contratos, anexos y documentación en un solo lugar.',
              icono: Icons.badge_outlined,
            ),
            if (session.esSupervisorObra) ...[
              const SizedBox(height: 12),
              const AvisoMarca(
                'Como supervisor operas charlas y respaldos diarios. La creación de trabajadores queda para administración.',
                color: Marca.navy,
              ),
            ],
            const TituloSeccionMarca('Accesos'),
            GrillaMarca(
              children: [
                for (final item in items)
                  MosaicoMarca(
                    icono: item.icon,
                    titulo: item.label,
                    detalle: item.subtitle,
                    color: item.color,
                    onTap: () {
                      if (item.route == '/charlas_seguridad') {
                        _prepararSesionSupervisorPrevencion();
                      }
                      Navigator.pushNamed(context, item.route);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 14),
            const AvisoMarca(
              'Asistencia y sueldos: apagados hasta certificar el sistema ante la Dirección del Trabajo.',
            ),
          ],
        );
      },
    );
  }

  void _prepararSesionSupervisorPrevencion() {
    final session = PrevencionSession.instance;
    final usuarioActivo = session.usuarioActivo;
    if (usuarioActivo?.rol == RolPrevencion.supervisor) {
      return;
    }

    final supervisor = session.usuarios.cast<UsuarioPrevencion?>().firstWhere(
          (usuario) => usuario?.rol == RolPrevencion.supervisor,
          orElse: () => null,
        );
    if (supervisor != null) {
      session.seleccionarUsuario(supervisor);
    }
  }
}
