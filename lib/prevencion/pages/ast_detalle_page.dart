import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/ast_data.dart';
import '../data/prevencion_session.dart';
import '../models/ast_model.dart';

/// Vista de detalle para revisar el contenido completo de un AST
/// y dejar trazabilidad del cierre cuando todo quedó controlado.
class AstDetallePage extends StatefulWidget {
  const AstDetallePage({
    super.key,
    required this.astId,
  });

  final String astId;

  @override
  State<AstDetallePage> createState() => _AstDetallePageState();
}

class _AstDetallePageState extends State<AstDetallePage> {
  final AstRepository _repository = AstRepository.instance;

  @override
  void initState() {
    super.initState();
    _repository.addListener(_refrescarPantalla);
  }

  @override
  void dispose() {
    _repository.removeListener(_refrescarPantalla);
    super.dispose();
  }

  void _refrescarPantalla() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _cerrarAst(AstRegistro registro) async {
    final controller = TextEditingController(
      text:
          'Se verificó en terreno que las medidas de seguridad fueron implementadas y la tarea quedó en orden.',
    );

    final observacion = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Cerrar AST'),
        content: TextField(
          controller: controller,
          minLines: 3,
          maxLines: 5,
          decoration: const InputDecoration(
            labelText: 'Registro de cierre',
            hintText: 'Describe cómo quedó controlada la tarea.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(
              context,
              controller.text.trim(),
            ),
            child: const Text('Cerrar AST'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (observacion == null || observacion.trim().isEmpty) {
      return;
    }

    final usuario = PrevencionSession.instance.usuarioActivo;
    _repository.cerrarAst(
      astId: registro.id,
      observacionCierre: observacion,
      cerradoPor: usuario?.nombre ?? registro.registradoPor,
    );

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('AST cerrado y registrado como conforme.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final registro = _repository.obtenerPorId(widget.astId);
    if (registro == null) {
      return const Scaffold(
        body: Center(
          child: Text('No se encontró el AST solicitado'),
        ),
      );
    }

    final dateFormat = DateFormat('dd/MM/yyyy');
    final colorEstado = switch (registro.estado) {
      EstadoAst.pendiente => const Color(0xFFE67E22),
      EstadoAst.enProceso => const Color(0xFF2980B9),
      EstadoAst.cerrado => const Color(0xFF2E9E62),
    };

    return Scaffold(
      backgroundColor: const Color(0xFFF6F4F7),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        title: const Text('Detalle AST'),
      ),
      floatingActionButton: registro.estado == EstadoAst.cerrado
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _cerrarAst(registro),
              backgroundColor: const Color(0xFF2D6A4F),
              foregroundColor: Colors.white,
              icon: const Icon(Icons.verified_outlined),
              label: const Text('Cerrar AST'),
            ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F3F3),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      registro.id,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF5A5A5A),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    registro.nombreTarea,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1F1F1F),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _DetallePill(
                        texto: registro.obraNombre,
                        icono: Icons.apartment_outlined,
                      ),
                      _DetallePill(
                        texto: registro.responsable,
                        icono: Icons.person_outline,
                      ),
                      _DetallePill(
                        texto: dateFormat.format(registro.fecha),
                        icono: Icons.event_outlined,
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: colorEstado.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          registro.estado.etiqueta,
                          style: TextStyle(
                            color: colorEstado,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _DetalleSection(
              titulo: 'Descripción',
              contenido: registro.descripcion,
            ),
            const SizedBox(height: 14),
            _DetalleSection(
              titulo: 'Riesgos identificados',
              contenido: registro.riesgosIdentificados,
            ),
            const SizedBox(height: 14),
            _DetalleSection(
              titulo: 'Medidas de control',
              contenido: registro.medidasControl,
            ),
            const SizedBox(height: 14),
            _DetalleSection(
              titulo: 'Responsable de ejecutar medidas de seguridad',
              contenido: registro.responsableMedidasSeguridadSeguro,
            ),
            const SizedBox(height: 14),
            _DetalleSection(
              titulo: 'Registro',
              contenido: 'Registrado por ${registro.registradoPor}',
            ),
            if (registro.tieneCierreFormal) ...[
              const SizedBox(height: 14),
              _DetalleSection(
                titulo: 'Cierre del AST',
                contenido:
                    '${registro.observacionCierre ?? 'AST cerrado conforme.'}\n\nCerrado por: ${registro.cerradoPor ?? 'Sin registro'}\nFecha de cierre: ${registro.fechaCierre == null ? 'Sin fecha' : dateFormat.format(registro.fechaCierre!)}',
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DetalleSection extends StatelessWidget {
  const _DetalleSection({
    required this.titulo,
    required this.contenido,
  });

  final String titulo;
  final String contenido;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1F1F1F),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            contenido,
            style: const TextStyle(
              fontSize: 14,
              color: Color(0xFF444444),
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetallePill extends StatelessWidget {
  const _DetallePill({
    required this.texto,
    required this.icono,
  });

  final String texto;
  final IconData icono;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F3F3),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 16, color: const Color(0xFF666666)),
          const SizedBox(width: 6),
          Text(
            texto,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF4A4A4A),
            ),
          ),
        ],
      ),
    );
  }
}
