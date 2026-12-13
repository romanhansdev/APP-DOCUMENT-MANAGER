// Maqueta del escáner de cédula para RR.HH. (solo revisión, no es parte de la app).
// Flujo en el teléfono: reverso (código de lectura) → frente (foto) → datos leídos → ficha prellenada.
import 'package:flutter/material.dart';

import '../calidad/widgets/ui_calidad.dart';
import '../core/marca/marca.dart';

class CedulaFlujoMock extends StatelessWidget {
  const CedulaFlujoMock({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFE9EBF2),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(48, 36, 48, 40),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('RR.HH. · Escanear cédula para ingresar trabajador',
                style: tc(24, w: FontWeight.w800, c: Marca.navy)),
            const SizedBox(height: 6),
            Text(
                'Desde el teléfono, en menos de un minuto. Los datos se revisan antes de guardar.',
                style: tc(14.5, c: Marca.gris)),
            const SizedBox(height: 28),
            const Wrap(spacing: 36, runSpacing: 28, children: [
              _Paso(
                  n: 1,
                  titulo: 'Reverso: lectura del código',
                  child: _CamaraReverso()),
              _Paso(
                  n: 2,
                  titulo: 'Frente: foto para la carpeta',
                  child: _CamaraFrente()),
              _Paso(
                  n: 3, titulo: 'Revisar datos leídos', child: _DatosLeidos()),
              _Paso(
                  n: 4, titulo: 'Ficha prellenada', child: _FichaPrellenada()),
            ]),
            const SizedBox(height: 44),
            Text('En tablet (horizontal): cámara y datos lado a lado',
                style: tc(18, w: FontWeight.w800, c: Marca.navy)),
            const SizedBox(height: 6),
            Text(
                'Mientras se lee el reverso, los datos van apareciendo a la derecha. Lo mismo en tablet Android y iPad.',
                style: tc(14, c: Marca.gris)),
            const SizedBox(height: 16),
            Container(
              width: 1180,
              height: 780,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: Marca.navyProfundo, width: 12),
                boxShadow: [
                  BoxShadow(
                      color: Marca.navy.withValues(alpha: .18),
                      blurRadius: 30,
                      offset: const Offset(0, 14))
                ],
              ),
              child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 11, child: _CamaraReverso()),
                    VerticalDivider(width: 1, color: Marca.linea),
                    Expanded(flex: 9, child: _DatosLeidos()),
                  ]),
            ),
          ]),
        ),
      );
}

class _Paso extends StatelessWidget {
  const _Paso({required this.n, required this.titulo, required this.child});
  final int n;
  final String titulo;
  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 360,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            CircleAvatar(
                radius: 13,
                backgroundColor: Marca.naranja,
                child: Text('$n',
                    style: tc(13, w: FontWeight.w800, c: Colors.white))),
            const SizedBox(width: 10),
            Text(titulo, style: tc(15, w: FontWeight.w700, c: Marca.navy)),
          ]),
          const SizedBox(height: 12),
          Container(
            width: 360,
            height: 740,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(34),
              border: Border.all(color: Marca.navyProfundo, width: 8),
              boxShadow: [
                BoxShadow(
                    color: Marca.navy.withValues(alpha: .18),
                    blurRadius: 30,
                    offset: const Offset(0, 14))
              ],
            ),
            child: child,
          ),
        ]),
      );
}

/// Barra superior estilo app (navy).
class _Barra extends StatelessWidget {
  const _Barra(this.titulo, {this.oscura = false, this.paso});
  final String titulo;
  final bool oscura;
  final String? paso;

  @override
  Widget build(BuildContext context) => Container(
        height: 56,
        color: oscura ? Colors.black : Marca.navyProfundo,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(children: [
          const Padding(
              padding: EdgeInsets.all(8),
              child: Icon(Icons.arrow_back_rounded,
                  color: Colors.white, size: 20)),
          Expanded(
              child: Text(titulo,
                  style: tc(15.5, w: FontWeight.w700, c: Colors.white))),
          if (paso != null)
            Padding(
                padding: const EdgeInsets.only(right: 10),
                child: Text(paso!,
                    style: tc(12.5, c: Colors.white60, w: FontWeight.w600))),
        ]),
      );
}

/// Marco de encuadre con esquinas naranjas.
class _Marco extends StatelessWidget {
  const _Marco({required this.child, this.leyendo = false});
  final Widget child;
  final bool leyendo;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 300,
        height: 190,
        child: Stack(children: [
          Positioned.fill(
              child: Padding(padding: const EdgeInsets.all(8), child: child)),
          for (final a in [
            Alignment.topLeft,
            Alignment.topRight,
            Alignment.bottomLeft,
            Alignment.bottomRight
          ])
            Align(
              alignment: a,
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  border: Border(
                    top: a.y < 0
                        ? const BorderSide(color: Marca.naranja, width: 4)
                        : BorderSide.none,
                    bottom: a.y > 0
                        ? const BorderSide(color: Marca.naranja, width: 4)
                        : BorderSide.none,
                    left: a.x < 0
                        ? const BorderSide(color: Marca.naranja, width: 4)
                        : BorderSide.none,
                    right: a.x > 0
                        ? const BorderSide(color: Marca.naranja, width: 4)
                        : BorderSide.none,
                  ),
                ),
              ),
            ),
          if (leyendo)
            Positioned(
              left: 14,
              right: 14,
              bottom: 44,
              child: Container(
                  height: 2,
                  decoration: BoxDecoration(color: Marca.naranja, boxShadow: [
                    BoxShadow(
                        color: Marca.naranja.withValues(alpha: .7),
                        blurRadius: 10)
                  ])),
            ),
        ]),
      );
}

class _Cedula extends StatelessWidget {
  const _Cedula({required this.reverso});
  final bool reverso;

  @override
  Widget build(BuildContext context) {
    Widget linea(double w, {double h = 6}) => Container(
        width: w,
        height: h,
        margin: const EdgeInsets.only(bottom: 6),
        decoration: BoxDecoration(
            color: const Color(0xFF9FB2C8),
            borderRadius: BorderRadius.circular(2)));
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            colors: [Color(0xFFDCE6F0), Color(0xFFC7D6E6)]),
        borderRadius: BorderRadius.circular(10),
      ),
      padding: const EdgeInsets.all(12),
      child: reverso
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                    width: 54,
                    height: 54,
                    color: Colors.white,
                    child: const Icon(Icons.qr_code_2_rounded,
                        size: 50, color: Color(0xFF34475E))),
                const SizedBox(width: 12),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [linea(120), linea(90), linea(110)])),
              ]),
              const Spacer(),
              for (final t in [
                'INCHL1234567890<<<<<<<<<<<<<<<',
                '8503124M3105147CHL12345678<5<9',
                'PEREZ<SOTO<<JUAN<ANDRES<<<<<<<'
              ])
                Text(t,
                    maxLines: 1,
                    overflow: TextOverflow.clip,
                    style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 10.5,
                        letterSpacing: .4,
                        color: Color(0xFF22344A),
                        fontWeight: FontWeight.w700)),
            ])
          : Row(children: [
              Container(
                width: 70,
                height: 90,
                decoration: BoxDecoration(
                    color: const Color(0xFFA9BACB),
                    borderRadius: BorderRadius.circular(6)),
                child: const Icon(Icons.person_rounded,
                    size: 56, color: Color(0xFFE3EAF2)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('CÉDULA DE IDENTIDAD',
                          style: tc(9.5,
                              w: FontWeight.w800, c: const Color(0xFF34475E))),
                      const SizedBox(height: 8),
                      linea(120),
                      linea(90),
                      linea(130),
                      linea(70),
                      const SizedBox(height: 4),
                      Text('RUN 12.345.678-5',
                          style: tc(10.5,
                              w: FontWeight.w800, c: const Color(0xFF22344A))),
                    ]),
              ),
            ]),
    );
  }
}

Widget _consejo(IconData i, String t) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(children: [
        Icon(i, size: 17, color: Colors.white70),
        const SizedBox(width: 10),
        Expanded(child: Text(t, style: tc(12.5, c: Colors.white70))),
      ]),
    );

Widget _disparador({String texto = ''}) => Column(children: [
      Container(
        width: 70,
        height: 70,
        decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 4)),
        padding: const EdgeInsets.all(4),
        child: Container(
            decoration: const BoxDecoration(
                color: Marca.naranja, shape: BoxShape.circle)),
      ),
      if (texto.isNotEmpty) ...[
        const SizedBox(height: 8),
        Text(texto, style: tc(12, c: Colors.white60))
      ],
    ]);

class _CamaraReverso extends StatelessWidget {
  const _CamaraReverso();

  @override
  Widget build(BuildContext context) => Container(
        color: const Color(0xFF0E1526),
        child: Column(children: [
          const _Barra('Escanear cédula', oscura: true, paso: '1 de 2'),
          const SizedBox(height: 26),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Text('Muestra el REVERSO de la cédula',
                textAlign: TextAlign.center,
                style: tc(18, w: FontWeight.w800, c: Colors.white)),
          ),
          const SizedBox(height: 6),
          Text('Se lee sola, no hay que apretar nada',
              style: tc(13, c: Colors.white60)),
          const SizedBox(height: 34),
          const _Marco(leyendo: true, child: _Cedula(reverso: true)),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
                color: Marca.naranja.withValues(alpha: .16),
                borderRadius: BorderRadius.circular(20)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Marca.naranja)),
              const SizedBox(width: 10),
              Text('Leyendo las 3 líneas de abajo…',
                  style: tc(12.5, w: FontWeight.w700, c: Marca.naranja)),
            ]),
          ),
          const SizedBox(height: 28),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 30),
            child: Column(children: [
              _consejo(Icons.wb_sunny_outlined,
                  'Buena luz, sin reflejos sobre la cédula'),
              _consejo(Icons.crop_free_rounded, 'Que la cédula llene el marco'),
              _consejo(Icons.extension_outlined,
                  'Funciona con cédula chilena y de extranjería'),
            ]),
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.only(bottom: 26),
            child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Column(children: [
                    const Icon(Icons.flash_on_rounded, color: Colors.white70),
                    Text('Linterna', style: tc(11.5, c: Colors.white60))
                  ]),
                  Column(children: [
                    const Icon(Icons.keyboard_alt_outlined,
                        color: Colors.white70),
                    Text('Ingresar a mano', style: tc(11.5, c: Colors.white60))
                  ]),
                ]),
          ),
        ]),
      );
}

class _CamaraFrente extends StatelessWidget {
  const _CamaraFrente();

  @override
  Widget build(BuildContext context) => Container(
        color: const Color(0xFF0E1526),
        child: Column(children: [
          const _Barra('Escanear cédula', oscura: true, paso: '2 de 2'),
          Container(
            margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
                color: const Color(0xFF1E9E63).withValues(alpha: .18),
                borderRadius: BorderRadius.circular(12)),
            child: Row(children: [
              const Icon(Icons.check_circle_rounded,
                  color: Color(0xFF4CD08A), size: 20),
              const SizedBox(width: 10),
              Expanded(
                  child: Text('Reverso leído: 12.345.678-5',
                      style: tc(13, w: FontWeight.w700, c: Colors.white))),
            ]),
          ),
          const SizedBox(height: 26),
          Text('Ahora el FRENTE',
              style: tc(18, w: FontWeight.w800, c: Colors.white)),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 30),
            child: Text(
                'Se guarda como documento "Cédula de identidad" en la carpeta del trabajador',
                textAlign: TextAlign.center,
                style: tc(13, c: Colors.white60)),
          ),
          const SizedBox(height: 30),
          const _Marco(child: _Cedula(reverso: false)),
          const SizedBox(height: 18),
          Text('Cédula dentro del marco ✓',
              style: tc(12.5, w: FontWeight.w700, c: const Color(0xFF4CD08A))),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.only(bottom: 30),
            child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Column(children: [
                    const Icon(Icons.photo_library_outlined,
                        color: Colors.white70),
                    Text('Galería', style: tc(11.5, c: Colors.white60))
                  ]),
                  _disparador(),
                  Column(children: [
                    const Icon(Icons.skip_next_rounded, color: Colors.white70),
                    Text('Omitir', style: tc(11.5, c: Colors.white60))
                  ]),
                ]),
          ),
        ]),
      );
}

class _DatosLeidos extends StatelessWidget {
  const _DatosLeidos();

  @override
  Widget build(BuildContext context) {
    Widget dato(String etiqueta, String valor,
            {String? nota, bool ok = true, bool alerta = false}) =>
        Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Marca.linea))),
          child: Row(children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(etiqueta,
                        style: tc(11.5, c: Marca.gris, w: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(valor, style: tc(14.5, w: FontWeight.w700)),
                    if (nota != null)
                      Text(nota,
                          style: tc(11.5,
                              c: alerta
                                  ? Marca.naranja
                                  : const Color(0xFF1E9E63),
                              w: FontWeight.w600)),
                  ]),
            ),
            Icon(ok ? Icons.check_circle_rounded : Icons.error_rounded,
                size: 18, color: ok ? const Color(0xFF1E9E63) : Marca.naranja),
            const SizedBox(width: 6),
            const Icon(Icons.edit_outlined, size: 17, color: Marca.gris),
          ]),
        );
    return Container(
      color: Marca.fondo,
      child: Column(children: [
        const _Barra('Datos de la cédula'),
        Expanded(
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Marca.linea)),
              child: Row(children: [
                Container(
                  width: 92,
                  height: 58,
                  decoration: BoxDecoration(
                      color: const Color(0xFFC7D6E6),
                      borderRadius: BorderRadius.circular(6)),
                  child: const Icon(Icons.badge_outlined,
                      color: Color(0xFF34475E)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Lectura correcta',
                            style: tc(14,
                                w: FontWeight.w800,
                                c: const Color(0xFF1E9E63))),
                        Text('Frente y reverso guardados',
                            style: tc(12, c: Marca.gris)),
                      ]),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 6, 12, 6),
              decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Marca.linea)),
              child: Column(children: [
                dato('RUT', '12.345.678-5',
                    nota: 'Dígito verificador correcto'),
                dato('Nombres', 'Juan Andrés'),
                dato('Apellidos', 'Pérez Soto'),
                dato('Nacionalidad', 'Chilena'),
                dato('Fecha de nacimiento', '12-03-1985', nota: '41 años'),
                dato('Sexo', 'Masculino'),
                dato('N° de documento', '123.456.789'),
                dato('Vence', '14-05-2031', nota: 'Vigente'),
              ]),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: Marca.naranja.withValues(alpha: .08),
                  borderRadius: BorderRadius.circular(12),
                  border:
                      Border.all(color: Marca.naranja.withValues(alpha: .35))),
              child:
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.info_outline_rounded,
                    color: Marca.naranja, size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                      'Si este RUT ya está en RR.HH., se abre su ficha para renovar contrato en vez de crear otra.',
                      style: tc(12, c: Marca.tinta)),
                ),
              ]),
            ),
          ]),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
          color: Colors.white,
          child: Row(children: [
            Expanded(
                flex: 2,
                child: botonBordeUi('Repetir', Icons.refresh_rounded, () {})),
            const SizedBox(width: 10),
            Expanded(
                flex: 3,
                child: botonNaranjaUi(
                    'Usar datos', Icons.arrow_forward_rounded, () {})),
          ]),
        ),
      ]),
    );
  }
}

class _FichaPrellenada extends StatelessWidget {
  const _FichaPrellenada();

  @override
  Widget build(BuildContext context) {
    Widget campo(String etiqueta, String valor,
            {bool leido = false, bool vacio = false}) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 8, 12, 8),
            decoration: BoxDecoration(
              color: leido ? const Color(0xFFF0FAF5) : Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color: leido
                      ? const Color(0xFF9ED9BD)
                      : (vacio
                          ? Marca.naranja.withValues(alpha: .6)
                          : Marca.linea)),
            ),
            child: Row(children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(etiqueta,
                          style: tc(11, c: Marca.gris, w: FontWeight.w600)),
                      Text(vacio ? 'Completar' : valor,
                          style: tc(14,
                              w: FontWeight.w600,
                              c: vacio ? Marca.gris : Marca.tinta)),
                    ]),
              ),
              if (leido)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                      color: const Color(0xFF1E9E63).withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(6)),
                  child: Text('De la cédula',
                      style: tc(10,
                          w: FontWeight.w700, c: const Color(0xFF1E9E63))),
                ),
            ]),
          ),
        );
    return Container(
      color: Marca.fondo,
      child: Column(children: [
        const _Barra('Ingresar trabajador'),
        Expanded(
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Row(children: [
              const AvatarUi('Juan Pérez', radio: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Juan Andrés Pérez Soto',
                          style: tc(15.5, w: FontWeight.w800)),
                      Text('6 datos tomados de la cédula',
                          style: tc(12,
                              c: const Color(0xFF1E9E63), w: FontWeight.w600)),
                    ]),
              ),
            ]),
            const SizedBox(height: 16),
            Text('DATOS BÁSICOS',
                style: tc(11, w: FontWeight.w800, c: Marca.gris, ls: .6)),
            const SizedBox(height: 8),
            campo('Nombres', 'Juan Andrés', leido: true),
            campo('Apellidos', 'Pérez Soto', leido: true),
            campo('RUT', '12.345.678-5', leido: true),
            campo('Nacionalidad', 'Chilena', leido: true),
            campo('Fecha de nacimiento', '12-03-1985', leido: true),
            campo('Sexo', 'Masculino', leido: true),
            campo('Correo', '', vacio: true),
            campo('Dirección', '', vacio: true),
            const SizedBox(height: 6),
            Text('VÍNCULO LABORAL',
                style: tc(11, w: FontWeight.w800, c: Marca.gris, ls: .6)),
            const SizedBox(height: 8),
            campo('Obra asignada', '', vacio: true),
            campo('Cargo', '', vacio: true),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Marca.linea)),
              child: Row(children: [
                const Icon(Icons.folder_outlined, color: Marca.navy, size: 20),
                const SizedBox(width: 10),
                Expanded(
                    child: Text('Cédula de identidad (frente y reverso)',
                        style: tc(12.5, w: FontWeight.w600))),
                const Icon(Icons.check_circle_rounded,
                    color: Color(0xFF1E9E63), size: 18),
              ]),
            ),
          ]),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
          color: Colors.white,
          child: SizedBox(
              width: double.infinity,
              child: botonNaranjaUi(
                  'Guardar trabajador', Icons.check_rounded, () {})),
        ),
      ]),
    );
  }
}
