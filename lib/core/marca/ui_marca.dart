import 'package:flutter/material.dart';

import 'marca.dart';

/// Piezas comunes del diseño navy/naranja (estilo iPhone) para las pantallas de los módulos.

/// Fondo claro con brillos suaves navy y naranja, como en los mockups.
class FondoMarca extends StatelessWidget {
  const FondoMarca({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(color: Marca.fondo),
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-1, -1),
                  radius: 1.1,
                  colors: [
                    Marca.navy.withValues(alpha: 0.10),
                    Marca.navy.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(1, 1),
                  radius: 0.9,
                  colors: [
                    Marca.naranja.withValues(alpha: 0.10),
                    Marca.naranja.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}

/// Página de módulo con título grande, botón "Atrás" y contenido en lista.
///
/// Usa [children] para una lista con scroll, o [cuerpo] cuando la pantalla
/// ya trae su propio scroll (el encabezado queda fijo arriba).
class PaginaMarca extends StatelessWidget {
  const PaginaMarca({
    super.key,
    required this.titulo,
    this.subtitulo,
    this.acciones = const [],
    this.children,
    this.cuerpo,
    this.alVolver,
    this.botonFlotante,
    this.mostrarVolver = true,
  }) : assert(children != null || cuerpo != null);

  final String titulo;
  final String? subtitulo;
  final List<Widget> acciones;
  final List<Widget>? children;
  final Widget? cuerpo;
  final VoidCallback? alVolver;
  final Widget? botonFlotante;
  final bool mostrarVolver;

  @override
  Widget build(BuildContext context) {
    final encabezado = EncabezadoMarca(
      titulo: titulo,
      subtitulo: subtitulo,
      acciones: acciones,
      alVolver: alVolver,
      mostrarVolver: mostrarVolver,
    );

    return Scaffold(
      backgroundColor: Marca.fondo,
      floatingActionButton: botonFlotante,
      body: FondoMarca(
        child: SafeArea(
          bottom: false,
          child: cuerpo != null
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [encabezado, Expanded(child: cuerpo!)],
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 980),
                    child: ListView(
                      padding: const EdgeInsets.only(bottom: 32),
                      children: [
                        encabezado,
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: children!,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

/// Barra "‹ Atrás" con acciones a la derecha y título grande debajo.
class EncabezadoMarca extends StatelessWidget {
  const EncabezadoMarca({
    super.key,
    required this.titulo,
    this.subtitulo,
    this.acciones = const [],
    this.alVolver,
    this.mostrarVolver = true,
  });

  final String titulo;
  final String? subtitulo;
  final List<Widget> acciones;
  final VoidCallback? alVolver;
  final bool mostrarVolver;

  @override
  Widget build(BuildContext context) {
    final puedeVolver =
        mostrarVolver && (alVolver != null || Navigator.of(context).canPop());
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 12, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 44,
            child: Row(
              children: [
                if (puedeVolver)
                  TextButton.icon(
                    onPressed:
                        alVolver ?? () => Navigator.of(context).maybePop(),
                    style: TextButton.styleFrom(
                      foregroundColor: Marca.navy,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                    ),
                    icon: const Icon(Icons.arrow_back_ios_new, size: 18),
                    label: const Text('Atrás', style: TextStyle(fontSize: 17)),
                  ),
                const Spacer(),
                ...acciones,
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 12, top: 2),
            child: Text(
              titulo,
              style: const TextStyle(
                fontSize: 32,
                height: 1.1,
                fontWeight: FontWeight.w800,
                color: Marca.tinta,
                letterSpacing: -0.6,
              ),
            ),
          ),
          if (subtitulo != null && subtitulo!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 12, top: 6, right: 8),
              child: Text(
                subtitulo!,
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.4,
                  color: Marca.gris,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Tarjeta navy con degradado: el dato principal del módulo.
class HeroMarca extends StatelessWidget {
  const HeroMarca({
    super.key,
    this.etiqueta,
    required this.titulo,
    this.detalle,
    this.icono,
    this.pie,
  });

  final String? etiqueta;
  final String titulo;
  final String? detalle;
  final IconData? icono;
  final Widget? pie;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 18, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Marca.navyClaro, Marca.navy, Marca.navyProfundo],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x401F2E4D),
            blurRadius: 30,
            offset: Offset(0, 14),
          ),
        ],
      ),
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
                    if (etiqueta != null)
                      Text(
                        etiqueta!,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.75),
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    if (etiqueta != null) const SizedBox(height: 4),
                    Text(
                      titulo,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        height: 1.15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                    if (detalle != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        detalle!,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.75),
                          fontSize: 14,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (icono != null) ...[
                const SizedBox(width: 12),
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.18),
                    ),
                  ),
                  child: Icon(icono, color: Marca.naranja, size: 26),
                ),
              ],
            ],
          ),
          if (pie != null) ...[
            const SizedBox(height: 14),
            pie!,
          ],
        ],
      ),
    );
  }
}

/// Píldora blanca translúcida para usar dentro del [HeroMarca].
class PildoraHero extends StatelessWidget {
  const PildoraHero(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        texto,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Tarjeta blanca redondeada.
class TarjetaMarca extends StatelessWidget {
  const TarjetaMarca({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
    this.color = Colors.white,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final radio = BorderRadius.circular(24);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radio,
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F1B1D2E),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: color,
        borderRadius: radio,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Título de sección ("Módulos", "Accesos").
class TituloSeccionMarca extends StatelessWidget {
  const TituloSeccionMarca(this.texto, {super.key, this.detalle});

  final String texto;
  final String? detalle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            texto,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Marca.tinta,
              letterSpacing: -0.3,
            ),
          ),
          if (detalle != null) ...[
            const SizedBox(height: 4),
            Text(
              detalle!,
              style: const TextStyle(
                fontSize: 14,
                height: 1.35,
                color: Marca.gris,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Cuadro de ícono con fondo suave del color dado.
class IconoTinte extends StatelessWidget {
  const IconoTinte(
    this.icono, {
    super.key,
    this.color = Marca.navy,
    this.tamano = 44,
  });

  final IconData icono;
  final Color color;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tamano,
      height: tamano,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(tamano * 0.32),
      ),
      child: Icon(icono, color: color, size: tamano * 0.52),
    );
  }
}

/// Fila de lista: ícono, título, detalle y flecha.
class FilaMarca extends StatelessWidget {
  const FilaMarca({
    super.key,
    required this.icono,
    required this.titulo,
    this.detalle,
    this.color = Marca.navy,
    this.onTap,
    this.extremo,
  });

  final IconData icono;
  final String titulo;
  final String? detalle;
  final Color color;
  final VoidCallback? onTap;
  final Widget? extremo;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TarjetaMarca(
        onTap: onTap,
        padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
        child: Row(
          children: [
            IconoTinte(icono, color: color),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Marca.tinta,
                    ),
                  ),
                  if (detalle != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      detalle!,
                      style: const TextStyle(
                        fontSize: 13.5,
                        height: 1.3,
                        color: Marca.gris,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            extremo ??
                const Icon(Icons.chevron_right_rounded,
                    color: Color(0xFFC5CEDD)),
          ],
        ),
      ),
    );
  }
}

/// Grilla de accesos: dos columnas en teléfono, más en pantallas anchas.
class GrillaMarca extends StatelessWidget {
  const GrillaMarca({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final columnas = c.maxWidth >= 900 ? 4 : (c.maxWidth >= 600 ? 3 : 2);
        const espacio = 12.0;
        final ancho = (c.maxWidth - espacio * (columnas - 1)) / columnas;
        return Wrap(
          spacing: espacio,
          runSpacing: espacio,
          children: [
            for (final h in children) SizedBox(width: ancho, child: h),
          ],
        );
      },
    );
  }
}

/// Acceso en grilla: ícono arriba, título y detalle.
class MosaicoMarca extends StatelessWidget {
  const MosaicoMarca({
    super.key,
    required this.icono,
    required this.titulo,
    this.detalle,
    this.color = Marca.navy,
    this.onTap,
  });

  final IconData icono;
  final String titulo;
  final String? detalle;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return TarjetaMarca(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: SizedBox(
        height: 128,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconoTinte(icono, color: color),
            const Spacer(),
            Text(
              titulo,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 15.5,
                height: 1.2,
                fontWeight: FontWeight.w700,
                color: Marca.tinta,
              ),
            ),
            if (detalle != null) ...[
              const SizedBox(height: 3),
              Text(
                detalle!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  height: 1.3,
                  color: Marca.gris,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Aviso suave (naranja por defecto), como "Asistencia apagada hasta certificar".
class AvisoMarca extends StatelessWidget {
  const AvisoMarca(this.texto, {super.key, this.color = Marca.naranja});

  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        texto,
        style: TextStyle(
          color: Color.lerp(color, Colors.black, 0.35),
          fontSize: 13.5,
          height: 1.35,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

/// Decoración de campo como en el login: gris suave, sin borde, foco naranja.
InputDecoration decoracionCampoMarca({
  String? hint,
  String? label,
  IconData? icono,
  Widget? sufijo,
}) {
  final borde = OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: BorderSide.none,
  );
  return InputDecoration(
    hintText: hint,
    labelText: label,
    hintStyle: const TextStyle(color: Marca.gris),
    labelStyle: const TextStyle(color: Marca.gris),
    prefixIcon: icono == null ? null : Icon(icono, color: Marca.gris),
    suffixIcon: sufijo,
    filled: true,
    fillColor: Marca.campo,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    border: borde,
    enabledBorder: borde,
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: Marca.naranja, width: 1.5),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: Marca.error, width: 1.2),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: Marca.error, width: 1.5),
    ),
  );
}

/// Botón principal navy, alto 54.
class BotonMarca extends StatelessWidget {
  const BotonMarca({
    super.key,
    required this.texto,
    required this.onPressed,
    this.icono,
    this.color = Marca.navy,
  });

  final String texto;
  final VoidCallback? onPressed;
  final IconData? icono;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(17),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icono != null) ...[
              Icon(icono, size: 20),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                texto,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fila de usuario demo (solo se muestra si la app se compiló con DEMO_PIN).
class UsuarioDemoMarca extends StatelessWidget {
  const UsuarioDemoMarca({
    super.key,
    required this.nombre,
    required this.detalle,
    required this.onTap,
    this.icono = Icons.person_outline_rounded,
    this.color = Marca.navy,
  });

  final String nombre;
  final String detalle;
  final VoidCallback onTap;
  final IconData icono;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return FilaMarca(
      icono: icono,
      titulo: nombre,
      detalle: detalle,
      color: color,
      onTap: onTap,
    );
  }
}

/// Pantalla de ingreso a un módulo: título grande, tarjeta con usuario y clave, extras y demo.
class AccesoModuloMarca extends StatelessWidget {
  const AccesoModuloMarca({
    super.key,
    required this.titulo,
    required this.subtitulo,
    required this.icono,
    required this.campos,
    required this.textoBoton,
    required this.alIngresar,
    this.extras = const [],
    this.demo = const [],
  });

  final String titulo;
  final String subtitulo;
  final IconData icono;
  final List<Widget> campos;
  final String textoBoton;
  final VoidCallback alIngresar;
  final List<Widget> extras;
  final List<Widget> demo;

  @override
  Widget build(BuildContext context) {
    return PaginaMarca(
      titulo: titulo,
      children: [
        HeroMarca(
          etiqueta: 'Ingreso al módulo',
          titulo: 'Entra con tu usuario',
          detalle: subtitulo,
          icono: icono,
        ),
        const SizedBox(height: 14),
        TarjetaMarca(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < campos.length; i++) ...[
                if (i > 0) const SizedBox(height: 12),
                campos[i],
              ],
              const SizedBox(height: 16),
              BotonMarca(texto: textoBoton, onPressed: alIngresar),
              ...extras,
            ],
          ),
        ),
        if (demo.isNotEmpty) ...[
          const TituloSeccionMarca(
            'Cuentas demo',
            detalle: 'Toca un perfil para completar el usuario.',
          ),
          ...demo,
        ],
      ],
    );
  }
}
