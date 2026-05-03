import 'package:flutter/material.dart';

import '../data/trabajadores_data.dart';
import '../data/contratos_data.dart';
import 'rrhh_ui.dart';

class TrabajadorDetallePage extends StatelessWidget {
  final String rutTrabajador;

  const TrabajadorDetallePage({
    super.key,
    required this.rutTrabajador,
  });

  @override
  Widget build(BuildContext context) {
    // ============================
    // OBTENER TRABAJADOR DESDE DATA
    // ============================
    final trabajador = TrabajadoresData.obtenerTrabajadores()
        .firstWhere(
          (t) => t['rut'] == rutTrabajador,
          orElse: () => {},
        );

    // ============================
    // VALIDACIÓN
    // ============================
    if (trabajador.isEmpty) {
      return const Scaffold(
        body: Center(
          child: Text('Trabajador no encontrado'),
        ),
      );
    }

    // ============================
    // DATOS DEL TRABAJADOR
    // ============================
    final String nombres = trabajador['nombres'] ?? '';
    final String apellidos = trabajador['apellidos'] ?? '';
    final String empresa = trabajador['empresa'] ?? '';
    final String nacionalidad = trabajador['nacionalidad'] ?? '';
    final String tipoEmpresa = trabajador['tipo_empresa'] ?? '';
    final String email = trabajador['email'] ?? '';
    final String direccion = trabajador['direccion'] ?? '';
    final String cargo = trabajador['cargo'] ?? '';
    final String obra = trabajador['hito'] ?? '';

    // ============================
    // CONTRATO BASE (SI EXISTE)
    // ============================
    final contratoBase =
        ContratosData.obtenerContratoBasePreferido(rutTrabajador);

    final String tipoContrato =
        contratoBase?['tipo'] ?? 'Sin contrato';
    final String estadoContrato =
        (trabajador['estado'] ?? contratoBase?['estado'] ?? 'Sin contrato')
            .toString();

    return Scaffold(
      appBar: RrhhUi.appBar('Detalle del trabajador'),
      backgroundColor: RrhhUi.background,
      body: SingleChildScrollView(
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
                  Text(
                    '$nombres $apellidos',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: RrhhUi.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'RUT: $rutTrabajador',
                    style: const TextStyle(color: RrhhUi.textMuted),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: RrhhUi.statusTint(estadoContrato),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      estadoContrato,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: RrhhUi.statusColor(estadoContrato),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: RrhhUi.cardDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Ficha del trabajador',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      color: RrhhUi.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _infoRow('Empresa', empresa),
                  _infoRow('Tipo empresa', tipoEmpresa),
                  _infoRow('Nacionalidad', nacionalidad),
                  if (email.isNotEmpty) _infoRow('Correo', email),
                  if (direccion.isNotEmpty) _infoRow('Direccion', direccion),
                  if (cargo.isNotEmpty) _infoRow('Cargo', cargo),
                  if (obra.isNotEmpty) _infoRow('Obra / hito', obra),
                  _infoRow('Contrato', tipoContrato),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Acciones',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 16,
                color: RrhhUi.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            _actionCard(
              icon: Icons.description_outlined,
              title: 'Contratos y anexos',
              subtitle: 'Revisa el historial contractual y adjunta archivos',
              onTap: () {
                Navigator.pushNamed(
                  context,
                  '/contratos_trabajador',
                  arguments: rutTrabajador,
                );
              },
            ),
            const SizedBox(height: 10),
            _actionCard(
              icon: Icons.folder_open_outlined,
              title: 'Documentos del trabajador',
              subtitle: 'Antecedentes, certificados y respaldos',
              onTap: () {
                Navigator.pushNamed(
                  context,
                  '/documentos_trabajador',
                  arguments: rutTrabajador,
                );
              },
            ),
            const SizedBox(height: 10),
            _actionCard(
              icon: Icons.edit_outlined,
              title: 'Editar trabajador',
              subtitle: 'Actualiza datos base y condiciones del vinculo',
              onTap: () {
                Navigator.pushNamed(
                  context,
                  '/editar_trabajador',
                  arguments: rutTrabajador,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(
                color: RrhhUi.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: RrhhUi.textPrimary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: RrhhUi.cardDecoration(),
        child: Row(
          children: [
            Container(
              height: 48,
              width: 48,
              decoration: BoxDecoration(
                color: RrhhUi.surfaceSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: RrhhUi.primaryDark),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: RrhhUi.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: RrhhUi.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: RrhhUi.textMuted),
          ],
        ),
      ),
    );
  }
}
