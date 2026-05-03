import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/ast_data.dart';
import '../data/prevencion_session.dart';
import '../models/ast_model.dart';
import 'ast_detalle_page.dart';
import 'nuevo_ast_page.dart';

enum FiltroAst {
  todos,
  pendientes,
  enProceso,
  cerrados,
}

/// Pantalla principal para listar y gestionar los AST de la obra activa.
class AstPage extends StatefulWidget {
  const AstPage({super.key});

  @override
  State<AstPage> createState() => _AstPageState();
}

class _AstPageState extends State<AstPage> {
  final AstRepository _repository = AstRepository.instance;
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');

  FiltroAst _filtroSeleccionado = FiltroAst.todos;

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

  List<AstRegistro> _astBase() {
    final obraId = PrevencionSession.instance.obraActivaId;
    if (obraId == null) {
      return _repository.todos;
    }

    return _repository.obtenerPorObra(obraId);
  }

  List<AstRegistro> _astFiltrados() {
    return switch (_filtroSeleccionado) {
      FiltroAst.todos => _astBase(),
      FiltroAst.pendientes =>
        _astBase().where((item) => item.estado == EstadoAst.pendiente).toList(),
      FiltroAst.enProceso =>
        _astBase().where((item) => item.estado == EstadoAst.enProceso).toList(),
      FiltroAst.cerrados =>
        _astBase().where((item) => item.estado == EstadoAst.cerrado).toList(),
    };
  }

  Future<void> _crearAst() async {
    final nuevoAst = await Navigator.push<AstRegistro>(
      context,
      MaterialPageRoute(
        builder: (_) => const NuevoAstPage(),
      ),
    );

    if (nuevoAst == null) {
      return;
    }

    _repository.agregarAst(nuevoAst);

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('AST registrado correctamente'),
      ),
    );
  }

  Color _colorEstado(EstadoAst estado) {
    switch (estado) {
      case EstadoAst.pendiente:
        return const Color(0xFFE67E22);
      case EstadoAst.enProceso:
        return const Color(0xFF2980B9);
      case EstadoAst.cerrado:
        return const Color(0xFF2E9E62);
    }
  }

  @override
  Widget build(BuildContext context) {
    final obra = PrevencionSession.instance.obraActiva;
    final registros = _astFiltrados();
    final base = _astBase();

    return Scaffold(
      backgroundColor: const Color(0xFFF6F4F7),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        title: const Text('AST'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _crearAst,
        backgroundColor: const Color(0xFF2D6A4F),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_task_outlined),
        label: const Text('Nuevo AST'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
          children: [
            const Text(
              'Análisis Seguro de Trabajo',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1F1F1F),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Registra tareas, riesgos y medidas de control antes de ejecutar actividades críticas en obra.',
              style: TextStyle(
                fontSize: 15,
                color: Color(0xFF6B6B6B),
                height: 1.4,
              ),
            ),
            if (obra != null) ...[
              const SizedBox(height: 14),
              _ObraInfoCard(
                texto: 'Obra activa: ${obra.nombre}',
              ),
            ],
            const SizedBox(height: 22),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _ResumenAstCard(
                  titulo: 'Total',
                  valor: base.length.toString(),
                  color: const Color(0xFF1F1F1F),
                ),
                _ResumenAstCard(
                  titulo: 'Pendientes',
                  valor: base
                      .where((item) => item.estado == EstadoAst.pendiente)
                      .length
                      .toString(),
                  color: const Color(0xFFE67E22),
                ),
                _ResumenAstCard(
                  titulo: 'En proceso',
                  valor: base
                      .where((item) => item.estado == EstadoAst.enProceso)
                      .length
                      .toString(),
                  color: const Color(0xFF2980B9),
                ),
                _ResumenAstCard(
                  titulo: 'Cerrados',
                  valor: base
                      .where((item) => item.estado == EstadoAst.cerrado)
                      .length
                      .toString(),
                  color: const Color(0xFF2E9E62),
                ),
              ],
            ),
            const SizedBox(height: 18),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FiltroChipAst(
                    label: 'Todos',
                    seleccionado: _filtroSeleccionado == FiltroAst.todos,
                    onTap: () => setState(() {
                      _filtroSeleccionado = FiltroAst.todos;
                    }),
                  ),
                  _FiltroChipAst(
                    label: 'Pendientes',
                    seleccionado: _filtroSeleccionado == FiltroAst.pendientes,
                    onTap: () => setState(() {
                      _filtroSeleccionado = FiltroAst.pendientes;
                    }),
                  ),
                  _FiltroChipAst(
                    label: 'En proceso',
                    seleccionado: _filtroSeleccionado == FiltroAst.enProceso,
                    onTap: () => setState(() {
                      _filtroSeleccionado = FiltroAst.enProceso;
                    }),
                  ),
                  _FiltroChipAst(
                    label: 'Cerrados',
                    seleccionado: _filtroSeleccionado == FiltroAst.cerrados,
                    onTap: () => setState(() {
                      _filtroSeleccionado = FiltroAst.cerrados;
                    }),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            if (registros.isEmpty)
              const _EstadoVacioCard(
                texto:
                    'Todavía no hay AST registrados para este filtro. Puedes crear el primero desde esta misma pantalla.',
              ),
            ...registros.map(
              (registro) => Container(
                margin: const EdgeInsets.only(bottom: 14),
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AstDetallePage(astId: registro.id),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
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
                                    const SizedBox(height: 10),
                                    Text(
                                      registro.nombreTarea,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF1F1F1F),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      registro.responsable,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        color: Color(0xFF6B6B6B),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Medidas a cargo de ${registro.responsableMedidasSeguridadSeguro}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF2D6A4F),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: _colorEstado(
                                    registro.estado,
                                  ).withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text(
                                  registro.estado.etiqueta,
                                  style: TextStyle(
                                    color: _colorEstado(registro.estado),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(
                            registro.descripcion,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF404040),
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _InfoPillAst(
                                icono: Icons.event_outlined,
                                texto: _dateFormat.format(registro.fecha),
                              ),
                              _InfoPillAst(
                                icono: Icons.badge_outlined,
                                texto: registro.registradoPor,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResumenAstCard extends StatelessWidget {
  const _ResumenAstCard({
    required this.titulo,
    required this.valor,
    required this.color,
  });

  final String titulo;
  final String valor;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 160,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            valor,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            titulo,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF6B6B6B),
            ),
          ),
        ],
      ),
    );
  }
}

class _FiltroChipAst extends StatelessWidget {
  const _FiltroChipAst({
    required this.label,
    required this.seleccionado,
    required this.onTap,
  });

  final String label;
  final bool seleccionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: seleccionado,
        onSelected: (_) => onTap(),
        selectedColor: const Color(0xFF2D6A4F),
        backgroundColor: Colors.white,
        side: BorderSide(
          color:
              seleccionado ? const Color(0xFF2D6A4F) : const Color(0xFFE2E2E2),
        ),
        labelStyle: TextStyle(
          color: seleccionado ? Colors.white : const Color(0xFF444444),
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _InfoPillAst extends StatelessWidget {
  const _InfoPillAst({
    required this.icono,
    required this.texto,
  });

  final IconData icono;
  final String texto;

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

class _ObraInfoCard extends StatelessWidget {
  const _ObraInfoCard({
    required this.texto,
  });

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE4E4E4)),
      ),
      child: Text(
        texto,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: Color(0xFF1F1F1F),
        ),
      ),
    );
  }
}

class _EstadoVacioCard extends StatelessWidget {
  const _EstadoVacioCard({
    required this.texto,
  });

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        texto,
        style: const TextStyle(
          fontSize: 14,
          color: Color(0xFF5B5B5B),
          height: 1.35,
        ),
      ),
    );
  }
}
