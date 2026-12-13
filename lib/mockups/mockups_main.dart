// Maquetas del MVP para revisión. No forman parte de la app: se compilan aparte con
// flutter build web -t lib/mockups/mockups_main.dart --dart-define=EDICION=mvp
// y se abren con ?p=<pantalla>. Usan las mismas piezas de diseño que la app.
import 'package:flutter/material.dart';

import '../core/marca/marca.dart';
import '../core/marca/tema.dart';
import '../core/marca/ui_marca.dart';
import '../pages/home_page.dart';
import 'calidad_mockups.dart';
import 'produccion_pro_mock.dart';
import 'cedula_mock.dart';
import '../rr_hh/cedula/datos_cedula.dart';
import '../rr_hh/cedula/escaner_cedula_page.dart';
import '../rr_hh/ingresar_trabajador_page.dart';
import '../calidad/pages/panel_produccion_page.dart';
import '../calidad/pages/entrega_partida_page.dart';
import '../calidad/pages/cuadrillas_page.dart';
import '../calidad/pages/informes_calidad_page.dart';
import '../calidad/repositories/produccion_repository.dart';
import '../calidad/data/calidad_session.dart';
import '../calidad/pages/calidad_avances_page.dart';
import '../calidad/pages/calidad_galeria_page.dart';
import '../calidad/pages/calidad_page.dart';
import '../calidad/pages/casa_detalle_page.dart';
import '../calidad/pages/observaciones_page.dart';
import '../calidad/repositories/casas_repository.dart';

/// Pantallas actuales de Calidad, tal como están hoy, para comparar.
Widget _actual(String p) {
  final s = CalidadSession.instance;
  if (s.usuariosDemo.isNotEmpty) s.seleccionarUsuario(s.usuariosDemo.first);
  final casa = CasasRepository.instance.todas.first;
  final (Widget pagina, Object? args) = switch (p) {
    'actual_obs' => (const ObservacionesPage(), casa),
    'actual_casa' => (const CasaDetallePage(), casa),
    'actual_avance' => (
        const CalidadAvancesPage(),
        TipoVistaAvanceCalidad.general
      ),
    _ => (const CalidadPage(), null),
  };
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: temaDocumentManager(),
    onGenerateRoute: (st) => MaterialPageRoute(
        builder: (_) => pagina,
        settings: RouteSettings(name: st.name, arguments: args)),
  );
}

/// Lectura de ejemplo para ver las pantallas reales del escáner sin cámara.
ResultadoEscaneoCedula _lecturaEjemplo() {
  String c(String x) => digitoControlMrz(x);
  final l2 = '850312${c('850312')}M310514${c('310514')}CHL12345678<5<';
  final texto =
      '${'INCHL123456789${c('123456789')}'.padRight(30, '<')}\n$l2${c(l2)}\n${'PEREZ<SOTO<<JUAN<ANDRES'.padRight(30, '<')}';
  return ResultadoEscaneoCedula(
    datos: completarConFrente(leerMrz(texto)!, 'PÉREZ SOTO JUAN ANDRÉS'),
    fotoFrentePath: 'frente.jpg',
    fotoReversoPath: 'reverso.jpg',
  );
}

void main() {
  final p = Uri.base.queryParameters['p'] ?? 'inicio';
  if (p == 'real_ingresar') {
    runApp(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: temaDocumentManager(),
      onGenerateRoute: (st) => MaterialPageRoute(
        builder: (_) => const IngresarTrabajadorPage(),
        settings: RouteSettings(arguments: {'cedula': _lecturaEjemplo()}),
      ),
    ));
    return;
  }
  if (p.startsWith('actual_')) {
    runApp(_actual(p));
    return;
  }
  runApp(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: temaDocumentManager(),
    home: switch (p) {
      'panel' => const _PanelObra(),
      'firmas' => const _FirmasPendientes(),
      'charla' => const _CharlaAsistentes(),
      'portal' => const _PortalTrabajador(),
      'levantamiento' => const HojaLevantamientoMock(),
      'produccion' => const PanelProduccionMock(),
      'produccion_pro' => const ProduccionProEscritorio(),
      'produccion_pro_movil' => const ProduccionProMovil(),
      'pro_completa' => const ProduccionPantallaCompleta(),
      'pro_entrega' => const EntregaPartidaMock(),
      'pro_cuadrillas' => const CuadrillasMock(),
      'pro_informes' => const InformesMock(),
      'cedula' => const CedulaFlujoMock(),
      'real_cedula' => const EscanerCedulaPage(usarCamara: false),
      'real_cedula_frente' => EscanerCedulaPage(
          usarCamara: false,
          pasoInicial: PasoEscaneo.frente,
          inicial: _lecturaEjemplo()),
      'real_cedula_revisar' => EscanerCedulaPage(
          usarCamara: false,
          pasoInicial: PasoEscaneo.revisar,
          inicial: _lecturaEjemplo()),
      'real_produccion' => const PanelProduccionPage(),
      'real_entrega' => EntregaPartidaPage(
          registroId: ProduccionRepository.instance.todos
              .firstWhere((r) => r.esExtra)
              .id),
      'real_cuadrillas' => const CuadrillasPage(),
      'real_informes' => const InformesCalidadPage(),
      _ => const HomePage(),
    },
  ));
}

/// Franja de estado de sincronización (nueva).
class FranjaSincronizacion extends StatelessWidget {
  const FranjaSincronizacion(
      {super.key,
      required this.pendientes,
      required this.ultima,
      this.sinSenal = false});

  final int pendientes;
  final String ultima;
  final bool sinSenal;

  @override
  Widget build(BuildContext context) {
    final color = sinSenal ? Marca.naranja : const Color(0xFF1E9E63);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(sinSenal ? Icons.cloud_off_rounded : Icons.cloud_done_rounded,
              color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              sinSenal
                  ? 'Sin señal · $pendientes cambios guardados en el teléfono'
                  : 'Sincronizado · $ultima',
              style: const TextStyle(
                  fontSize: 13,
                  color: Marca.tinta,
                  fontWeight: FontWeight.w600),
            ),
          ),
          if (pendientes > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                  color: color, borderRadius: BorderRadius.circular(10)),
              child: Text('$pendientes',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700)),
            ),
        ],
      ),
    );
  }
}

Widget _estado(String texto, Color color) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12)),
      child: Text(texto,
          style: TextStyle(
              color: color, fontSize: 12, fontWeight: FontWeight.w700)),
    );

const _verde = Color(0xFF1E9E63);

class _PanelObra extends StatelessWidget {
  const _PanelObra();

  @override
  Widget build(BuildContext context) {
    return PaginaMarca(
      titulo: 'Panel de obra',
      subtitulo: 'Juan Pérez · Supervisor',
      children: [
        const FranjaSincronizacion(pendientes: 4, ultima: '', sinSenal: true),
        const SizedBox(height: 14),
        const HeroMarca(
          etiqueta: 'Ñuñoa · Inmobiliaria Demo',
          titulo: 'Edificio Los Aromos',
          detalle: 'Prevencionista: Carla Soto',
          icono: Icons.apartment_outlined,
        ),
        const SizedBox(height: 18),
        const TituloSeccionMarca('Resumen'),
        GrillaMarca(children: [
          MosaicoMarca(
              icono: Icons.groups_outlined,
              titulo: '1',
              detalle: 'Charla de hoy',
              color: Marca.naranja,
              onTap: () {}),
          MosaicoMarca(
              icono: Icons.draw_outlined,
              titulo: '3',
              detalle: 'Firmas pendientes',
              color: Marca.navy,
              onTap: () {}),
        ]),
        const SizedBox(height: 18),
        const TituloSeccionMarca('Módulos de la obra'),
        FilaMarca(
            icono: Icons.record_voice_over_outlined,
            titulo: 'Charla diaria',
            detalle: 'Ejecutar la charla planificada',
            color: Marca.naranja,
            onTap: () {}),
        FilaMarca(
          icono: Icons.draw_outlined,
          titulo: 'Firmas pendientes',
          detalle: 'Charlas y EPP registrados sin señal',
          color: Marca.navy,
          onTap: () {},
          extremo: _estado('3 NUEVO', Marca.naranja),
        ),
        FilaMarca(
            icono: Icons.health_and_safety_outlined,
            titulo: 'Entrega de EPP',
            detalle: 'Comprobante firmado por el trabajador',
            color: _verde,
            onTap: () {}),
        FilaMarca(
            icono: Icons.warning_amber_rounded,
            titulo: 'Riesgos',
            detalle: 'Reportar riesgos y hallazgos',
            color: Marca.error,
            onTap: () {}),
      ],
    );
  }
}

class _FirmasPendientes extends StatelessWidget {
  const _FirmasPendientes();

  @override
  Widget build(BuildContext context) {
    Widget item(String nombre, String rut, String que, String cuando) =>
        TarjetaMarca(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                const IconoTinte(Icons.person_outline, color: Marca.navy),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(nombre,
                            style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                                color: Marca.tinta)),
                        Text(rut,
                            style: const TextStyle(
                                color: Marca.gris, fontSize: 13)),
                      ]),
                ),
                _estado('Pendiente', Marca.naranja),
              ]),
              const SizedBox(height: 10),
              Text('$que · $cuando',
                  style: const TextStyle(color: Marca.tinta, fontSize: 14)),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                    child: BotonMarca(
                        texto: 'Firmar',
                        icono: Icons.key_rounded,
                        onPressed: () {})),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {},
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: const Text('Subir papel'),
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        foregroundColor: Marca.navy),
                  ),
                ),
              ]),
            ],
          ),
        );
    return PaginaMarca(
      titulo: 'Firmas pendientes',
      subtitulo: 'Edificio Los Aromos',
      children: [
        const AvisoMarca(
          'Se registraron sin señal. El trabajador firma con su RUT y clave cuando vuelva la conexión, en este teléfono o en su portal. También puedes subir la foto del registro en papel.',
          color: Marca.navy,
        ),
        const SizedBox(height: 14),
        item('Pedro Muñoz', '12.345.678-5', 'Charla: Trabajo en altura',
            'hoy 08:05'),
        const SizedBox(height: 12),
        item('Luis Rojas', '15.222.333-K', 'Charla: Trabajo en altura',
            'hoy 08:05'),
        const SizedBox(height: 12),
        item('Andrea Díaz', '17.654.321-2', 'Entrega EPP: casco, guantes',
            'ayer 16:40'),
      ],
    );
  }
}

class _CharlaAsistentes extends StatelessWidget {
  const _CharlaAsistentes();

  @override
  Widget build(BuildContext context) {
    Widget fila(String nombre, String rut, Widget estado) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: TarjetaMarca(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(nombre,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, color: Marca.tinta)),
                      Text(rut,
                          style:
                              const TextStyle(color: Marca.gris, fontSize: 13)),
                    ]),
              ),
              estado,
            ]),
          ),
        );
    return PaginaMarca(
      titulo: 'Charla diaria',
      subtitulo: 'Trabajo en altura · hoy 08:00',
      children: [
        const FranjaSincronizacion(pendientes: 2, ultima: '', sinSenal: true),
        const SizedBox(height: 14),
        const HeroMarca(
          etiqueta: 'Asistencia esperada (RR.HH.)',
          titulo: '12 de 14',
          detalle: '9 firmadas · 2 pendientes · 1 en papel',
          icono: Icons.groups_outlined,
          pie: Row(children: [
            PildoraHero('Faltan 2'),
            SizedBox(width: 8),
            PildoraHero('Extras 0'),
          ]),
        ),
        const SizedBox(height: 18),
        const TituloSeccionMarca('Asistentes',
            detalle: 'Desde la lista de la obra en el servidor'),
        fila('Ana Torres', '14.111.222-3', _estado('Firmado', _verde)),
        fila('Pedro Muñoz', '12.345.678-5',
            _estado('Firma pendiente', Marca.naranja)),
        fila('Luis Rojas', '15.222.333-K',
            _estado('Firma pendiente', Marca.naranja)),
        fila('Jorge Vera', '16.000.111-4', _estado('Papel', Marca.navy)),
        fila(
            'Camila Reyes',
            '18.765.432-1',
            TextButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.key_rounded, size: 18),
                label: const Text('Firmar'))),
        const SizedBox(height: 8),
        BotonMarca(
            texto: 'Cerrar charla',
            icono: Icons.check_rounded,
            onPressed: () {}),
        const SizedBox(height: 8),
        const Text(
          'Se puede cerrar con firmas pendientes. El PDF sellado se genera cuando todas estén firmadas o en papel.',
          style: TextStyle(color: Marca.gris, fontSize: 13),
        ),
      ],
    );
  }
}

class _PortalTrabajador extends StatelessWidget {
  const _PortalTrabajador();

  @override
  Widget build(BuildContext context) {
    return PaginaMarca(
      titulo: 'Mis documentos',
      subtitulo: 'Pedro Muñoz · 12.345.678-5',
      children: [
        const HeroMarca(
          etiqueta: 'Por firmar',
          titulo: '2 documentos',
          detalle: 'Firma con tu clave. Te llega copia a tu correo.',
          icono: Icons.draw_outlined,
        ),
        const SizedBox(height: 18),
        const TituloSeccionMarca('Pendientes'),
        FilaMarca(
          icono: Icons.record_voice_over_outlined,
          titulo: 'Charla: Trabajo en altura',
          detalle: 'Hoy 08:05 · Edificio Los Aromos',
          color: Marca.naranja,
          onTap: () {},
          extremo: _estado('Firmar', Marca.naranja),
        ),
        FilaMarca(
          icono: Icons.health_and_safety_outlined,
          titulo: 'Entrega de EPP',
          detalle: 'Ayer 16:40 · casco, guantes',
          color: _verde,
          onTap: () {},
          extremo: _estado('Firmar', Marca.naranja),
        ),
        const SizedBox(height: 18),
        const TituloSeccionMarca('Firmados'),
        FilaMarca(
          icono: Icons.verified_outlined,
          titulo: 'Charla: Orden y aseo',
          detalle: '10 dic · huella SHA-256 verificada',
          color: Marca.navy,
          onTap: () {},
          extremo: _estado('PDF', Marca.navy),
        ),
      ],
    );
  }
}
