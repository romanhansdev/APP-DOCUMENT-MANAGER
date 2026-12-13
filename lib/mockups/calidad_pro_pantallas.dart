part of 'produccion_pro_mock.dart';

// =============================================================================================
// Marco de escritorio: menú lateral + cabecera navy. Solo pantallas anchas (≥ 1100 px).
// =============================================================================================

class ShellEscritorioMock extends StatelessWidget {
  const ShellEscritorioMock(
      {super.key,
      required this.activo,
      required this.migas,
      required this.child});

  final String activo;
  final List<String> migas;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Marca.fondo,
      body: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _MenuLateral(activo: activo),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _BarraSuperior(migas: migas),
            Expanded(child: SingleChildScrollView(child: child)),
          ]),
        ),
      ]),
    );
  }
}

class _MenuLateral extends StatelessWidget {
  const _MenuLateral({required this.activo});
  final String activo;

  static const _calidad = [
    (Icons.home_work_outlined, 'Proyectos'),
    (Icons.fact_check_outlined, 'Hojas de levantamiento'),
    (Icons.payments_outlined, 'Avance y producción'),
    (Icons.assignment_turned_in_outlined, 'Entregas y manifiestos'),
    (Icons.groups_2_outlined, 'Cuadrillas'),
    (Icons.insert_chart_outlined_rounded, 'Informes y reportes'),
    (Icons.supervisor_account_outlined, 'Supervisores'),
  ];

  @override
  Widget build(BuildContext context) {
    Widget modulo(IconData i, String t, {bool abierto = false}) => Container(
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
                    style: _t(14,
                        w: abierto ? FontWeight.w700 : FontWeight.w500,
                        c: abierto ? Marca.navy : const Color(0xFF3B4055)))),
            if (abierto)
              const Icon(Icons.expand_less_rounded,
                  size: 18, color: Marca.gris),
          ]),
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
            Text.rich(TextSpan(children: [
              TextSpan(
                  text: 'Document',
                  style: _t(17, w: FontWeight.w500, c: Marca.navy)),
              TextSpan(
                  text: 'Manager',
                  style: _t(17, w: FontWeight.w800, c: Marca.navy)),
            ])),
          ]),
        ),
        const Divider(height: 1, color: Marca.linea),
        const SizedBox(height: 12),
        modulo(Icons.home_outlined, 'Inicio'),
        modulo(Icons.health_and_safety_outlined, 'Prevención'),
        modulo(Icons.badge_outlined, 'RR.HH.'),
        modulo(Icons.verified_outlined, 'Calidad', abierto: true),
        for (final (i, t) in _calidad)
          Container(
            margin: const EdgeInsets.fromLTRB(24, 1, 12, 1),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: t == activo ? Marca.naranja.withValues(alpha: .10) : null,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(children: [
              Icon(i,
                  size: 18, color: t == activo ? Marca.naranja : Marca.gris),
              const SizedBox(width: 12),
              Expanded(
                  child: Text(t,
                      style: _t(13.5,
                          w: t == activo ? FontWeight.w700 : FontWeight.w500,
                          c: t == activo
                              ? Marca.navy
                              : const Color(0xFF4A4F63)))),
            ]),
          ),
        const Spacer(),
        Container(
          margin: const EdgeInsets.all(14),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: Marca.fondo, borderRadius: BorderRadius.circular(12)),
          child: Row(children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                  color: Marca.navy, borderRadius: BorderRadius.circular(9)),
              child: const Icon(Icons.apartment_rounded,
                  color: Colors.white, size: 19),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('OBRA ACTIVA',
                        style:
                            _t(10, w: FontWeight.w700, c: Marca.gris, ls: .6)),
                    Text('Edificio Los Aromos',
                        style: _t(13, w: FontWeight.w700)),
                  ]),
            ),
            const Icon(Icons.unfold_more_rounded, size: 18, color: Marca.gris),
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
    return Container(
      height: 56,
      color: Marca.navyProfundo,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Row(children: [
        const Icon(Icons.arrow_back_rounded, color: Colors.white60, size: 18),
        const SizedBox(width: 14),
        for (final (i, m) in migas.indexed) ...[
          if (i > 0)
            const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6),
                child: Icon(Icons.chevron_right_rounded,
                    color: Colors.white38, size: 16)),
          Text(m,
              style: _t(13,
                  c: i == migas.length - 1 ? Colors.white : Colors.white60,
                  w: i == migas.length - 1
                      ? FontWeight.w600
                      : FontWeight.w500)),
        ],
        const Spacer(),
        const _Sincronizado(),
        const SizedBox(width: 22),
        Stack(clipBehavior: Clip.none, children: [
          const Icon(Icons.notifications_none_rounded,
              color: Colors.white70, size: 22),
          Positioned(
              right: 0,
              top: 0,
              child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                      color: Marca.naranja, shape: BoxShape.circle))),
        ]),
        const SizedBox(width: 18),
        CircleAvatar(
            radius: 15,
            backgroundColor: Marca.naranja,
            child:
                Text('HR', style: _t(11, w: FontWeight.w800, c: Colors.white))),
        const SizedBox(width: 8),
        Text('Hans Román', style: _t(13, c: Colors.white, w: FontWeight.w600)),
        const Icon(Icons.expand_more_rounded, color: Colors.white60, size: 18),
      ]),
    );
  }
}

/// Franja navy con título y acciones; el contenido de abajo puede montarse encima (KPIs).
class _CabeceraPagina extends StatelessWidget {
  const _CabeceraPagina(
      {required this.titulo,
      required this.subtitulo,
      this.acciones = const [],
      this.icono,
      this.estado,
      this.solape = true});
  final String titulo, subtitulo;
  final List<Widget> acciones;
  final IconData? icono;
  final Widget? estado;
  final bool solape;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Marca.navy,
      padding: EdgeInsets.fromLTRB(32, 26, 32, solape ? 64 : 26),
      child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        if (icono != null) ...[
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white24)),
            child: Icon(icono, color: Marca.naranja, size: 26),
          ),
          const SizedBox(width: 16),
        ],
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Flexible(
                  child: Text(titulo,
                      style: _t(26,
                          w: FontWeight.w700, c: Colors.white, ls: -.4))),
              if (estado != null) ...[const SizedBox(width: 14), estado!],
            ]),
            const SizedBox(height: 6),
            Text(subtitulo,
                style: _t(14, c: Colors.white70, w: FontWeight.w400)),
          ]),
        ),
        for (final (i, a) in acciones.indexed) ...[
          if (i > 0) const SizedBox(width: 10),
          a
        ],
      ]),
    );
  }
}

Widget _botonClaro(String t, IconData i) => OutlinedButton.icon(
      onPressed: () {},
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        side: const BorderSide(color: Colors.white24),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      icon: Icon(i, size: 18),
      label: Text(t),
    );

Widget _botonNaranja(String t, IconData i) => FilledButton.icon(
      onPressed: () {},
      style: FilledButton.styleFrom(
        backgroundColor: Marca.naranja,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      icon: Icon(i, size: 20),
      label: Text(t, style: const TextStyle(fontWeight: FontWeight.w700)),
    );

Widget _botonBorde(String t, IconData i, {Color c = Marca.navy}) =>
    OutlinedButton.icon(
      onPressed: () {},
      style: OutlinedButton.styleFrom(
        foregroundColor: c,
        side: BorderSide(
            color: c == Marca.navy ? Marca.linea : c.withValues(alpha: .4)),
        backgroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      icon: Icon(i, size: 18),
      label: Text(t, style: const TextStyle(fontWeight: FontWeight.w600)),
    );

/// Tarjeta blanca con título de sección.
class _Seccion extends StatelessWidget {
  const _Seccion(
      {required this.titulo,
      required this.child,
      this.icono,
      this.accion,
      this.relleno = const EdgeInsets.fromLTRB(20, 0, 20, 20)});
  final String titulo;
  final IconData? icono;
  final Widget? accion;
  final Widget child;
  final EdgeInsets relleno;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Marca.linea)),
        clipBehavior: Clip.antiAlias,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 16, 14),
            child: Row(children: [
              if (icono != null) ...[
                Icon(icono, size: 19, color: Marca.naranja),
                const SizedBox(width: 10)
              ],
              Expanded(
                  child: Text(titulo, style: _t(15.5, w: FontWeight.w700))),
              if (accion != null) accion!,
            ]),
          ),
          Padding(padding: relleno, child: child),
        ]),
      );
}

// =============================================================================================
// 1. Avance y producción, pantalla completa
// =============================================================================================

class ProduccionPantallaCompleta extends StatelessWidget {
  const ProduccionPantallaCompleta({super.key});

  @override
  Widget build(BuildContext context) {
    return ShellEscritorioMock(
      activo: 'Avance y producción',
      migas: const ['Calidad', 'Avance y producción'],
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const _CabeceraPagina(
          titulo: 'Avance y producción',
          subtitulo:
              'Partidas, extras y entregas de mano de obra para revisar y pagar.',
          acciones: [_Periodo(), _AccionesProduccion()],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(32, 0, 32, 32),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Transform.translate(
                offset: const Offset(0, -36), child: const _Indicadores()),
            const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: _TablaRegistros()),
              SizedBox(width: 20),
              SizedBox(width: 300, child: _PanelLateral()),
            ]),
          ]),
        ),
      ]),
    );
  }
}

class _AccionesProduccion extends StatelessWidget {
  const _AccionesProduccion();
  @override
  Widget build(BuildContext context) => Row(children: [
        _botonClaro('Exportar', Icons.file_download_outlined),
        const SizedBox(width: 10),
        _botonNaranja('Nuevo registro', Icons.add_rounded),
      ]);
}

// =============================================================================================
// 2. Entrega de partida
// =============================================================================================

class EntregaPartidaMock extends StatelessWidget {
  const EntregaPartidaMock({super.key});

  @override
  Widget build(BuildContext context) {
    return ShellEscritorioMock(
      activo: 'Entregas y manifiestos',
      migas: const [
        'Calidad',
        'Entregas y manifiestos',
        'C-201 · Pulido general'
      ],
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _CabeceraPagina(
          icono: Icons.assignment_turned_in_outlined,
          titulo: 'Entrega de partida C-201',
          subtitulo: 'Evidencias y manifiesto firmado de la partida ejecutada.',
          solape: false,
          estado: _etiqueta('Entregado · por aprobar', _verde,
              icono: Icons.check_circle_rounded, solida: true),
          acciones: [
            _botonClaro('Rechazar', Icons.undo_rounded),
            _botonNaranja('Aprobar entrega', Icons.verified_rounded),
          ],
        ),
        Padding(
          padding: const EdgeInsets.all(28),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              width: 380,
              child: Column(children: [
                _Seccion(
                  titulo: 'Información de la partida',
                  icono: Icons.layers_outlined,
                  relleno: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Column(children: [
                    _dato(Icons.apartment_rounded, 'Torre', 'Torre C'),
                    _dato(Icons.door_front_door_outlined, 'Departamento',
                        'C-201'),
                    _dato(Icons.format_paint_outlined, 'Partida',
                        'Pulido general'),
                    _datoW(
                        Icons.person_outline_rounded,
                        'Responsable',
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          _avatar('Juan Pérez', r: 12),
                          const SizedBox(width: 8),
                          Text('Juan Pérez', style: _t(14, w: FontWeight.w600))
                        ])),
                    _datoW(
                        Icons.payments_outlined,
                        'Monto',
                        Text(clpMock(20000),
                            style: _t(16, w: FontWeight.w800, num: true))),
                    _datoW(Icons.sell_outlined, 'Tipo', _tipo(false)),
                    _dato(Icons.event_outlined, 'Ejecución', '10-12-2026'),
                    _dato(
                        Icons.event_available_outlined, 'Entrega', '11-12-2026',
                        ultimo: true),
                  ]),
                ),
                const SizedBox(height: 18),
                _Seccion(
                  titulo: 'Progreso y aprobación',
                  icono: Icons.timeline_rounded,
                  child: Column(children: [
                    _hito('Registrado', '10-12 09:15 · Hans Román', 2),
                    _hito('En ejecución', '10-12 10:20 · Juan Pérez', 2),
                    _hito('Entregado con foto y manifiesto',
                        '11-12 16:40 · Juan Pérez', 1),
                    _hito('Aprobación',
                        'Pendiente del administrador de Calidad', 0,
                        ultimo: true),
                  ]),
                ),
              ]),
            ),
            const SizedBox(width: 22),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Seccion(
                      titulo: 'Evidencias de la entrega',
                      icono: Icons.photo_library_outlined,
                      accion: Text('2 archivos · huella SHA-256 verificada',
                          style: _t(12, c: Marca.gris)),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Row(children: [
                              Expanded(
                                  child: _Evidencia(
                                      titulo: 'Fotografía de entrega',
                                      pie: 'Trabajo terminado · 11-12 16:35',
                                      pintor: _Pieza())),
                              SizedBox(width: 16),
                              Expanded(
                                  child: _Evidencia(
                                      titulo: 'Manifiesto firmado',
                                      pie: 'Recepción conforme · 11-12 16:40',
                                      pintor: _Manifiesto())),
                            ]),
                            const SizedBox(height: 16),
                            Row(children: [
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: () {},
                                  style: FilledButton.styleFrom(
                                    backgroundColor: Marca.navy,
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 17),
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(10)),
                                  ),
                                  icon: const Icon(
                                      Icons.picture_as_pdf_outlined,
                                      size: 19),
                                  label: const Text('Descargar comprobante PDF',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w700)),
                                ),
                              ),
                              const SizedBox(width: 10),
                              _botonBorde('Reemplazar manifiesto',
                                  Icons.photo_camera_outlined),
                              const SizedBox(width: 10),
                              _botonBorde('Imprimir', Icons.print_outlined),
                            ]),
                          ]),
                    ),
                    const SizedBox(height: 18),
                    _Seccion(
                      titulo: 'Observaciones',
                      icono: Icons.chat_bubble_outline_rounded,
                      accion: Text('Editar',
                          style: _t(13, w: FontWeight.w700, c: Marca.naranja)),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                            color: _fondoTabla,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Marca.linea)),
                        child: Text(
                            'Partida ejecutada y entregada conforme. Superficie pulida sin observaciones.',
                            style: _t(14, w: FontWeight.w400)),
                      ),
                    ),
                  ]),
            ),
          ]),
        ),
      ]),
    );
  }

  static Widget _dato(IconData i, String k, String v, {bool ultimo = false}) =>
      _datoW(i, k, Text(v, style: _t(14, w: FontWeight.w600)), ultimo: ultimo);

  static Widget _datoW(IconData i, String k, Widget v, {bool ultimo = false}) =>
      Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
            border: ultimo
                ? null
                : const Border(bottom: BorderSide(color: Marca.linea))),
        child: Row(children: [
          Icon(i, size: 18, color: Marca.gris),
          const SizedBox(width: 12),
          SizedBox(
              width: 110,
              child: Text(k, style: _t(13.5, c: const Color(0xFF5B6075)))),
          Expanded(child: Align(alignment: Alignment.centerLeft, child: v)),
        ]),
      );

  /// estado: 2 hecho, 1 actual, 0 pendiente.
  static Widget _hito(String t, String d, int estado, {bool ultimo = false}) {
    final c = estado == 0 ? Marca.linea : _verde;
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Column(children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: estado == 0 ? Colors.white : c,
              shape: BoxShape.circle,
              border: Border.all(
                  color: estado == 0 ? Marca.gris.withValues(alpha: .5) : c,
                  width: 2),
            ),
            child: estado == 0
                ? null
                : const Icon(Icons.check_rounded,
                    size: 15, color: Colors.white),
          ),
          if (!ultimo)
            Expanded(
                child: Container(
                    width: 2,
                    color: estado == 2
                        ? _verde.withValues(alpha: .5)
                        : Marca.linea)),
        ]),
        const SizedBox(width: 14),
        Expanded(
          child: Container(
            margin: EdgeInsets.only(bottom: ultimo ? 0 : 14),
            padding: estado == 1
                ? const EdgeInsets.fromLTRB(12, 8, 12, 8)
                : const EdgeInsets.only(top: 2),
            decoration: estado == 1
                ? BoxDecoration(
                    color: _verde.withValues(alpha: .08),
                    borderRadius: BorderRadius.circular(8))
                : null,
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t,
                  style: _t(14,
                      w: FontWeight.w700,
                      c: estado == 0 ? const Color(0xFF5B6075) : Marca.tinta)),
              const SizedBox(height: 2),
              Text(d,
                  style: _t(12.5,
                      c: estado == 0 ? Marca.naranja : Marca.gris,
                      w: estado == 0 ? FontWeight.w600 : FontWeight.w500)),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _Evidencia extends StatelessWidget {
  const _Evidencia(
      {required this.titulo, required this.pie, required this.pintor});
  final String titulo, pie;
  final CustomPainter pintor;

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(titulo, style: _t(14, w: FontWeight.w700)),
        const SizedBox(height: 10),
        AspectRatio(
          aspectRatio: 4 / 3,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Stack(fit: StackFit.expand, children: [
              CustomPaint(painter: pintor),
              Positioned(
                right: 10,
                top: 10,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: .45),
                      borderRadius: BorderRadius.circular(8)),
                  child: const Icon(Icons.open_in_full_rounded,
                      size: 16, color: Colors.white),
                ),
              ),
              Positioned(
                left: 10,
                bottom: 10,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                      color: Marca.navyProfundo.withValues(alpha: .85),
                      borderRadius: BorderRadius.circular(8)),
                  child: Row(children: [
                    const Icon(Icons.schedule_rounded,
                        size: 13, color: Colors.white70),
                    const SizedBox(width: 6),
                    Text(pie,
                        style: _t(12, c: Colors.white, w: FontWeight.w600)),
                  ]),
                ),
              ),
            ]),
          ),
        ),
      ]);
}

/// Foto simulada: recinto terminado (muro, piso y ventana).
class _Pieza extends CustomPainter {
  const _Pieza();
  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = const Color(0xFFE9E6E1));
    final piso = Path()
      ..moveTo(0, s.height * .78)
      ..lineTo(s.width, s.height * .70)
      ..lineTo(s.width, s.height)
      ..lineTo(0, s.height)
      ..close();
    c.drawPath(piso, Paint()..color = const Color(0xFFB9A58C));
    c.drawRect(
        Rect.fromLTWH(
            s.width * .62, s.height * .18, s.width * .26, s.height * .46),
        Paint()..color = const Color(0xFFCFE0EE));
    final marco = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5;
    c.drawRect(
        Rect.fromLTWH(
            s.width * .62, s.height * .18, s.width * .26, s.height * .46),
        marco);
    c.drawLine(Offset(s.width * .75, s.height * .18),
        Offset(s.width * .75, s.height * .64), marco);
    c.drawRect(Rect.fromLTWH(0, 0, s.width * .12, s.height),
        Paint()..color = Colors.black.withValues(alpha: .05));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Foto simulada: manifiesto de entrega firmado sobre portapapeles.
class _Manifiesto extends CustomPainter {
  const _Manifiesto();
  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = const Color(0xFFB98B5E));
    final hoja = Rect.fromLTWH(
        s.width * .12, s.height * .10, s.width * .76, s.height * .92);
    c.drawRect(hoja.shift(const Offset(3, 4)),
        Paint()..color = Colors.black.withValues(alpha: .18));
    c.drawRect(hoja, Paint()..color = const Color(0xFFFBFAF7));
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(
                s.width * .38, s.height * .04, s.width * .24, s.height * .09),
            const Radius.circular(4)),
        Paint()..color = const Color(0xFF9AA0AA));
    final tp = TextPainter(
      text: const TextSpan(
          text: 'MANIFIESTO DE ENTREGA',
          style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: Marca.navy,
              letterSpacing: .5)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, Offset(hoja.left + 16, hoja.top + 18));
    final linea = Paint()
      ..color = const Color(0xFFD5D8E0)
      ..strokeWidth = 1;
    for (var i = 0; i < 5; i++) {
      final y = hoja.top + 48 + i * 20.0;
      c.drawLine(Offset(hoja.left + 16, y), Offset(hoja.right - 16, y), linea);
      c.drawLine(
          Offset(hoja.left + 16, y - 7),
          Offset(hoja.left + 60, y - 7),
          Paint()
            ..color = const Color(0xFF9AA0AA)
            ..strokeWidth = 3);
      c.drawLine(
          Offset(hoja.left + 90, y - 7),
          Offset(hoja.left + 90 + 40 + (i * 17 % 50), y - 7),
          Paint()
            ..color = const Color(0xFF2B4C9B)
            ..strokeWidth = 2);
    }
    final firma = Path()
      ..moveTo(hoja.left + hoja.width * .45, hoja.bottom - 40);
    firma.cubicTo(
        hoja.left + hoja.width * .52,
        hoja.bottom - 80,
        hoja.left + hoja.width * .58,
        hoja.bottom - 10,
        hoja.left + hoja.width * .64,
        hoja.bottom - 50);
    firma.cubicTo(
        hoja.left + hoja.width * .70,
        hoja.bottom - 75,
        hoja.left + hoja.width * .72,
        hoja.bottom - 30,
        hoja.left + hoja.width * .86,
        hoja.bottom - 48);
    c.drawPath(
        firma,
        Paint()
          ..color = const Color(0xFF2B4C9B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
    c.drawLine(Offset(hoja.left + hoja.width * .42, hoja.bottom - 30),
        Offset(hoja.right - 16, hoja.bottom - 30), linea);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// =============================================================================================
// 3. Control de cuadrillas
// =============================================================================================

class CuadrillasMock extends StatelessWidget {
  const CuadrillasMock({super.key});

  @override
  Widget build(BuildContext context) {
    return ShellEscritorioMock(
      activo: 'Cuadrillas',
      migas: const ['Calidad', 'Cuadrillas'],
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _CabeceraPagina(
          titulo: 'Control de cuadrillas',
          subtitulo:
              'Equipos, trabajadores, partidas asignadas y reparto del monto.',
          acciones: [
            const _SelectorOscuro(
                icono: Icons.calendar_month_outlined, texto: 'Diciembre 2026'),
            const _SelectorOscuro(
                icono: Icons.domain_rounded, texto: 'Todas las torres'),
            _botonNaranja('Nueva cuadrilla', Icons.group_add_outlined),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(32, 0, 32, 32),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Transform.translate(
              offset: const Offset(0, -36),
              child: Row(children: [
                Expanded(
                    child: _Kpi(
                        titulo: 'Trabajadores activos',
                        valor: '8',
                        pie: Text('en 2 cuadrillas',
                            style: _t(12.5, c: Marca.gris)))),
                const SizedBox(width: 16),
                Expanded(
                    child: _Kpi(
                        titulo: 'Producción acumulada',
                        valor: clpMock(540000),
                        pie: Text('Diciembre 2026',
                            style: _t(12.5, c: Marca.gris)))),
                const SizedBox(width: 16),
                Expanded(
                    child: _Kpi(
                        titulo: 'Partidas asignadas',
                        valor: '6',
                        pie: Text('4 entregadas · 1 en ejecución · 1 pendiente',
                            style: _t(12.5, c: Marca.gris)))),
                const SizedBox(width: 16),
                const Expanded(
                  child: _Kpi(
                    titulo: 'Avance general',
                    valor: '72%',
                    derecha: SizedBox(
                        width: 44,
                        height: 44,
                        child: CircularProgressIndicator(
                            value: .72,
                            strokeWidth: 6,
                            backgroundColor: Marca.linea,
                            color: _verde)),
                    pie: _BarraProporcion(
                        fraccion: .72, color: _verde, texto: '4 de 6 partidas'),
                  ),
                ),
              ]),
            ),
            const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(children: [
                  _Cuadrilla(
                    nombre: 'Equipo 01 · Los Selmer',
                    detalle: '2 trabajadores · 4 partidas',
                    total: 300000,
                    abierta: true,
                    miembros: [
                      (
                        'Selmer López',
                        140000,
                        [
                          ('C-201', 'Pulido general', 2, 20000, false),
                          ('C-202', 'Terminación completa', 1, 120000, false)
                        ]
                      ),
                      (
                        'Selmer Rojas',
                        160000,
                        [
                          ('C-203', 'Terminación completa', 1, 120000, true),
                          ('C-204', 'Repaso de muros', 2, 40000, false)
                        ]
                      ),
                    ],
                  ),
                  SizedBox(height: 14),
                  _Cuadrilla(
                      nombre: 'Equipo 02 · Terminaciones',
                      detalle: '2 trabajadores · 2 partidas',
                      total: 240000,
                      abierta: false,
                      miembros: []),
                ]),
              ),
              SizedBox(width: 20),
              SizedBox(width: 400, child: _DetallePartida()),
            ]),
          ]),
        ),
      ]),
    );
  }
}

class _Cuadrilla extends StatelessWidget {
  const _Cuadrilla(
      {required this.nombre,
      required this.detalle,
      required this.total,
      required this.abierta,
      required this.miembros});
  final String nombre, detalle;
  final int total;
  final bool abierta;
  final List<(String, int, List<(String, String, int, int, bool)>)> miembros;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Marca.linea)),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
          decoration: BoxDecoration(
              border: Border(
                  left: BorderSide(
                      color: abierta ? Marca.naranja : Colors.transparent,
                      width: 3))),
          child: Row(children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                  color: Marca.navy.withValues(alpha: .07),
                  borderRadius: BorderRadius.circular(11)),
              child: const Icon(Icons.groups_2_outlined,
                  color: Marca.navy, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(nombre, style: _t(16, w: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(detalle, style: _t(12.5, c: Marca.gris)),
                  ]),
            ),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('PRODUCCIÓN DEL EQUIPO',
                  style: _t(10, w: FontWeight.w700, c: Marca.gris, ls: .6)),
              Text(clpMock(total),
                  style: _t(19, w: FontWeight.w800, c: Marca.navy, num: true)),
            ]),
            const SizedBox(width: 14),
            Icon(
                abierta ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                color: Marca.gris),
          ]),
        ),
        if (abierta)
          for (final (nombre, totalT, partidas) in miembros) ...[
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
              decoration: const BoxDecoration(
                  color: _fondoTabla,
                  border: Border(top: BorderSide(color: Marca.linea))),
              child: Row(children: [
                _avatar(nombre, r: 15),
                const SizedBox(width: 10),
                Text(nombre, style: _t(14, w: FontWeight.w700)),
                const SizedBox(width: 8),
                Text('· ${partidas.length} partidas',
                    style: _t(12.5, c: Marca.gris)),
                const Spacer(),
                Text('Total trabajador ', style: _t(12.5, c: Marca.gris)),
                Text(clpMock(totalT),
                    style: _t(14.5, w: FontWeight.w800, num: true)),
              ]),
            ),
            for (final (depto, partida, entrega, monto, sel) in partidas)
              Container(
                padding: const EdgeInsets.fromLTRB(20, 11, 20, 11),
                decoration: BoxDecoration(
                  color:
                      sel ? Marca.naranja.withValues(alpha: .05) : Colors.white,
                  border: const Border(top: BorderSide(color: Marca.linea)),
                ),
                child: Row(children: [
                  const SizedBox(width: 40),
                  SizedBox(
                      width: 70,
                      child: Text(depto, style: _t(13.5, w: FontWeight.w700))),
                  Expanded(child: Text(partida, style: _t(13.5))),
                  SizedBox(width: 150, child: _pasos(entrega, compacto: true)),
                  SizedBox(
                      width: 100,
                      child: Text(clpMock(monto),
                          textAlign: TextAlign.right,
                          style: _t(14, w: FontWeight.w700, num: true))),
                  const SizedBox(width: 16),
                  const Icon(Icons.photo_outlined, size: 18, color: Marca.gris),
                  const SizedBox(width: 10),
                  const Icon(Icons.description_outlined,
                      size: 18, color: Marca.gris),
                  const SizedBox(width: 10),
                  Icon(Icons.chevron_right_rounded,
                      size: 20, color: sel ? Marca.naranja : Marca.gris),
                ]),
              ),
          ],
      ]),
    );
  }
}

class _DetallePartida extends StatelessWidget {
  const _DetallePartida();

  @override
  Widget build(BuildContext context) {
    Widget fila(String k, Widget v) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(children: [
            SizedBox(width: 120, child: Text(k, style: _t(13, c: Marca.gris))),
            Expanded(child: v)
          ]),
        );
    Widget reparto(String n, int pct, int monto) => Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: Marca.linea))),
          child: Row(children: [
            _avatar(n, r: 13),
            const SizedBox(width: 10),
            Expanded(child: Text(n, style: _t(13.5, w: FontWeight.w600))),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                  border: Border.all(color: Marca.linea),
                  borderRadius: BorderRadius.circular(8)),
              child: Row(children: [
                Text('$pct %', style: _t(13, w: FontWeight.w700, num: true)),
                const Icon(Icons.expand_more_rounded,
                    size: 16, color: Marca.gris)
              ]),
            ),
            SizedBox(
                width: 90,
                child: Text(clpMock(monto),
                    textAlign: TextAlign.right,
                    style: _t(14, w: FontWeight.w700, num: true))),
          ]),
        );

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Marca.linea),
        boxShadow: [
          BoxShadow(
              color: Marca.navy.withValues(alpha: .06),
              blurRadius: 20,
              offset: const Offset(0, 6))
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Text('Partida C-203', style: _t(17, w: FontWeight.w800)),
          const SizedBox(width: 10),
          _etiqueta('En ejecución', _azul),
          const Spacer(),
          const Icon(Icons.close_rounded, color: Marca.gris, size: 20),
        ]),
        const SizedBox(height: 12),
        fila('Partida',
            Text('Terminación completa', style: _t(13.5, w: FontWeight.w600))),
        fila('Ubicación',
            Text('Torre C · Piso 2', style: _t(13.5, w: FontWeight.w600))),
        fila(
            'Monto total',
            Text(clpMock(120000),
                style: _t(15, w: FontWeight.w800, num: true))),
        const SizedBox(height: 14),
        Row(children: [
          Text('Reparto del monto', style: _t(14.5, w: FontWeight.w700)),
          const Spacer(),
          const Icon(Icons.person_add_alt_outlined,
              size: 16, color: Marca.naranja),
          const SizedBox(width: 4),
          Text('Asignar', style: _t(13, w: FontWeight.w700, c: Marca.naranja)),
        ]),
        const SizedBox(height: 8),
        reparto('Selmer López', 50, 60000),
        reparto('Selmer Rojas', 50, 60000),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: _verde.withValues(alpha: .07),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _verde.withValues(alpha: .25))),
          child: Row(children: [
            const Icon(Icons.check_circle_rounded, color: _verde, size: 18),
            const SizedBox(width: 8),
            Expanded(
                child: Text('100% asignado',
                    style: _t(13, w: FontWeight.w700, c: _verde))),
            Text('Por asignar ', style: _t(12.5, c: Marca.gris)),
            Text(clpMock(0), style: _t(13, w: FontWeight.w700, num: true)),
          ]),
        ),
        const SizedBox(height: 18),
        Text('Evidencias', style: _t(14.5, w: FontWeight.w700)),
        const SizedBox(height: 10),
        Row(children: [
          for (final (i, (p, t)) in const [
            (_Pieza(), 'Avance'),
            (_Pieza(), 'Terminado'),
            (_Manifiesto(), 'Manifiesto')
          ].indexed) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AspectRatio(
                        aspectRatio: 1,
                        child: ClipRRect(
                            borderRadius: BorderRadius.circular(9),
                            child: CustomPaint(painter: p))),
                    const SizedBox(height: 5),
                    Text(t, style: _t(12, c: Marca.gris)),
                  ]),
            ),
          ],
        ]),
        const SizedBox(height: 18),
        FilledButton.icon(
          onPressed: () {},
          style: FilledButton.styleFrom(
            backgroundColor: _verde,
            padding: const EdgeInsets.symmetric(vertical: 15),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          icon: const Icon(Icons.task_alt_rounded, size: 19),
          label: const Text('Marcar como entregada',
              style: TextStyle(fontWeight: FontWeight.w700)),
        ),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
              child: _botonBorde(
                  'PDF de la partida', Icons.picture_as_pdf_outlined)),
        ]),
      ]),
    );
  }
}

// =============================================================================================
// 4. Informes y reportes
// =============================================================================================

class InformesMock extends StatelessWidget {
  const InformesMock({super.key});

  @override
  Widget build(BuildContext context) {
    return ShellEscritorioMock(
      activo: 'Informes y reportes',
      migas: const ['Calidad', 'Informes y reportes'],
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const _CabeceraPagina(
          icono: Icons.insert_chart_outlined_rounded,
          titulo: 'Informes y reportes',
          subtitulo:
              'Reportes de avance, producción, calidad y entregas, listos para enviar o imprimir.',
          solape: false,
        ),
        Padding(
          padding: const EdgeInsets.all(28),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SizedBox(width: 330, child: _ConfigReporte()),
            const SizedBox(width: 22),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                    color: const Color(0xFFE6E8EF),
                    borderRadius: BorderRadius.circular(14)),
                child: Column(children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(18, 12, 14, 12),
                    decoration: const BoxDecoration(
                        color: Colors.white,
                        border: Border(bottom: BorderSide(color: Marca.linea)),
                        borderRadius:
                            BorderRadius.vertical(top: Radius.circular(14))),
                    child: Row(children: [
                      const Icon(Icons.visibility_outlined,
                          size: 18, color: Marca.gris),
                      const SizedBox(width: 8),
                      Text('Vista previa', style: _t(14, w: FontWeight.w700)),
                      const Spacer(),
                      const Icon(Icons.chevron_left_rounded, color: Marca.gris),
                      Text('  1 / 4  ', style: _t(13, w: FontWeight.w600)),
                      const Icon(Icons.chevron_right_rounded,
                          color: Marca.gris),
                      const SizedBox(width: 18),
                      const Icon(Icons.remove_rounded,
                          size: 18, color: Marca.gris),
                      Text('  100%  ', style: _t(13, w: FontWeight.w600)),
                      const Icon(Icons.add_rounded,
                          size: 18, color: Marca.gris),
                      const SizedBox(width: 18),
                      const Icon(Icons.print_outlined,
                          size: 19, color: Marca.gris),
                    ]),
                  ),
                  const Padding(
                      padding: EdgeInsets.all(24), child: _HojaReporte()),
                ]),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _ConfigReporte extends StatelessWidget {
  const _ConfigReporte();

  @override
  Widget build(BuildContext context) {
    const tipos = [
      'Resumen general de obra',
      'Avance por torre',
      'Avance por departamento',
      'Producción por trabajador',
      'Producción por cuadrilla',
      'Entregas y manifiestos',
      'Observaciones de calidad',
      'Trabajos extras',
    ];
    Widget campo(String k, String v) => Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(k, style: _t(12, c: Marca.gris, w: FontWeight.w600)),
            const SizedBox(height: 5),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                  border: Border.all(color: Marca.linea),
                  borderRadius: BorderRadius.circular(8)),
              child: Row(children: [
                Expanded(child: Text(v, style: _t(13.5))),
                const Icon(Icons.expand_more_rounded,
                    size: 18, color: Marca.gris)
              ]),
            ),
          ]),
        );
    Widget interruptor(String t) => Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(children: [
            Expanded(child: Text(t, style: _t(13.5))),
            Switch(
                value: true,
                onChanged: (_) {},
                activeTrackColor: Marca.naranja),
          ]),
        );

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _Seccion(
        titulo: 'Tipo de reporte',
        icono: Icons.description_outlined,
        relleno: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: Column(children: [
          for (final (i, t) in tipos.indexed)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
              decoration: BoxDecoration(
                  color: i == 0 ? Marca.naranja.withValues(alpha: .08) : null,
                  borderRadius: BorderRadius.circular(8)),
              child: Row(children: [
                Icon(
                    i == 0
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    size: 19,
                    color: i == 0 ? Marca.naranja : Marca.gris),
                const SizedBox(width: 10),
                Text(t,
                    style: _t(13.5,
                        w: i == 0 ? FontWeight.w700 : FontWeight.w500)),
              ]),
            ),
        ]),
      ),
      const SizedBox(height: 16),
      _Seccion(
        titulo: 'Filtros',
        icono: Icons.tune_rounded,
        child: Column(children: [
          Row(children: [
            campo('Torre', 'Todas'),
            const SizedBox(width: 10),
            campo('Departamento', 'Todos')
          ]),
          const SizedBox(height: 12),
          Row(children: [
            campo('Trabajador', 'Todos'),
            const SizedBox(width: 10),
            campo('Cuadrilla', 'Todas')
          ]),
          const SizedBox(height: 12),
          Row(children: [
            campo('Desde', '01-12-2026'),
            const SizedBox(width: 10),
            campo('Hasta', '31-12-2026')
          ]),
          const SizedBox(height: 6),
          interruptor('Incluir fotos de evidencia'),
          interruptor('Incluir manifiestos firmados'),
        ]),
      ),
      const SizedBox(height: 16),
      FilledButton.icon(
        onPressed: () {},
        style: FilledButton.styleFrom(
          backgroundColor: Marca.naranja,
          padding: const EdgeInsets.symmetric(vertical: 17),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        icon: const Icon(Icons.picture_as_pdf_outlined),
        label: const Text('Generar y descargar PDF',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
      ),
      const SizedBox(height: 10),
      _botonBorde('Exportar a Excel', Icons.table_view_outlined, c: _verde),
    ]);
  }
}

class _HojaReporte extends StatelessWidget {
  const _HojaReporte();

  @override
  Widget build(BuildContext context) {
    Widget caja(String t, Widget hijo) => Container(
          decoration: BoxDecoration(
              border: Border.all(color: Marca.linea),
              borderRadius: BorderRadius.circular(8)),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: const BoxDecoration(
                  color: Marca.navy,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(7))),
              child: Text(t.toUpperCase(),
                  style: _t(10.5, w: FontWeight.w800, c: Colors.white, ls: .6)),
            ),
            Padding(padding: const EdgeInsets.all(10), child: hijo),
          ]),
        );
    Widget kpi(String k, String v) => Expanded(
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: _fondoTabla, borderRadius: BorderRadius.circular(6)),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(k, style: _t(10, c: Marca.gris, w: FontWeight.w600)),
              const SizedBox(height: 3),
              Text(v, style: _t(16, w: FontWeight.w800, num: true)),
            ]),
          ),
        );
    TableRow filaT(List<String> c,
            {bool enc = false,
            bool total = false,
            double? avance,
            Set<int> der = const {1, 2, 4}}) =>
        TableRow(
          decoration: BoxDecoration(
              color: enc
                  ? _fondoTabla
                  : (total ? Marca.navy.withValues(alpha: .05) : null),
              border: const Border(bottom: BorderSide(color: Marca.linea))),
          children: [
            for (final (i, x) in c.indexed)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                child: i == 3 && avance != null
                    ? Row(children: [
                        SizedBox(
                            width: 30,
                            child: Text(x,
                                style: _t(11, w: FontWeight.w600, num: true))),
                        Expanded(
                            child: ClipRRect(
                                borderRadius: BorderRadius.circular(2),
                                child: LinearProgressIndicator(
                                    value: avance,
                                    minHeight: 5,
                                    backgroundColor: Marca.linea,
                                    color: _verde))),
                      ])
                    : Text(x,
                        textAlign:
                            der.contains(i) ? TextAlign.right : TextAlign.left,
                        style: _t(11,
                            w: enc || total ? FontWeight.w700 : FontWeight.w500,
                            c: enc ? Marca.gris : Marca.tinta,
                            num: true)),
              ),
          ],
        );

    return Container(
      width: 820,
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(color: Colors.white, boxShadow: [
        BoxShadow(
            color: Colors.black.withValues(alpha: .10),
            blurRadius: 18,
            offset: const Offset(0, 6))
      ]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 120,
            height: 54,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                border: Border.all(color: Marca.linea),
                borderRadius: BorderRadius.circular(6)),
            child: Text('LOGO EMPRESA',
                style: _t(10, w: FontWeight.w700, c: Marca.gris, ls: .6)),
          ),
          const SizedBox(width: 18),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('INFORME DE AVANCE Y PRODUCCIÓN',
                  style: _t(17, w: FontWeight.w800, c: Marca.navy, ls: .2)),
              const SizedBox(height: 4),
              Text(
                  'Proyecto: Edificio Los Aromos   ·   Mandante: Inmobiliaria Andes SpA',
                  style: _t(11.5, c: const Color(0xFF4A4F63))),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('Período 01-12-2026 al 31-12-2026',
                style: _t(11, w: FontWeight.w700)),
            Text('Emitido 31-12-2026 · Hans Román',
                style: _t(10.5, c: Marca.gris)),
            Text('Folio CAL-2026-0012', style: _t(10.5, c: Marca.gris)),
          ]),
        ]),
        Container(
            margin: const EdgeInsets.symmetric(vertical: 14),
            height: 3,
            color: Marca.naranja),
        Row(children: [
          kpi('Departamentos', '34'),
          const SizedBox(width: 8),
          kpi('Partidas ejecutadas', '128'),
          const SizedBox(width: 8),
          kpi('Trabajadores', '12'),
          const SizedBox(width: 8),
          kpi('Avance general', '78%'),
          const SizedBox(width: 8),
          kpi('Producción total', '\$7.580.000'),
        ]),
        const SizedBox(height: 14),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            flex: 3,
            child: caja(
              'Avance por torre',
              Table(columnWidths: const {
                0: FlexColumnWidth(1.1),
                1: FlexColumnWidth(.9),
                2: FlexColumnWidth(.9),
                3: FlexColumnWidth(2),
                4: FlexColumnWidth(1.6)
              }, children: [
                filaT(['Torre', 'Deptos.', 'Partidas', 'Avance', 'Monto CLP'],
                    enc: true),
                filaT(['Torre C', '14', '52', '85%', '\$3.720.000'],
                    avance: .85),
                filaT(['Torre D', '8', '28', '72%', '\$1.680.000'],
                    avance: .72),
                filaT(['Torre F', '12', '48', '76%', '\$2.180.000'],
                    avance: .76),
                filaT(['Total', '34', '128', '78%', '\$7.580.000'],
                    total: true, avance: .78),
              ]),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: caja(
              'Producción por partida',
              Column(children: [
                for (final (t, p, c) in const [
                  ('Terminación completa', .46, Marca.navy),
                  ('Pulido general', .24, Marca.navyClaro),
                  ('Tapado de agujas', .15, Color(0xFF8C9AC0)),
                  ('Trabajos extras', .10, Marca.naranja),
                  ('Otros', .05, Color(0xFFC7CCDA)),
                ])
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(children: [
                      SizedBox(width: 118, child: Text(t, style: _t(10.5))),
                      Expanded(
                          child: ClipRRect(
                              borderRadius: BorderRadius.circular(2),
                              child: LinearProgressIndicator(
                                  value: p / .46,
                                  minHeight: 8,
                                  backgroundColor: Colors.transparent,
                                  color: c))),
                      SizedBox(
                          width: 34,
                          child: Text('${(p * 100).round()}%',
                              textAlign: TextAlign.right,
                              style: _t(10.5, w: FontWeight.w700, num: true))),
                    ]),
                  ),
              ]),
            ),
          ),
        ]),
        const SizedBox(height: 12),
        caja(
          'Producción por cuadrilla',
          Table(columnWidths: const {
            0: FlexColumnWidth(1.4),
            1: FlexColumnWidth(.8),
            2: FlexColumnWidth(1.8),
            3: FlexColumnWidth(1),
            4: FlexColumnWidth(.6),
            5: FlexColumnWidth(1)
          }, children: [
            filaT(
                [
                  'Trabajador',
                  'Depto.',
                  'Partida',
                  'Monto CLP',
                  'Extra',
                  'Estado'
                ],
                enc: true,
                der: const {3}),
            filaT([
              'Selmer Rojas',
              'C-201',
              'Pulido general',
              '\$120.000',
              'No',
              'Entregado'
            ], der: const {
              3
            }),
            filaT([
              'Carlos Muñoz',
              'C-202',
              'Terminación completa',
              '\$120.000',
              'No',
              'Entregado'
            ], der: const {
              3
            }),
            filaT([
              'Diego Araya',
              'C-204',
              'Reparación de muro',
              '\$40.000',
              'Sí',
              'Aprobado'
            ], der: const {
              3
            }),
            filaT(['Subtotal Equipo 01', '', '', '\$280.000', '', ''],
                total: true, der: const {3}),
          ]),
        ),
        const SizedBox(height: 22),
        Row(children: [
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(height: 1, width: 180, color: Marca.tinta),
              const SizedBox(height: 4),
              Text('Hans Román · Supervisor de obra',
                  style: _t(10.5, w: FontWeight.w600)),
            ]),
          ),
          Text('Documento generado por DocumentManager',
              style: _t(9.5, c: Marca.gris)),
        ]),
      ]),
    );
  }
}
