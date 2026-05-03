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
              child: GridView.count(
                crossAxisCount: 2,
                mainAxisSpacing: 18,
                crossAxisSpacing: 18,
                children: [
                  _menuButton(
                    context,
                    Icons.person_add_alt_1_rounded,
                    'Ingresar trabajador',
                    'Nuevo ingreso y anexos',
                    '/ingresar_trabajador',
                  ),
                  _menuButton(
                    context,
                    Icons.groups_rounded,
                    'Trabajadores',
                    'Listado general del personal',
                    '/trabajadores',
                  ),
                  _menuButton(
                    context,
                    Icons.tune_rounded,
                    'Filtrar documentos',
                    'Busqueda por RUT, estado y fechas',
                    '/filtrar_documentos',
                  ),
                  _menuButton(
                    context,
                    Icons.history_rounded,
                    'Historial',
                    'Seguimiento y cargas recientes',
                    '/historial',
                  ),
                ],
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
            const Spacer(),
            Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 16,
                color: RrhhUi.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: const TextStyle(
                color: RrhhUi.textMuted,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
