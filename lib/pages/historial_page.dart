import 'package:flutter/material.dart';

import '../data/historial_busquedas_data.dart';
import '../rr_hh/rrhh_ui.dart';
import 'package:document_manager/core/marca/marca.dart';

class HistorialPage extends StatefulWidget {
  const HistorialPage({super.key});

  @override
  State<HistorialPage> createState() => _HistorialPageState();
}

class _HistorialPageState extends State<HistorialPage> {
  @override
  Widget build(BuildContext context) {
    final busquedas = HistorialBusquedasData.obtenerBusquedas();

    return Scaffold(
      appBar: RrhhUi.appBar('Historial de busquedas'),
      backgroundColor: RrhhUi.background,
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: RrhhUi.cardDecoration(
                color: RrhhUi.surfaceSoft,
                highlighted: true,
              ),
              child: Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.history_rounded,
                      color: RrhhUi.primaryDark,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Ultimas busquedas realizadas',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: RrhhUi.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          busquedas.isEmpty
                              ? 'Aun no hay busquedas guardadas en RRHH.'
                              : 'Aqui se guardan las busquedas confirmadas y tambien los ultimos trabajadores consultados para reabrir su ficha rapido.',
                          style: const TextStyle(
                            color: RrhhUi.textMuted,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (busquedas.isNotEmpty)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () {
                    setState(HistorialBusquedasData.limpiar);
                  },
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text('Limpiar historial'),
                ),
              ),
            const SizedBox(height: 6),
            Expanded(
              child: busquedas.isEmpty
                  ? const Center(
                      child: Text(
                        'Todavia no se han registrado busquedas.\nUsa Documentacion de trabajadores y presiona Buscar.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey),
                      ),
                    )
                  : ListView.builder(
                      itemCount: busquedas.length,
                      itemBuilder: (_, index) {
                        final item = busquedas[index];
                        final categoria =
                            (item['categoria'] ?? 'Busqueda').toString();
                        final titulo = (item['titulo'] ?? categoria).toString();
                        final resumen = (item['resumen'] ?? '').toString();
                        final resultados =
                            (item['cantidadResultados'] ?? 0) as int;
                        final ruta = item['ruta'] as String?;
                        final argumentos = item['argumentos'];
                        final fecha = item['fechaBusqueda'] as DateTime? ??
                            DateTime.now();
                        final color = _colorCategoria(categoria);

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: RrhhUi.cardDecoration(),
                          child: ListTile(
                            onTap: ruta == null
                                ? null
                                : () {
                                    Navigator.pushNamed(
                                      context,
                                      ruta,
                                      arguments: argumentos,
                                    );
                                  },
                            contentPadding: const EdgeInsets.all(16),
                            leading: CircleAvatar(
                              backgroundColor: color.withValues(alpha: 0.12),
                              child: Icon(
                                _iconoCategoria(categoria),
                                color: color,
                              ),
                            ),
                            title: Text(
                              titulo,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: RrhhUi.textPrimary,
                              ),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                resumen,
                                style: const TextStyle(
                                  color: RrhhUi.textMuted,
                                  height: 1.35,
                                ),
                              ),
                            ),
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '$resultados resultado(s)',
                                  style: TextStyle(
                                    color: color,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _formatearFechaHora(fecha),
                                  style: const TextStyle(
                                    color: RrhhUi.textMuted,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _iconoCategoria(String categoria) {
    switch (categoria) {
      case 'Trabajador':
        return Icons.person_outline_rounded;
      case 'Ultimo trabajador':
        return Icons.manage_search_rounded;
      case 'Contrato':
        return Icons.description_outlined;
      case 'Anexo':
        return Icons.attach_file_rounded;
      case 'Documento del trabajador':
        return Icons.folder_open_outlined;
      case 'Todo':
        return Icons.search_rounded;
      default:
        return Icons.history_rounded;
    }
  }

  Color _colorCategoria(String categoria) {
    switch (categoria) {
      case 'Trabajador':
        return Marca.navy;
      case 'Ultimo trabajador':
        return Marca.navyClaro;
      case 'Contrato':
        return Marca.navy;
      case 'Anexo':
        return Marca.navyClaro;
      case 'Documento del trabajador':
        return Colors.blueGrey;
      case 'Todo':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  String _formatearFechaHora(DateTime fecha) {
    final base = fecha.toLocal().toString();
    return base.length >= 16
        ? base.substring(0, 16).replaceFirst('T', ' ')
        : base;
  }
}
