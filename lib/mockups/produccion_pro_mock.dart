// Propuesta de diseño del panel de avance y producción (solo maqueta, sin lógica).
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/marca/marca.dart';

part 'calidad_pro_pantallas.dart';

const _verde = Color(0xFF1E9E63);
const _azul = Color(0xFF3567C9);
const _fondoTabla = Color(0xFFF7F8FB);
const _num = [FontFeature.tabularFigures()];

class _Fila {
  const _Fila(this.unidad, this.ubic, this.partida, this.trab, this.equipo,
      this.monto, this.extra, this.entrega, this.aprob,
      {this.fotos = 0});
  final String unidad, ubic, partida, trab, equipo;
  final int monto;
  final bool extra;
  final int entrega; // 0 pendiente, 1 en proceso, 2 entregado
  final int aprob; // 0 sin revisar, 1 aprobado, 2 rechazado
  final int fotos;
}

const _filas = [
  _Fila('C-202', 'Torre C · Piso 2', 'Terminación completa', 'Pedro Soto',
      'Equipo Norte', 120000, false, 1, 0,
      fotos: 1),
  _Fila('D-301', 'Torre D · Piso 3', 'Tapado de agujas', 'Luis Díaz',
      'Equipo Sur', 40000, true, 0, 0,
      fotos: 1),
  _Fila('C-201', 'Torre C · Piso 2', 'Pulido general', 'Juan Pérez',
      'Equipo Norte', 20000, false, 0, 0),
  _Fila('Hall P3', 'Común · Piso 3', 'Reparación extra', 'Juan Pérez',
      'Equipo Norte', 15000, true, 0, 0,
      fotos: 1),
];

String clpMock(int v) {
  final s = v
      .toString()
      .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');
  return '\$$s';
}

TextStyle _t(double s,
        {FontWeight w = FontWeight.w500,
        Color c = Marca.tinta,
        bool num = false,
        double? ls}) =>
    TextStyle(
        fontSize: s,
        fontWeight: w,
        color: c,
        fontFeatures: num ? _num : null,
        letterSpacing: ls,
        height: 1.25);

Widget _etiqueta(String t, Color c, {IconData? icono, bool solida = false}) =>
    Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: solida ? c : c.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icono != null) ...[
          Icon(icono, size: 12, color: solida ? Colors.white : c),
          const SizedBox(width: 4)
        ],
        Text(t,
            style: _t(11.5, w: FontWeight.w600, c: solida ? Colors.white : c)),
      ]),
    );

Widget _avatar(String nombre, {double r = 15}) {
  final ini = nombre.split(' ').map((p) => p[0]).take(2).join();
  final colores = [
    Marca.navyClaro,
    const Color(0xFF6B4FA0),
    const Color(0xFF2E7D7A)
  ];
  return CircleAvatar(
    radius: r,
    backgroundColor:
        colores[nombre.length % colores.length].withValues(alpha: .14),
    child: Text(ini,
        style: _t(r * .72,
            w: FontWeight.w700, c: colores[nombre.length % colores.length])),
  );
}

/// Pasos de la entrega: registrado → en proceso → entregado.
Widget _pasos(int paso, {bool compacto = false}) {
  const nombres = ['Pendiente', 'En proceso', 'Entregado'];
  final color = [Marca.gris, _azul, _verde][paso];
  return Row(mainAxisSize: MainAxisSize.min, children: [
    for (var i = 0; i < 3; i++) ...[
      Container(
        width: compacto ? 14 : 18,
        height: 5,
        decoration: BoxDecoration(
            color: i <= paso ? color : Marca.linea,
            borderRadius: BorderRadius.circular(3)),
      ),
      if (i < 2) const SizedBox(width: 3),
    ],
    const SizedBox(width: 8),
    Text(nombres[paso],
        style: _t(12.5,
            w: FontWeight.w600,
            c: paso == 0 ? const Color(0xFF5B6075) : color)),
  ]);
}

Widget _aprobacion(int a) => switch (a) {
      1 => _etiqueta('Aprobado', _verde, icono: Icons.verified_rounded),
      2 => _etiqueta('Rechazado', Marca.error, icono: Icons.undo_rounded),
      _ => Text('Sin revisar', style: _t(12.5, c: Marca.gris)),
    };

Widget _tipo(bool extra) => extra
    ? _etiqueta('Extra', Marca.naranja)
    : _etiqueta('Contrato', Marca.navyClaro);

// -------------------------------------------------------------------------------------------
// Escritorio / tablet horizontal
// -------------------------------------------------------------------------------------------

class ProduccionProEscritorio extends StatelessWidget {
  const ProduccionProEscritorio({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Marca.fondo,
      body: SingleChildScrollView(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const _Cabecera(),
          Padding(
            padding: const EdgeInsets.fromLTRB(32, 0, 32, 32),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Transform.translate(
                      offset: const Offset(0, -36),
                      child: const _Indicadores()),
                  const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: _TablaRegistros()),
                        SizedBox(width: 20),
                        SizedBox(width: 320, child: _PanelLateral()),
                      ]),
                ]),
          ),
        ]),
      ),
    );
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Marca.navy,
      padding: const EdgeInsets.fromLTRB(32, 20, 32, 64),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.arrow_back_rounded, color: Colors.white70, size: 18),
          const SizedBox(width: 10),
          Text('Calidad', style: _t(13, c: Colors.white60)),
          const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6),
              child: Icon(Icons.chevron_right_rounded,
                  color: Colors.white38, size: 16)),
          Text('Avance y producción',
              style: _t(13, c: Colors.white, w: FontWeight.w600)),
          const Spacer(),
          const _Sincronizado(),
        ]),
        const SizedBox(height: 22),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Avance y producción',
                  style: _t(28, w: FontWeight.w700, c: Colors.white, ls: -.4)),
              const SizedBox(height: 6),
              Text(
                  'Partidas, extras y entregas de mano de obra para revisar y pagar.',
                  style: _t(14, c: Colors.white70, w: FontWeight.w400)),
            ]),
          ),
          const _SelectorOscuro(
              icono: Icons.apartment_rounded, texto: 'Edificio Los Aromos'),
          const SizedBox(width: 10),
          const _Periodo(),
          const SizedBox(width: 10),
          OutlinedButton.icon(
            onPressed: () {},
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: Colors.white24),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            icon: const Icon(Icons.file_download_outlined, size: 18),
            label: const Text('Exportar'),
          ),
          const SizedBox(width: 10),
          FilledButton.icon(
            onPressed: () {},
            style: FilledButton.styleFrom(
              backgroundColor: Marca.naranja,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            icon: const Icon(Icons.add_rounded, size: 20),
            label: const Text('Nuevo registro',
                style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ]),
      ]),
    );
  }
}

class _Sincronizado extends StatelessWidget {
  const _Sincronizado();
  @override
  Widget build(BuildContext context) => Row(children: [
        Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
                color: Color(0xFF4CD08A), shape: BoxShape.circle)),
        const SizedBox(width: 8),
        Text('Sincronizado hace 2 min', style: _t(12.5, c: Colors.white70)),
      ]);
}

class _SelectorOscuro extends StatelessWidget {
  const _SelectorOscuro({required this.icono, required this.texto});
  final IconData icono;
  final String texto;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white24)),
        child: Row(children: [
          Icon(icono, color: Colors.white70, size: 18),
          const SizedBox(width: 8),
          Text(texto, style: _t(14, c: Colors.white, w: FontWeight.w600)),
          const SizedBox(width: 8),
          const Icon(Icons.expand_more_rounded,
              color: Colors.white70, size: 18),
        ]),
      );
}

class _Periodo extends StatelessWidget {
  const _Periodo();
  @override
  Widget build(BuildContext context) {
    Widget op(String t, bool sel) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
              color: sel ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(7)),
          child: Text(t,
              style: _t(13,
                  w: FontWeight.w600, c: sel ? Marca.navy : Colors.white70)),
        );
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white24)),
      child: Row(children: [
        op('Semana', false),
        op('Quincena', true),
        op('Mes', false)
      ]),
    );
  }
}

// Indicadores -----------------------------------------------------------------------------

class _Indicadores extends StatelessWidget {
  const _Indicadores();
  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Expanded(
        child: _Kpi(
          titulo: 'Producción del período',
          valor: clpMock(195000),
          pie: Row(children: [
            const Icon(Icons.north_east_rounded, size: 14, color: _verde),
            const SizedBox(width: 4),
            Text('12% vs. quincena anterior',
                style: _t(12.5, c: _verde, w: FontWeight.w600)),
          ]),
          derecha: const SizedBox(
              width: 96, height: 40, child: CustomPaint(painter: _Sparkline())),
        ),
      ),
      const SizedBox(width: 16),
      Expanded(
        child: _Kpi(
          titulo: 'Extras',
          valor: clpMock(55000),
          detalle: '2 registros',
          pie: const _BarraProporcion(
              fraccion: 55 / 195,
              color: Marca.naranja,
              texto: '28% de la producción'),
        ),
      ),
      const SizedBox(width: 16),
      Expanded(
        child: _Kpi(
          titulo: 'Entregadas',
          valor: '0 de 4',
          pie: Text('1 en proceso · 3 pendientes',
              style: _t(12.5, c: Marca.gris)),
          derecha: const _Anillo(fraccion: 0, color: _verde),
        ),
      ),
      const SizedBox(width: 16),
      Expanded(
        child: _Kpi(
          titulo: 'Por aprobar',
          valor: '0',
          pie: Text('Nada pendiente de tu revisión',
              style: _t(12.5, c: Marca.gris)),
          derecha: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
                color: _verde.withValues(alpha: .10),
                borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.task_alt_rounded, color: _verde, size: 22),
          ),
        ),
      ),
    ]);
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi(
      {required this.titulo,
      required this.valor,
      required this.pie,
      this.detalle,
      this.derecha});
  final String titulo, valor;
  final String? detalle;
  final Widget pie;
  final Widget? derecha;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 128,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Marca.linea),
        boxShadow: [
          BoxShadow(
              color: Marca.navy.withValues(alpha: .08),
              blurRadius: 24,
              offset: const Offset(0, 8))
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(titulo.toUpperCase(),
            style: _t(11, w: FontWeight.w700, c: Marca.gris, ls: .6)),
        const SizedBox(height: 10),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(valor, style: _t(28, w: FontWeight.w700, num: true, ls: -.5)),
          if (detalle != null) ...[
            const SizedBox(width: 8),
            Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(detalle!, style: _t(13, c: Marca.gris)))
          ],
          const Spacer(),
          if (derecha != null) derecha!,
        ]),
        const Spacer(),
        pie,
      ]),
    );
  }
}

class _BarraProporcion extends StatelessWidget {
  const _BarraProporcion(
      {required this.fraccion, required this.color, required this.texto});
  final double fraccion;
  final Color color;
  final String texto;
  @override
  Widget build(BuildContext context) => Row(children: [
        SizedBox(
          width: 80,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
                value: fraccion,
                minHeight: 6,
                backgroundColor: Marca.linea,
                color: color),
          ),
        ),
        const SizedBox(width: 10),
        Text(texto, style: _t(12.5, c: Marca.gris)),
      ]);
}

class _Anillo extends StatelessWidget {
  const _Anillo({required this.fraccion, required this.color});
  final double fraccion;
  final Color color;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: 40,
        height: 40,
        child: Stack(alignment: Alignment.center, children: [
          CircularProgressIndicator(
              value: math.max(fraccion, .001),
              strokeWidth: 5,
              backgroundColor: Marca.linea,
              color: color),
          Text('${(fraccion * 100).round()}%',
              style: _t(10, w: FontWeight.w700, c: Marca.gris)),
        ]),
      );
}

class _Sparkline extends CustomPainter {
  const _Sparkline();
  @override
  void paint(Canvas canvas, Size s) {
    const v = [.30, .42, .36, .55, .48, .70, .82];
    final path = Path();
    for (var i = 0; i < v.length; i++) {
      final p = Offset(s.width * i / (v.length - 1), s.height * (1 - v[i]));
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    final area = Path.from(path)
      ..lineTo(s.width, s.height)
      ..lineTo(0, s.height)
      ..close();
    canvas.drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Marca.navyClaro.withValues(alpha: .18),
                Marca.navyClaro.withValues(alpha: 0)
              ]).createShader(Offset.zero & s));
    canvas.drawPath(
        path,
        Paint()
          ..color = Marca.navyClaro
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);
    canvas.drawCircle(Offset(s.width, s.height * (1 - v.last)), 3.5,
        Paint()..color = Marca.naranja);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// Tabla -----------------------------------------------------------------------------------

class _TablaRegistros extends StatelessWidget {
  const _TablaRegistros();

  static const _cols = [3, 4, 4, 2, 4, 3, 3];

  @override
  Widget build(BuildContext context) {
    Widget enc(String t, int f, {bool der = false}) => Expanded(
          flex: f,
          child: Text(t.toUpperCase(),
              textAlign: der ? TextAlign.right : TextAlign.left,
              style: _t(11, w: FontWeight.w700, c: Marca.gris, ls: .5)),
        );
    final contrato =
        _filas.where((f) => !f.extra).fold<int>(0, (a, f) => a + f.monto);
    final extras =
        _filas.where((f) => f.extra).fold<int>(0, (a, f) => a + f.monto);

    return Container(
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Marca.linea)),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const _BarraFiltros(),
        Container(
          color: _fondoTabla,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
          child: Row(children: [
            enc('Unidad', _cols[0]),
            enc('Partida', _cols[1]),
            enc('Trabajador', _cols[2]),
            enc('Tipo', _cols[3]),
            enc('Entrega', _cols[4]),
            enc('Aprobación', _cols[5]),
            enc('Monto', _cols[6], der: true),
            const SizedBox(width: 28),
          ]),
        ),
        for (final (i, f) in _filas.indexed)
          _FilaTabla(f, seleccionada: i == 0),
        Container(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
          decoration: const BoxDecoration(
              color: _fondoTabla,
              border: Border(top: BorderSide(color: Marca.linea))),
          child: Row(children: [
            Text('4 registros', style: _t(13, c: Marca.gris)),
            const Spacer(),
            _Subtotal('Contrato', contrato),
            const SizedBox(width: 28),
            _Subtotal('Extras', extras),
            const SizedBox(width: 28),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('TOTAL CLP',
                  style: _t(10.5, w: FontWeight.w700, c: Marca.gris, ls: .6)),
              const SizedBox(height: 2),
              Text(clpMock(contrato + extras),
                  style: _t(20, w: FontWeight.w800, c: Marca.navy, num: true)),
            ]),
            const SizedBox(width: 28),
          ]),
        ),
      ]),
    );
  }
}

class _Subtotal extends StatelessWidget {
  const _Subtotal(this.t, this.v);
  final String t;
  final int v;
  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(t.toUpperCase(),
            style: _t(10.5, w: FontWeight.w700, c: Marca.gris, ls: .6)),
        const SizedBox(height: 2),
        Text(clpMock(v), style: _t(15, w: FontWeight.w600, num: true)),
      ]);
}

class _BarraFiltros extends StatelessWidget {
  const _BarraFiltros();

  @override
  Widget build(BuildContext context) {
    Widget filtro(String t, {String? valor}) => Container(
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: valor != null
                ? Marca.navy.withValues(alpha: .06)
                : Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
                color: valor != null
                    ? Marca.navy.withValues(alpha: .35)
                    : Marca.linea),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(t,
                style: _t(13,
                    c: valor != null ? Marca.gris : const Color(0xFF4A4F63))),
            if (valor != null) ...[
              const SizedBox(width: 6),
              Text(valor, style: _t(13, w: FontWeight.w700, c: Marca.navy))
            ],
            const SizedBox(width: 4),
            Icon(
                valor != null ? Icons.close_rounded : Icons.expand_more_rounded,
                size: 16,
                color: Marca.gris),
          ]),
        );

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text('Registros', style: _t(17, w: FontWeight.w700)),
          const SizedBox(width: 18),
          for (final (t, n, sel) in const [
            ('Todos', 4, true),
            ('Pendientes', 3, false),
            ('En proceso', 1, false),
            ('Por aprobar', 0, false),
            ('Aprobados', 0, false)
          ])
            Container(
              margin: const EdgeInsets.only(right: 4),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                  color: sel ? Marca.navy : Colors.transparent,
                  borderRadius: BorderRadius.circular(20)),
              child: Row(children: [
                Text(t,
                    style: _t(13,
                        w: FontWeight.w600,
                        c: sel ? Colors.white : const Color(0xFF4A4F63))),
                const SizedBox(width: 6),
                Text('$n',
                    style: _t(12,
                        w: FontWeight.w700,
                        c: sel ? Colors.white70 : Marca.gris)),
              ]),
            ),
          const Spacer(),
          Container(
            width: 260,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
                color: Marca.fondo, borderRadius: BorderRadius.circular(8)),
            child: Row(children: [
              const Icon(Icons.search_rounded, size: 18, color: Marca.gris),
              const SizedBox(width: 8),
              Text('Buscar unidad, partida o trabajador',
                  style: _t(12.5, c: Marca.gris)),
            ]),
          ),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          const Icon(Icons.tune_rounded, size: 18, color: Marca.gris),
          const SizedBox(width: 10),
          filtro('Torre', valor: 'C, D'),
          filtro('Piso'),
          filtro('Unidad / recinto'),
          filtro('Partida'),
          filtro('Trabajador'),
          filtro('Equipo'),
          const SizedBox(width: 4),
          Text('Limpiar', style: _t(13, w: FontWeight.w600, c: Marca.naranja)),
        ]),
      ]),
    );
  }
}

class _FilaTabla extends StatelessWidget {
  const _FilaTabla(this.f, {this.seleccionada = false});
  final _Fila f;
  final bool seleccionada;

  @override
  Widget build(BuildContext context) {
    const c = _TablaRegistros._cols;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color:
            seleccionada ? Marca.naranja.withValues(alpha: .04) : Colors.white,
        border: Border(
          top: const BorderSide(color: Marca.linea),
          left: BorderSide(
              color: seleccionada ? Marca.naranja : Colors.transparent,
              width: 3),
        ),
      ),
      child: Row(children: [
        Expanded(
          flex: c[0],
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(f.unidad, style: _t(14.5, w: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(f.ubic, style: _t(12, c: Marca.gris)),
          ]),
        ),
        Expanded(
          flex: c[1],
          child: Row(children: [
            Flexible(
                child: Text(f.partida,
                    style: _t(14), overflow: TextOverflow.ellipsis)),
            if (f.fotos > 0) ...[
              const SizedBox(width: 6),
              const Icon(Icons.photo_camera_outlined,
                  size: 15, color: Marca.gris)
            ],
          ]),
        ),
        Expanded(
          flex: c[2],
          child: Row(children: [
            _avatar(f.trab),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(f.trab, style: _t(14, w: FontWeight.w600)),
                    Text(f.equipo, style: _t(12, c: Marca.gris)),
                  ]),
            ),
          ]),
        ),
        Expanded(
            flex: c[3],
            child:
                Align(alignment: Alignment.centerLeft, child: _tipo(f.extra))),
        Expanded(
            flex: c[4],
            child: Align(
                alignment: Alignment.centerLeft, child: _pasos(f.entrega))),
        Expanded(
            flex: c[5],
            child: Align(
                alignment: Alignment.centerLeft, child: _aprobacion(f.aprob))),
        Expanded(
            flex: c[6],
            child: Text(clpMock(f.monto),
                textAlign: TextAlign.right,
                style: _t(15, w: FontWeight.w700, num: true))),
        const SizedBox(width: 8),
        const Icon(Icons.chevron_right_rounded, size: 20, color: Marca.gris),
      ]),
    );
  }
}

// Panel lateral ---------------------------------------------------------------------------

class _PanelLateral extends StatelessWidget {
  const _PanelLateral();

  @override
  Widget build(BuildContext context) {
    final porTrab = <String, int>{};
    for (final f in _filas) {
      porTrab[f.trab] = (porTrab[f.trab] ?? 0) + f.monto;
    }
    final orden = porTrab.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final max = orden.first.value;

    return Column(children: [
      _Caja(
        titulo: 'Por trabajador',
        accion: 'Ver liquidación',
        child: Column(children: [
          for (final e in orden)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(children: [
                _avatar(e.key, r: 14),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Expanded(
                              child: Text(e.key,
                                  style: _t(13.5, w: FontWeight.w600))),
                          Text(clpMock(e.value),
                              style: _t(13.5, w: FontWeight.w700, num: true)),
                        ]),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: LinearProgressIndicator(
                              value: e.value / max,
                              minHeight: 5,
                              backgroundColor: Marca.fondo,
                              color: Marca.navyClaro),
                        ),
                      ]),
                ),
              ]),
            ),
        ]),
      ),
      const SizedBox(height: 16),
      _Caja(
        titulo: 'Equipos',
        accion: 'Crear equipo',
        accionIcono: Icons.group_add_outlined,
        child: Column(children: [
          _equipo('Equipo Norte', ['Pedro Soto', 'Juan Pérez'], 155000),
          const Divider(height: 22, color: Marca.linea),
          _equipo('Equipo Sur', ['Luis Díaz'], 40000),
        ]),
      ),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: Marca.navy.withValues(alpha: .05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Marca.navy.withValues(alpha: .12))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.info_outline_rounded,
              size: 18, color: Marca.navyClaro),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
                'Solo lo aprobado entra a la liquidación. Para entregar se pide foto del trabajo terminado.',
                style:
                    _t(12.5, c: const Color(0xFF4A4F63), w: FontWeight.w400)),
          ),
        ]),
      ),
    ]);
  }

  Widget _equipo(String nombre, List<String> miembros, int monto) =>
      Row(children: [
        SizedBox(
          width: 44,
          height: 30,
          child: Stack(children: [
            for (final (i, m) in miembros.indexed)
              Positioned(
                left: i * 16.0,
                child: Container(
                  decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2)),
                  child: _avatar(m, r: 13),
                ),
              ),
          ]),
        ),
        const SizedBox(width: 8),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(nombre, style: _t(13.5, w: FontWeight.w600)),
            Text(
                '${miembros.length} ${miembros.length == 1 ? 'persona' : 'personas'}',
                style: _t(12, c: Marca.gris)),
          ]),
        ),
        Text(clpMock(monto), style: _t(13.5, w: FontWeight.w700, num: true)),
      ]);
}

class _Caja extends StatelessWidget {
  const _Caja(
      {required this.titulo,
      required this.child,
      this.accion,
      this.accionIcono});
  final String titulo;
  final String? accion;
  final IconData? accionIcono;
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 4),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Marca.linea)),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Text(titulo, style: _t(15, w: FontWeight.w700)),
            const Spacer(),
            if (accion != null) ...[
              if (accionIcono != null) ...[
                Icon(accionIcono, size: 16, color: Marca.naranja),
                const SizedBox(width: 4)
              ],
              Text(accion!,
                  style: _t(12.5, w: FontWeight.w700, c: Marca.naranja)),
            ],
          ]),
          const SizedBox(height: 16),
          child,
          const SizedBox(height: 12),
        ]),
      );
}

// -------------------------------------------------------------------------------------------
// Teléfono
// -------------------------------------------------------------------------------------------

class ProduccionProMovil extends StatelessWidget {
  const ProduccionProMovil({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Marca.fondo,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {},
        backgroundColor: Marca.naranja,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nuevo registro',
            style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: ListView(padding: EdgeInsets.zero, children: [
        Container(
          color: Marca.navy,
          padding: const EdgeInsets.fromLTRB(18, 52, 18, 20),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.arrow_back_rounded,
                  color: Colors.white, size: 22),
              const SizedBox(width: 12),
              Expanded(
                  child: Text('Avance y producción',
                      style: _t(19, w: FontWeight.w700, c: Colors.white))),
              const Icon(Icons.file_download_outlined,
                  color: Colors.white70, size: 22),
            ]),
            const SizedBox(height: 16),
            Row(children: [
              const Icon(Icons.apartment_rounded,
                  color: Colors.white60, size: 16),
              const SizedBox(width: 6),
              Text('Edificio Los Aromos',
                  style: _t(13.5, c: Colors.white, w: FontWeight.w600)),
              const Icon(Icons.expand_more_rounded,
                  color: Colors.white60, size: 18),
              const Spacer(),
              Text('Quincena',
                  style: _t(13.5, c: Colors.white, w: FontWeight.w600)),
              const Icon(Icons.expand_more_rounded,
                  color: Colors.white60, size: 18),
            ]),
            const SizedBox(height: 18),
            Text('PRODUCCIÓN DEL PERÍODO',
                style: _t(11, w: FontWeight.w700, c: Colors.white60, ls: .6)),
            const SizedBox(height: 4),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(clpMock(195000),
                  style: _t(32,
                      w: FontWeight.w800, c: Colors.white, num: true, ls: -.5)),
              const SizedBox(width: 10),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('+12%',
                    style:
                        _t(13, w: FontWeight.w700, c: const Color(0xFF4CD08A))),
              ),
            ]),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Row(children: [
            _mini('Extras', clpMock(55000), Marca.naranja),
            const SizedBox(width: 10),
            _mini('Entregadas', '0 de 4', _verde),
            const SizedBox(width: 10),
            _mini('Por aprobar', '0', Marca.navyClaro),
          ]),
        ),
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            children: [
              for (final (t, sel) in const [
                ('Todos 4', true),
                ('Pendientes 3', false),
                ('En proceso 1', false),
                ('Por aprobar 0', false)
              ])
                Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: sel ? Marca.navy : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: sel ? Marca.navy : Marca.linea),
                  ),
                  child: Text(t,
                      style: _t(13,
                          w: FontWeight.w600,
                          c: sel ? Colors.white : const Color(0xFF4A4F63))),
                ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Marca.linea)),
                child: Row(children: [
                  const Icon(Icons.tune_rounded, size: 16, color: Marca.navy),
                  const SizedBox(width: 6),
                  Text('Filtros',
                      style: _t(13, w: FontWeight.w600, c: Marca.navy)),
                ]),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
          child: Column(children: [for (final f in _filas) _TarjetaMovil(f)]),
        ),
      ]),
    );
  }

  Widget _mini(String t, String v, Color c) => Expanded(
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Marca.linea)),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Flexible(
                  child: Text(t,
                      style: _t(11.5, c: Marca.gris, w: FontWeight.w600),
                      overflow: TextOverflow.ellipsis)),
            ]),
            const SizedBox(height: 6),
            Text(v, style: _t(16, w: FontWeight.w800, num: true)),
          ]),
        ),
      );
}

class _TarjetaMovil extends StatelessWidget {
  const _TarjetaMovil(this.f);
  final _Fila f;
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Marca.linea)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Text(f.unidad, style: _t(15.5, w: FontWeight.w800)),
                      const SizedBox(width: 8),
                      _tipo(f.extra),
                    ]),
                    const SizedBox(height: 3),
                    Text('${f.partida} · ${f.ubic}',
                        style: _t(12.5, c: Marca.gris),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                  ]),
            ),
            Text(clpMock(f.monto),
                style: _t(16, w: FontWeight.w800, num: true)),
          ]),
          const Padding(
              padding: EdgeInsets.symmetric(vertical: 11),
              child: Divider(height: 1, color: Marca.linea)),
          Row(children: [
            _avatar(f.trab, r: 12),
            const SizedBox(width: 8),
            Expanded(child: Text(f.trab, style: _t(13, w: FontWeight.w600))),
            _pasos(f.entrega, compacto: true),
          ]),
        ]),
      );
}
