import 'package:flutter/material.dart';

import '../models/casa_model.dart';
import '../models/partida_model.dart';
import '../repositories/partidas_repository.dart';

/// =======================================
/// PANTALLA: DETALLE DE CASA
/// =======================================
///
/// Esta pantalla recibe una vivienda seleccionada
/// y muestra las opciones disponibles dentro de esa casa.
///
/// Flujo:
/// Calidad → Casas → Casa específica → Plano / Observaciones
///
class CasaDetallePage extends StatelessWidget {
  const CasaDetallePage({super.key});

  @override
  Widget build(BuildContext context) {
    final casa = ModalRoute.of(context)!.settings.arguments as CasaModel;
    final partidas = casa.partidaIds
        .map(PartidasRepository.instance.obtenerPorId)
        .whereType<PartidaCalidadModel>()
        .toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F7),
      appBar: AppBar(
        title: Text(casa.nombre),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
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
                  Text(
                    '${casa.tipo} · ${casa.estadoGeneral.etiqueta}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: Colors.black54,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${partidas.length} partidas disponibles',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: partidas
                        .map(
                          (partida) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF2F2F7),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              partida.nombre,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 15),
            _buildOptionCard(
              context: context,
              titulo: 'Plano',
              icono: Icons.map_outlined,
              ruta: '/calidad_plano',
              casa: casa,
            ),
            const SizedBox(height: 15),
            _buildOptionCard(
              context: context,
              titulo: 'Observaciones',
              icono: Icons.camera_alt_outlined,
              ruta: '/calidad_observaciones',
              casa: casa,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionCard({
    required BuildContext context,
    required String titulo,
    required IconData icono,
    required String ruta,
    required CasaModel casa,
  }) {
    return GestureDetector(
      onTap: () {
        Navigator.pushNamed(
          context,
          ruta,
          arguments: casa,
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFE5E5EA),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icono,
                color: Colors.black87,
                size: 24,
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Text(
                titulo,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: Colors.grey,
            ),
          ],
        ),
      ),
    );
  }
}
