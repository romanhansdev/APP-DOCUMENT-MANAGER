import 'package:flutter/material.dart';

import '../models/casa_model.dart';
import '../repositories/casas_repository.dart';

class CasasPage extends StatelessWidget {
  const CasasPage({super.key});

  @override
  Widget build(BuildContext context) {
    final casas = CasasRepository.instance.todas;

    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F7),
      appBar: AppBar(
        title: const Text('Casas'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: casas.length,
        itemBuilder: (context, index) {
          final casa = casas[index];
          return _buildCasaCard(context, casa);
        },
      ),
    );
  }

  Widget _buildCasaCard(BuildContext context, CasaModel casa) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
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
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFFE5E5EA),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.home_work_outlined,
            color: Colors.black87,
          ),
        ),
        title: Text(
          casa.nombre,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            '${casa.tipo} · ${casa.estadoGeneral.etiqueta}',
            style: const TextStyle(
              fontSize: 13,
              color: Colors.black54,
            ),
          ),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          size: 16,
          color: Colors.grey,
        ),
        onTap: () {
          Navigator.pushNamed(
            context,
            '/calidad_casa_detalle',
            arguments: casa,
          );
        },
      ),
    );
  }
}
