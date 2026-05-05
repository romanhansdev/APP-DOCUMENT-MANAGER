import 'package:flutter/material.dart';

import 'rrhh_ui.dart';

class RRHHMenuPage extends StatelessWidget {
  const RRHHMenuPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Gestion de personas',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: RrhhUi.textPrimary,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Administra trabajadores, contratos, anexos y documentacion en un solo flujo claro.',
                    style: TextStyle(
                      color: RrhhUi.textMuted,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final crossAxisCount = constraints.maxWidth < 700 ? 1 : 2;

                  return GridView.builder(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      mainAxisSpacing: 18,
                      crossAxisSpacing: 18,
                      mainAxisExtent: 190,
                    ),
                    itemCount: 4,
                    itemBuilder: (_, index) {
                      final items = [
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
                        (
                          icon: Icons.tune_rounded,
                          label: 'Filtrar documentos',
                          subtitle: 'Busqueda por RUT, estado y fechas',
                          route: '/filtrar_documentos',
                        ),
                        (
                          icon: Icons.history_rounded,
                          label: 'Historial',
                          subtitle: 'Seguimiento y cargas recientes',
                          route: '/historial',
                        ),
                      ];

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
      onTap: () => Navigator.pushNamed(context, route),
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
}
