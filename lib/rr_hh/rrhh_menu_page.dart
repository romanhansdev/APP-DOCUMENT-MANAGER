import 'package:flutter/material.dart';

import '../prevencion/data/prevencion_session.dart';
import '../prevencion/models/usuario_prevencion_model.dart';
import 'data/rrhh_session.dart';
import 'rrhh_ui.dart';

class RRHHMenuPage extends StatelessWidget {
  const RRHHMenuPage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = RrhhSession.instance;

    return AnimatedBuilder(
      animation: session,
      builder: (context, _) => Scaffold(
        appBar: RrhhUi.appBar('Recursos Humanos'),
        backgroundColor: RrhhUi.background,
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: RrhhUi.cardDecoration(
                  color: RrhhUi.surfaceSoft,
                  highlighted: true,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Gestion de personas',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: RrhhUi.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Administra trabajadores, contratos, anexos y documentacion en un solo flujo claro.',
                      style: TextStyle(
                        color: RrhhUi.textMuted,
                        height: 1.4,
                      ),
                    ),
                    if (session.usuarioActivo != null) ...[
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          _rolePill(session.usuarioActivo!.nombre),
                          _rolePill(session.usuarioActivo!.rol.etiqueta),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  if (session.esSupervisorObra)
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF6E8),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0xFFF0D49A)),
                        ),
                        child: const Text(
                          'El supervisor puede operar asistencia, planilla y respaldos diarios. La creación de trabajadores y filtros avanzados quedan para administración.',
                          style: TextStyle(
                            color: Color(0xFF7E5A16),
                            height: 1.35,
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    onPressed: () {
                      session.cerrarSesion();
                      Navigator.pushReplacementNamed(context, '/rrhh');
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: RrhhUi.primaryDark,
                      side: const BorderSide(color: RrhhUi.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: const Icon(Icons.logout_rounded),
                    label: const Text('Salir'),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final crossAxisCount = constraints.maxWidth < 700 ? 1 : 2;
                    final items = [
                      if (session.esAdministrador)
                        (
                          icon: Icons.person_add_alt_1_rounded,
                          label: 'Ingresar trabajador',
                          subtitle: 'Nuevo ingreso y anexos',
                          route: '/ingresar_trabajador',
                        ),
                      (
                        icon: Icons.groups_rounded,
                        label: 'Trabajadores',
                        subtitle: 'Listado general del personal',
                        route: '/trabajadores',
                      ),
                      if (session.esAdministrador)
                        (
                          icon: Icons.folder_shared_rounded,
                          label: 'Documentacion de trabajadores',
                          subtitle:
                              'Contratos, anexos, documentos y finiquitos',
                          route: '/filtrar_documentos',
                        ),
                      (
                        icon: Icons.history_rounded,
                        label: 'Historial',
                        subtitle: 'Seguimiento y cargas recientes',
                        route: '/historial',
                      ),
                      if (session.esAdministrador)
                        (
                          icon: Icons.receipt_long_rounded,
                          label: 'Sueldos y planilla',
                          subtitle: 'Dias trabajados, horas extra y anticipos',
                          route: '/sueldos_planilla',
                        ),
                      (
                        icon: Icons.fact_check_rounded,
                        label: session.esSupervisorObra
                            ? 'Cargar asistencia'
                            : 'Asistencia',
                        subtitle: session.esSupervisorObra
                            ? 'Tarja diaria, foto de respaldo y observaciones'
                            : 'Revision diaria de asistencia por obra y trabajador',
                        route: '/cargar_asistencia',
                      ),
                      if (session.esSupervisorObra)
                        (
                          icon: Icons.groups_2_rounded,
                          label: 'Charla diaria',
                          subtitle:
                              'Ejecuta la charla planificada y adjunta evidencia',
                          route: '/charlas_seguridad',
                        ),
                    ];

                    return GridView.builder(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        mainAxisSpacing: 18,
                        crossAxisSpacing: 18,
                        mainAxisExtent: 190,
                      ),
                      itemCount: items.length,
                      itemBuilder: (_, index) {
                        final item = items[index];
                        return _menuButton(
                          context,
                          item.icon,
                          item.label,
                          item.subtitle,
                          item.route,
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _rolePill(String text) {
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

  Widget _menuButton(
    BuildContext context,
    IconData icon,
    String label,
    String subtitle,
    String route,
  ) {
    return InkWell(
      onTap: () {
        if (route == '/charlas_seguridad') {
          _prepararSesionSupervisorPrevencion();
        }
        Navigator.pushNamed(context, route);
      },
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: RrhhUi.cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 52,
              width: 52,
              decoration: BoxDecoration(
                color: RrhhUi.surfaceSoft,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, size: 28, color: RrhhUi.primaryDark),
            ),
            const SizedBox(height: 18),
            Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 16,
                color: RrhhUi.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Text(
                subtitle,
                style: const TextStyle(
                  color: RrhhUi.textMuted,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      ),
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
