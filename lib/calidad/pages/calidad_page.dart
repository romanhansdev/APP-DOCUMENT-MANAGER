import 'package:flutter/material.dart';

import '../data/calidad_session.dart';
import '../../core/marca/marca.dart';
import '../../core/marca/ui_marca.dart';
import '../models/calidad_usuario_model.dart';

/// =======================================
/// PANTALLA PRINCIPAL DEL MÓDULO CALIDAD
/// =======================================
///
/// Esta pantalla actúa como punto de entrada al módulo de calidad.
/// Se simplifica la navegación para trabajar por vivienda,
/// eliminando accesos globales a plano y observaciones.
///
/// Flujo definido:
/// Calidad → Casas → Casa específica → Plano / Observaciones
///
class CalidadPage extends StatelessWidget {
  const CalidadPage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = CalidadSession.instance;

    return AnimatedBuilder(
      animation: session,
      builder: (context, _) {
        final usuario = session.usuarioActivo;
        return PaginaMarca(
          titulo: 'Calidad',
          acciones: [
            TextButton.icon(
              onPressed: () {
                session.cerrarSesion();
                Navigator.pushReplacementNamed(context, '/calidad');
              },
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: const Text('Salir'),
            ),
          ],
          children: [
            HeroMarca(
              etiqueta: usuario?.rol.etiqueta ?? 'Control de calidad',
              titulo: usuario?.nombre ?? 'Control de calidad',
              detalle: 'Viviendas, partidas y avances por nivel y espacio.',
              icono: Icons.verified_outlined,
            ),
            const SizedBox(height: 14),
            if (session.esAdministrador)
              BotonMarca(
                texto: 'Crear proyecto',
                icono: Icons.add_business_outlined,
                onPressed: () => Navigator.pushNamed(
                  context,
                  '/calidad_casas',
                  arguments: 'crear_proyecto',
                ),
              )
            else
              const AvisoMarca(
                'Como supervisor revisas y operas el módulo. Crear proyectos queda para el administrador.',
                color: Marca.navy,
              ),
            const TituloSeccionMarca('Accesos'),
            if (session.esAdministrador)
              FilaMarca(
                icono: Icons.supervisor_account_outlined,
                titulo: 'Supervisores',
                detalle: 'Crea accesos, asigna proyectos y responsables.',
                onTap: () =>
                    Navigator.pushNamed(context, '/calidad_supervisores'),
              ),
            FilaMarca(
              icono: Icons.home_work_outlined,
              titulo: 'Proyectos',
              detalle: 'Proyectos y sus casas por nivel y espacio.',
              color: Marca.naranja,
              onTap: () => Navigator.pushNamed(context, '/calidad_casas'),
            ),
            FilaMarca(
              icono: Icons.fact_check_outlined,
              titulo: 'Hojas de levantamiento',
              detalle:
                  'Observaciones, responsable y fotos del antes y después.',
              color: Marca.error,
              onTap: () =>
                  Navigator.pushNamed(context, '/calidad_levantamientos'),
            ),
            FilaMarca(
              icono: Icons.payments_outlined,
              titulo: 'Avance y producción',
              detalle: 'Partidas por trabajador, montos, extras y entregas.',
              color: const Color(0xFF1E9E63),
              onTap: () => Navigator.pushNamed(context, '/calidad_produccion'),
            ),
            FilaMarca(
              icono: Icons.assignment_turned_in_outlined,
              titulo: 'Entregas y manifiestos',
              detalle:
                  'Entregas con foto, manifiestos firmados y aprobaciones.',
              color: Marca.navy,
              onTap: () => Navigator.pushNamed(context, '/calidad_entregas'),
            ),
            FilaMarca(
              icono: Icons.groups_2_outlined,
              titulo: 'Cuadrillas',
              detalle: 'Equipos, partidas por trabajador y reparto del monto.',
              color: Marca.navyClaro,
              onTap: () => Navigator.pushNamed(context, '/calidad_cuadrillas'),
            ),
            FilaMarca(
              icono: Icons.insert_chart_outlined_rounded,
              titulo: 'Informes y reportes',
              detalle:
                  'PDF de pago por cuadrilla o trabajador, extras con fotos y Excel.',
              color: Marca.naranja,
              onTap: () => Navigator.pushNamed(context, '/calidad_informes'),
            ),
          ],
        );
      },
    );
  }
}
