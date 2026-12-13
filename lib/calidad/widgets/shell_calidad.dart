// Marco de las pantallas de Calidad: en pantallas anchas (≥ 1100 px) muestra el menú
// lateral y la barra superior; en el teléfono deja la pantalla como siempre, a pantalla completa.
import 'package:flutter/material.dart';

import '../../core/marca/marca.dart';
import '../../core/remoto/sincronizador.dart';
import '../data/calidad_session.dart';
import 'ui_calidad.dart';

const double anchoEscritorio = 1100;

class EntradaMenuCalidad {
  const EntradaMenuCalidad(this.icono, this.titulo, this.ruta,
      {this.soloAdmin = false});
  final IconData icono;
  final String titulo;
  final String ruta;
  final bool soloAdmin;
}

const menuCalidad = [
  EntradaMenuCalidad(Icons.home_work_outlined, 'Proyectos', '/calidad_casas'),
  EntradaMenuCalidad(Icons.fact_check_outlined, 'Hojas de levantamiento',
      '/calidad_levantamientos'),
  EntradaMenuCalidad(
      Icons.payments_outlined, 'Avance y producción', '/calidad_produccion'),
  EntradaMenuCalidad(Icons.assignment_turned_in_outlined,
      'Entregas y manifiestos', '/calidad_entregas'),
  EntradaMenuCalidad(
      Icons.groups_2_outlined, 'Cuadrillas', '/calidad_cuadrillas'),
  EntradaMenuCalidad(Icons.insert_chart_outlined_rounded, 'Informes y reportes',
      '/calidad_informes'),
  EntradaMenuCalidad(Icons.supervisor_account_outlined, 'Supervisores',
      '/calidad_supervisores',
      soloAdmin: true),
];

class ShellCalidad extends StatelessWidget {
  const ShellCalidad(
      {super.key,
      required this.activo,
      required this.migas,
      required this.child,
      this.botonFlotante});

  /// Título de la entrada del menú que se marca.
  final String activo;
  final List<String> migas;
  final Widget child;
  final Widget? botonFlotante;

  @override
  Widget build(BuildContext context) {
    final ancho = MediaQuery.sizeOf(context).width >= anchoEscritorio;
    if (!ancho) {
      return Scaffold(
        backgroundColor: Marca.fondo,
        floatingActionButton: botonFlotante,
        appBar: AppBar(
          backgroundColor: Marca.navyProfundo,
          foregroundColor: Colors.white,
          elevation: 0,
          toolbarHeight: 48,
          titleSpacing: Navigator.canPop(context) ? 0 : 20,
          title: Text(migas.isEmpty ? 'Calidad' : migas.last,
              style: tc(15, c: Colors.white, w: FontWeight.w600)),
        ),
        body: child,
      );
    }
    return Scaffold(
      backgroundColor: Marca.fondo,
      floatingActionButton: botonFlotante,
      body: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _MenuLateral(activo: activo),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _BarraSuperior(migas: migas),
            Expanded(child: child),
          ]),
        ),
      ]),
    );
  }
}

class _MenuLateral extends StatelessWidget {
  const _MenuLateral({required this.activo});
  final String activo;

  void _ir(BuildContext context, String ruta, {bool reemplazar = true}) {
    if (ModalRoute.of(context)?.settings.name == ruta) return;
    reemplazar
        ? Navigator.pushReplacementNamed(context, ruta)
        : Navigator.pushNamedAndRemoveUntil(context, ruta, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final admin = CalidadSession.instance.esAdministrador;
    Widget modulo(IconData i, String t, VoidCallback alTocar,
            {bool abierto = false}) =>
        InkWell(
          onTap: alTocar,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
                color: abierto ? Marca.fondo : null,
                borderRadius: BorderRadius.circular(10)),
            child: Row(children: [
              Icon(i,
                  size: 20,
                  color: abierto ? Marca.navy : const Color(0xFF5B6075)),
              const SizedBox(width: 12),
              Expanded(
                  child: Text(t,
                      style: tc(14,
                          w: abierto ? FontWeight.w700 : FontWeight.w500,
                          c: abierto ? Marca.navy : const Color(0xFF3B4055)))),
              if (abierto)
                const Icon(Icons.expand_less_rounded,
                    size: 18, color: Marca.gris),
            ]),
          ),
        );

    return Container(
      width: 264,
      decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(right: BorderSide(color: Marca.linea))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          height: 72,
          padding: const EdgeInsets.symmetric(horizontal: 22),
          alignment: Alignment.centerLeft,
          child: Row(children: [
            const SimboloMarca(size: 30),
            const SizedBox(width: 10),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text.rich(TextSpan(children: [
                  TextSpan(
                      text: 'Document',
                      style: tc(17, w: FontWeight.w500, c: Marca.navy)),
                  TextSpan(
                      text: 'Manager',
                      style: tc(17, w: FontWeight.w800, c: Marca.navy)),
                ])),
              ),
            ),
          ]),
        ),
        const Divider(height: 1, color: Marca.linea),
        Expanded(
          child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 12),
              children: [
                modulo(Icons.home_outlined, 'Inicio',
                    () => _ir(context, '/home', reemplazar: false)),
                modulo(Icons.health_and_safety_outlined, 'Prevención',
                    () => _ir(context, '/prevencion', reemplazar: false)),
                modulo(Icons.badge_outlined, 'RR.HH.',
                    () => _ir(context, '/rrhh', reemplazar: false)),
                modulo(Icons.verified_outlined, 'Calidad',
                    () => _ir(context, '/calidad_panel'),
                    abierto: true),
                for (final e in menuCalidad)
                  if (!e.soloAdmin || admin)
                    InkWell(
                      key: ValueKey('menu-calidad-${e.ruta}'),
                      onTap: () => _ir(context, e.ruta),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        margin: const EdgeInsets.fromLTRB(24, 1, 12, 1),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 9),
                        decoration: BoxDecoration(
                          color: e.titulo == activo
                              ? Marca.naranja.withValues(alpha: .10)
                              : null,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(children: [
                          Icon(e.icono,
                              size: 18,
                              color: e.titulo == activo
                                  ? Marca.naranja
                                  : Marca.gris),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              e.titulo,
                              style: tc(13.5,
                                  w: e.titulo == activo
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  c: e.titulo == activo
                                      ? Marca.navy
                                      : textoSuaveUi),
                            ),
                          ),
                        ]),
                      ),
                    ),
              ]),
        ),
      ]),
    );
  }
}

class _BarraSuperior extends StatelessWidget {
  const _BarraSuperior({required this.migas});
  final List<String> migas;

  @override
  Widget build(BuildContext context) {
    final nombre = CalidadSession.instance.usuarioActivo?.nombre ?? 'Usuario';
    final iniciales = nombre
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .map((p) => p[0].toUpperCase())
        .take(2)
        .join();
    return Container(
      height: 56,
      color: Marca.navyProfundo,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Row(children: [
        if (Navigator.canPop(context)) ...[
          IconButton(
            tooltip: 'Volver',
            onPressed: () => Navigator.maybePop(context),
            icon: const Icon(Icons.arrow_back_rounded,
                color: Colors.white60, size: 18),
          ),
          const SizedBox(width: 4),
        ],
        Expanded(
          child: Row(children: [
            for (final (i, m) in migas.indexed) ...[
              if (i > 0)
                const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6),
                    child: Icon(Icons.chevron_right_rounded,
                        color: Colors.white38, size: 16)),
              Flexible(
                child: Text(m,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tc(13,
                        c: i == migas.length - 1
                            ? Colors.white
                            : Colors.white60,
                        w: i == migas.length - 1
                            ? FontWeight.w600
                            : FontWeight.w500)),
              ),
            ],
          ]),
        ),
        const SizedBox(width: 16),
        ListenableBuilder(
          listenable: Sincronizador.instance,
          builder: (context, _) {
            final s = Sincronizador.instance;
            final e = s.estado;
            final (color, texto) = !s.vinculado
                ? (Colors.white38, 'Solo en este equipo')
                : e.pendientes > 0
                    ? (Marca.naranja, '${e.pendientes} cambios por enviar')
                    : (
                        const Color(0xFF4CD08A),
                        e.ultimaSincronizacion == null
                            ? 'Sincronizado'
                            : 'Sincronizado ${_hace(e.ultimaSincronizacion!)}'
                      );
            return Row(children: [
              Container(
                  width: 8,
                  height: 8,
                  decoration:
                      BoxDecoration(color: color, shape: BoxShape.circle)),
              const SizedBox(width: 8),
              Text(texto, style: tc(12.5, c: Colors.white70)),
            ]);
          },
        ),
        const SizedBox(width: 22),
        CircleAvatar(
            radius: 15,
            backgroundColor: Marca.naranja,
            child: Text(iniciales,
                style: tc(11, w: FontWeight.w800, c: Colors.white))),
        const SizedBox(width: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 180),
          child: Text(nombre,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: tc(13, c: Colors.white, w: FontWeight.w600)),
        ),
      ]),
    );
  }

  static String _hace(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return 'recién';
    if (d.inMinutes < 60) return 'hace ${d.inMinutes} min';
    if (d.inHours < 24) return 'hace ${d.inHours} h';
    return 'hace ${d.inDays} d';
  }
}
