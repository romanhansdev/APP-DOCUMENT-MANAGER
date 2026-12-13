// Maquetas de Calidad (pantallas 01 y 02 del plan). Solo para revisión.
import 'package:flutter/material.dart';

import '../core/marca/marca.dart';
import '../core/marca/ui_marca.dart';

const _verde = Color(0xFF1E9E63);

Widget _chip(String t, Color c, {IconData? icono}) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
          color: c.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icono != null) ...[
          Icon(icono, size: 14, color: c),
          const SizedBox(width: 4)
        ],
        Text(t,
            style:
                TextStyle(color: c, fontSize: 12, fontWeight: FontWeight.w700)),
      ]),
    );

Widget _campo(String etiqueta, String valor,
        {IconData? icono, bool lista = false}) =>
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(etiqueta,
            style: const TextStyle(
                fontSize: 12, color: Marca.gris, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
              color: const Color(0xFFEDEEF3),
              borderRadius: BorderRadius.circular(14)),
          child: Row(children: [
            if (icono != null) ...[
              Icon(icono, size: 18, color: Marca.gris),
              const SizedBox(width: 8)
            ],
            Expanded(
                child: Text(valor,
                    style: const TextStyle(color: Marca.tinta, fontSize: 14))),
            if (lista) const Icon(Icons.expand_more_rounded, color: Marca.gris),
          ]),
        ),
      ],
    );

class _Foto extends StatelessWidget {
  const _Foto(
      {required this.titulo,
      required this.detalle,
      required this.color,
      required this.icono,
      this.vacia = false,
      this.alto = 170});
  final String titulo;
  final String detalle;
  final Color color;
  final IconData icono;
  final bool vacia;
  final double alto;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(icono, size: 18, color: color),
        const SizedBox(width: 6),
        Expanded(
            child: Text(titulo,
                style: const TextStyle(
                    fontWeight: FontWeight.w700, color: Marca.tinta))),
        Text(detalle, style: const TextStyle(fontSize: 12, color: Marca.gris)),
      ]),
      const SizedBox(height: 8),
      Container(
        height: alto,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: vacia
              ? Border.all(color: color.withValues(alpha: 0.5), width: 1.5)
              : null,
          gradient: vacia
              ? null
              : const LinearGradient(colors: [
                  Color(0xFFD9D6CF),
                  Color(0xFFEDEBE6),
                  Color(0xFFC9C5BC)
                ], begin: Alignment.topLeft, end: Alignment.bottomRight),
          color: vacia ? color.withValues(alpha: 0.05) : null,
        ),
        child: Center(
          child: vacia
              ? Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.add_a_photo_outlined, color: color, size: 30),
                  const SizedBox(height: 6),
                  Text('Tomar foto o adjuntar',
                      style:
                          TextStyle(color: color, fontWeight: FontWeight.w700)),
                ])
              : Icon(Icons.image_outlined,
                  size: 40, color: Colors.black.withValues(alpha: 0.25)),
        ),
      ),
    ]);
  }
}

class _Tarjeta extends StatelessWidget {
  const _Tarjeta(
      {required this.titulo,
      required this.icono,
      required this.child,
      this.accion});
  final String titulo;
  final IconData icono;
  final Widget child;
  final Widget? accion;

  @override
  Widget build(BuildContext context) => TarjetaMarca(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            IconoTinte(icono, color: Marca.navy),
            const SizedBox(width: 12),
            Expanded(
                child: Text(titulo,
                    style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: Marca.tinta))),
            if (accion != null) accion!,
          ]),
          const SizedBox(height: 14),
          child,
        ]),
      );
}

/// 01 · Hoja de levantamiento.
class HojaLevantamientoMock extends StatelessWidget {
  const HojaLevantamientoMock({super.key});

  @override
  Widget build(BuildContext context) {
    final plano = _Tarjeta(
      titulo: 'Plano · Torre C · Piso 2 · C-201',
      icono: Icons.map_outlined,
      accion: _chip('3 observaciones', Marca.naranja),
      child: AspectRatio(
        aspectRatio: 1.15,
        child: Stack(children: [
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                  color: const Color(0xFFF7F8FB),
                  borderRadius: BorderRadius.circular(14)),
              child: CustomPaint(painter: _PlanoPainter()),
            ),
          ),
          for (final (x, y, n, c) in [
            (0.30, 0.35, '1', Marca.naranja),
            (0.72, 0.60, '2', _verde),
            (0.45, 0.78, '3', Marca.navy)
          ])
            Align(
              alignment: Alignment(x * 2 - 1, y * 2 - 1),
              child: Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: c,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: const [
                      BoxShadow(color: Color(0x33000000), blurRadius: 8)
                    ]),
                child: Text(n,
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w800)),
              ),
            ),
        ]),
      ),
    );
    final detalle = _Tarjeta(
      titulo: 'Observación N° 1',
      icono: Icons.report_outlined,
      accion: _chip('Levantada · por aprobar', Marca.naranja,
          icono: Icons.schedule_rounded),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _campo('Descripción',
            'Imperfección en muro (agujero) en sector estar. Requiere tapado y terminación.'),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
              child: _campo('Trabajador responsable', 'Juan Pérez',
                  icono: Icons.person_outline, lista: true)),
          const SizedBox(width: 12),
          Expanded(
              child: _campo('Fecha de levantamiento', '15-01-2026',
                  icono: Icons.event_outlined)),
        ]),
        const SizedBox(height: 16),
        const _Foto(
            titulo: 'Observación original',
            detalle: 'Registrada 12-01 · C. Torres',
            color: Marca.error,
            icono: Icons.photo_camera_outlined),
        const SizedBox(height: 14),
        const _Foto(
            titulo: 'Detalle levantado (corregido)',
            detalle: 'Subida 15-01 · J. Pérez',
            color: _verde,
            icono: Icons.check_circle_outline),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(
            flex: 2,
            child: OutlinedButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.undo_rounded),
              label: const Text('Rechazar'),
              style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  foregroundColor: Marca.error),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
              flex: 3,
              child: BotonMarca(
                  texto: 'Aprobar',
                  icono: Icons.verified_outlined,
                  onPressed: () {},
                  color: _verde)),
        ]),
        const SizedBox(height: 14),
        const Text('Historial',
            style: TextStyle(fontWeight: FontWeight.w700, color: Marca.tinta)),
        const SizedBox(height: 6),
        for (final h in [
          '12-01 09:10 · Registrada por C. Torres',
          '13-01 08:30 · Asignada a Juan Pérez',
          '15-01 17:45 · Marcada levantada con foto'
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(children: [
              const Icon(Icons.circle, size: 7, color: Marca.gris),
              const SizedBox(width: 8),
              Text(h, style: const TextStyle(color: Marca.gris, fontSize: 13)),
            ]),
          ),
      ]),
    );
    return _Escritorio(
      titulo: 'Hoja de levantamiento',
      subtitulo:
          'Registro de observación, levantamiento y evidencias de calidad',
      cabecera: Wrap(spacing: 10, runSpacing: 10, children: [
        _chip('LEV-000284', Marca.navy, icono: Icons.tag),
        _chip('Torre C', Marca.navy),
        _chip('Piso 2', Marca.navy),
        _chip('Depto C-201', Marca.navy),
        _chip('Partida: Yeso', Marca.naranja),
      ]),
      izquierda: plano,
      derecha: detalle,
    );
  }
}

/// 02 · Panel de avance y producción.
class PanelProduccionMock extends StatelessWidget {
  const PanelProduccionMock({super.key});

  @override
  Widget build(BuildContext context) {
    const filas = [
      ('C-201', 'Pulido general', 'Juan Pérez', 20000, false, 'Entregado'),
      (
        'C-202',
        'Terminación completa',
        'Pedro Soto',
        120000,
        false,
        'Entregado'
      ),
      ('D-301', 'Tapado de agujas', 'Luis Díaz', 40000, true, 'Por aprobar'),
      ('Hall P3', 'Reparación extra', 'Juan Pérez', 15000, true, 'En proceso'),
    ];
    String clp(int v) =>
        '\$${v.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => '.')}';
    Color colorEstado(String e) => switch (e) {
          'Entregado' => _verde,
          'Por aprobar' => Marca.naranja,
          _ => Marca.navy
        };

    Widget celda(String t,
            {int flex = 2,
            FontWeight peso = FontWeight.w500,
            Color color = Marca.tinta}) =>
        Expanded(
            flex: flex,
            child: Text(t,
                style:
                    TextStyle(fontSize: 13.5, fontWeight: peso, color: color)));

    final tabla = TarjetaMarca(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(children: [
            celda('Unidad', peso: FontWeight.w700, color: Marca.gris),
            celda('Partida', flex: 3, peso: FontWeight.w700, color: Marca.gris),
            celda('Trabajador', peso: FontWeight.w700, color: Marca.gris),
            celda('Monto', peso: FontWeight.w700, color: Marca.gris),
            celda('Tipo', peso: FontWeight.w700, color: Marca.gris),
            celda('Estado', peso: FontWeight.w700, color: Marca.gris),
          ]),
        ),
        const Divider(height: 1, color: Marca.linea),
        for (final (i, f) in filas.indexed)
          Container(
            margin: const EdgeInsets.only(top: 6),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              color: i == 2 ? Marca.naranja.withValues(alpha: 0.08) : null,
              borderRadius: BorderRadius.circular(12),
              border: i == 2
                  ? Border.all(color: Marca.naranja.withValues(alpha: 0.4))
                  : null,
            ),
            child: Row(children: [
              celda(f.$1, peso: FontWeight.w700),
              celda(f.$2, flex: 3),
              celda(f.$3),
              celda(clp(f.$4), peso: FontWeight.w700),
              Expanded(
                  flex: 2,
                  child: Align(
                      alignment: Alignment.centerLeft,
                      child: _chip(f.$5 ? 'Extra' : 'Contrato',
                          f.$5 ? Marca.naranja : Marca.gris))),
              Expanded(
                  flex: 2,
                  child: Align(
                      alignment: Alignment.centerLeft,
                      child: _chip(f.$6, colorEstado(f.$6)))),
            ]),
          ),
        const SizedBox(height: 10),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          const Text('Total (CLP)  ',
              style: TextStyle(color: Marca.gris, fontWeight: FontWeight.w600)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
                color: Marca.navy, borderRadius: BorderRadius.circular(12)),
            child: Text(clp(195000),
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 16)),
          ),
        ]),
      ]),
    );

    final detalle = _Tarjeta(
      titulo: 'Detalle de la partida · D-301',
      icono: Icons.receipt_long_outlined,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          flex: 3,
          child: Column(children: [
            Row(children: [
              Expanded(child: _campo('Unidad o recinto', 'Depto D-301')),
              const SizedBox(width: 12),
              Expanded(child: _campo('Partida', 'Tapado de agujas')),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                  child: _campo('Trabajador', 'Luis Díaz',
                      icono: Icons.person_outline, lista: true)),
              const SizedBox(width: 12),
              Expanded(child: _campo('Monto (CLP)', '\$40.000')),
            ]),
            const SizedBox(height: 14),
            Row(children: [
              const Expanded(
                  child: Text('¿Es un extra?',
                      style: TextStyle(
                          fontWeight: FontWeight.w700, color: Marca.tinta))),
              Switch(
                  value: true,
                  onChanged: (_) {},
                  activeThumbColor: Colors.white,
                  activeTrackColor: Marca.naranja),
            ]),
            const SizedBox(height: 6),
            Row(children: [
              Expanded(
                  child: _campo('Estado de entrega', 'Entregado', lista: true)),
              const SizedBox(width: 12),
              Expanded(child: _campo('Aprobación', 'Por aprobar', lista: true)),
            ]),
            const SizedBox(height: 8),
            const AvisoMarca(
                'Entregado y aprobado son pasos distintos: primero se entrega con foto y manifiesto; después calidad aprueba.',
                color: Marca.navy),
          ]),
        ),
        const SizedBox(width: 16),
        const Expanded(
            flex: 2,
            child: _Foto(
                titulo: 'Evidencia del extra',
                detalle: '18-01',
                color: Marca.naranja,
                icono: Icons.photo_camera_outlined,
                alto: 250)),
        const SizedBox(width: 16),
        const Expanded(
            flex: 2,
            child: _Foto(
                titulo: 'Entrega (terminado)',
                detalle: 'pendiente',
                color: _verde,
                icono: Icons.task_alt_rounded,
                vacia: true,
                alto: 250)),
      ]),
    );

    Widget filtro(String e, String v) =>
        SizedBox(width: 170, child: _campo(e, v, lista: true));

    return _Escritorio(
      titulo: 'Panel de avance y producción',
      subtitulo:
          'Control de partidas, producción, extras y entregas de mano de obra',
      cabecera: Wrap(spacing: 12, runSpacing: 12, children: [
        filtro('Obra', 'Pocuro Torre 2'),
        filtro('Torre', 'Todas'),
        filtro('Piso', 'Todos'),
        filtro('Unidad / recinto', 'Todos'),
        filtro('Partida', 'Todas'),
        filtro('Trabajador', 'Todos'),
        filtro('Período', 'Semana 3 · ene'),
      ]),
      cuerpo: Column(children: [
        GrillaMarca(children: [
          MosaicoMarca(
              icono: Icons.payments_outlined,
              titulo: '\$195.000',
              detalle: 'Producción del período',
              color: Marca.navy,
              onTap: () {}),
          MosaicoMarca(
              icono: Icons.add_task_rounded,
              titulo: '2',
              detalle: 'Extras (\$55.000)',
              color: Marca.naranja,
              onTap: () {}),
          MosaicoMarca(
              icono: Icons.task_alt_rounded,
              titulo: '2 de 4',
              detalle: 'Entregadas',
              color: _verde,
              onTap: () {}),
          MosaicoMarca(
              icono: Icons.schedule_rounded,
              titulo: '1',
              detalle: 'Por aprobar',
              color: Marca.error,
              onTap: () {}),
        ]),
        const SizedBox(height: 16),
        tabla,
        const SizedBox(height: 16),
        detalle,
      ]),
    );
  }
}

/// Marco ancho (tablet/escritorio) con el mismo encabezado de la app.
class _Escritorio extends StatelessWidget {
  const _Escritorio(
      {required this.titulo,
      required this.subtitulo,
      required this.cabecera,
      this.izquierda,
      this.derecha,
      this.cuerpo});
  final String titulo;
  final String subtitulo;
  final Widget cabecera;
  final Widget? izquierda;
  final Widget? derecha;
  final Widget? cuerpo;

  @override
  Widget build(BuildContext context) {
    return PaginaMarca(
      titulo: titulo,
      subtitulo: subtitulo,
      children: [
        cabecera,
        const SizedBox(height: 16),
        if (cuerpo != null)
          cuerpo!
        else
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(flex: 5, child: izquierda!),
            const SizedBox(width: 16),
            Expanded(flex: 4, child: derecha!),
          ]),
      ],
    );
  }
}

/// Plano de departamento simple (solo para la maqueta).
class _PlanoPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final muro = Paint()
      ..color = const Color(0xFF3A3F55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5;
    final tabique = Paint()
      ..color = const Color(0xFF6B7088)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    final r = Rect.fromLTWH(
        s.width * 0.08, s.height * 0.08, s.width * 0.84, s.height * 0.84);
    c.drawRect(r, muro);
    final x1 = r.left + r.width * 0.55,
        y1 = r.top + r.height * 0.45,
        y2 = r.top + r.height * 0.7;
    c.drawLine(Offset(x1, r.top), Offset(x1, y1 - 30), tabique);
    c.drawLine(Offset(r.left, y1), Offset(x1 - 40, y1), tabique);
    c.drawLine(Offset(x1, y1), Offset(r.right, y1), tabique);
    c.drawLine(Offset(x1, y1), Offset(x1, r.bottom), tabique);
    c.drawLine(Offset(x1, y2), Offset(r.right, y2), tabique);
    final t = TextPainter(textDirection: TextDirection.ltr);
    void rotulo(String txt, Offset o) {
      t.text = TextSpan(
          text: txt,
          style: const TextStyle(
              color: Color(0xFF8A8FA3),
              fontSize: 12,
              fontWeight: FontWeight.w600));
      t.layout();
      t.paint(c, o);
    }

    rotulo('ESTAR-COMEDOR', Offset(r.left + 16, r.top + 16));
    rotulo('DORMITORIO 1', Offset(x1 + 16, r.top + 16));
    rotulo('COCINA', Offset(r.left + 16, y1 + 16));
    rotulo('BAÑO', Offset(x1 + 16, y1 + 16));
    rotulo('DORMITORIO 2', Offset(x1 + 16, y2 + 16));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
