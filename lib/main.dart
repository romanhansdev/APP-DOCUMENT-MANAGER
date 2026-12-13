import 'package:document_manager/calidad/pages/levantamientos_page.dart';
import 'package:document_manager/calidad/pages/panel_produccion_page.dart';
import 'package:document_manager/calidad/pages/entregas_page.dart';
import 'package:document_manager/calidad/pages/cuadrillas_page.dart';
import 'package:document_manager/calidad/pages/informes_calidad_page.dart';
import 'package:document_manager/core/marca/tema.dart';
import 'package:document_manager/core/config/edicion.dart';
import 'package:document_manager/core/remoto/arranque_sincronizacion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

// =====================
// PÁGINAS BASE
// =====================
import 'package:document_manager/pages/login_page.dart';
import 'package:document_manager/pages/home_page.dart';
import 'package:document_manager/rr_hh/rrhh_menu_page.dart';
import 'package:document_manager/rr_hh/rrhh_acceso_page.dart';
import 'package:document_manager/rr_hh/trabajadores_page.dart';
import 'package:document_manager/rr_hh/ingresar_trabajador_page.dart';
import 'package:document_manager/rr_hh/editar_trabajador_page.dart';
import 'package:document_manager/rr_hh/trabajador_detalle_page.dart';

// =====================
// RRHH / DOCUMENTOS
// =====================
import 'package:document_manager/rr_hh/documentos_trabajador_page.dart';
import 'package:document_manager/rr_hh/contratos_trabajador_page.dart';
import 'package:document_manager/rr_hh/filtrar_documentos_page.dart';
import 'package:document_manager/pages/historial_page.dart';
import 'package:document_manager/cumplimiento/pages/epp_page.dart';
import 'package:document_manager/cumplimiento/pages/modulo_deshabilitado_page.dart';
import 'package:document_manager/cumplimiento/pages/portal_trabajador_page.dart';
import 'package:document_manager/rr_hh/carpeta_personalizada_page.dart';

// =====================
// CALIDAD
// =====================
import 'package:document_manager/calidad/pages/calidad_page.dart';
import 'package:document_manager/calidad/pages/calidad_acceso_page.dart';
import 'package:document_manager/calidad/pages/calidad_plano_page.dart';
import 'package:document_manager/calidad/pages/casas_page.dart';
import 'package:document_manager/calidad/pages/casa_detalle_page.dart';
import 'package:document_manager/calidad/pages/calidad_espacios_page.dart';
import 'package:document_manager/calidad/pages/calidad_espacio_detalle_page.dart';
import 'package:document_manager/calidad/pages/calidad_galeria_page.dart';
import 'package:document_manager/calidad/pages/calidad_avances_page.dart';
import 'package:document_manager/calidad/pages/calidad_planilla_programacion_page.dart';
import 'package:document_manager/calidad/pages/observaciones_page.dart';
import 'package:document_manager/calidad/pages/partida_plan_detalle_page.dart';
import 'package:document_manager/calidad/pages/proyecto_detalle_page.dart';
import 'package:document_manager/calidad/pages/supervisores_calidad_page.dart';
import 'package:document_manager/calidad/models/casa_model.dart';
import 'package:document_manager/calidad/models/espacios_calidad_model.dart';
import 'package:document_manager/features/avance/presentation/pages/avance_plano_page.dart';

// =====================
// PREVENCIÓN
// =====================
import 'package:document_manager/prevencion/pages/prevencion_menu_page.dart';
import 'package:document_manager/prevencion/pages/riesgos_page.dart';
import 'package:document_manager/prevencion/pages/charlas_seguridad_page.dart';
import 'package:document_manager/prevencion/pages/cargar_charlas_diarias_page.dart';
import 'package:document_manager/prevencion/pages/base_riesgos_page.dart';
import 'package:document_manager/prevencion/pages/gestion_usuarios_prevencion_page.dart';
import 'package:document_manager/prevencion/pages/metricas_seguridad_page.dart';
import 'package:document_manager/prevencion/pages/prevencion_obra_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es_CL');
  Intl.defaultLocale = 'es_CL';
  await iniciarSincronizacion();
  runApp(const ProviderScope(child: DocumentManagerApp()));
}

class DocumentManagerApp extends StatelessWidget {
  const DocumentManagerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Document Manager',
      debugShowCheckedModeBanner: false,
      locale: const Locale('es', 'CL'),
      supportedLocales: const [
        Locale('es', 'CL'),
        Locale('es'),
        Locale('en'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      theme: temaDocumentManager(),
      initialRoute: '/',
      routes: _soloEdicion({
        '/': (_) => const LoginPage(),
        '/login': (_) => const LoginPage(),
        '/home': (_) => const HomePage(),
        '/rrhh': (_) => const RrhhAccesoPage(),
        '/rrhh_panel': (_) => const RRHHMenuPage(),
        '/prevencion': (_) => const PrevencionMenuPage(),
        '/prevencion_obra': (_) => const PrevencionObraPage(),
        '/prevencion_usuarios': (_) => const GestionUsuariosPrevencionPage(),
        '/base_riesgos': (_) => const BaseRiesgosPage(),
        '/metricas_seguridad': (_) => const MetricasSeguridadPage(),
        '/riesgos': (_) => const RiesgosPage(),
        '/charlas_seguridad': (_) => const CharlasSeguridadPage(),
        '/charlas_realizadas': (_) => const CharlasSeguridadPage(
              modo: ModoCharlasSeguridad.historial,
            ),
        '/cargar_charlas_diarias': (_) => const CargarCharlasDiariasPage(),
        '/calidad': (_) => const CalidadAccesoPage(),
        '/calidad_panel': (_) => const CalidadPage(),
        '/calidad_supervisores': (_) => const SupervisoresCalidadPage(),
        '/calidad_casas': (_) => const CasasPage(),
        '/calidad_galeria': (_) => const CalidadGaleriaPage(),
        '/calidad_programacion': (_) => const CalidadPlanillaProgramacionPage(),
        '/calidad_planilla_programacion': (_) =>
            const CalidadPlanillaProgramacionPage(),
        '/avance_plano': (_) => const AvancePlanoPage(),
        '/calidad_produccion': (_) => const PanelProduccionPage(),
        '/calidad_levantamientos': (_) => const LevantamientosPage(),
        '/calidad_entregas': (_) => const EntregasPage(),
        '/calidad_cuadrillas': (_) => const CuadrillasPage(),
        '/calidad_informes': (_) => const InformesCalidadPage(),
        '/trabajadores': (_) => const TrabajadoresPage(),
        // Asistencia y remuneraciones quedan apagadas hasta certificar el
        // sistema de registro de asistencia ante la Dirección del Trabajo.
        '/cargar_asistencia': (_) => const ModuloDeshabilitadoPage(
              titulo: 'Asistencia',
              motivo:
                  'El registro de asistencia se habilitará cuando el sistema esté certificado ante la Dirección del Trabajo.',
            ),
        '/sueldos_planilla': (_) => const ModuloDeshabilitadoPage(
              titulo: 'Sueldos',
              motivo:
                  'La planilla de sueldos usa la asistencia, que está apagada hasta su certificación.',
            ),
        '/ingresar_trabajador': (_) => const IngresarTrabajadorPage(),
        '/filtrar_documentos': (_) => const FiltrarDocumentosPage(),
        '/historial': (_) => const HistorialPage(),
        '/epp': (_) => const EppPage(),
        '/mis_documentos': (_) => const PortalTrabajadorPage(),
        '/carpeta_personalizada': (_) => const CarpetaPersonalizadaPage(),
      }),
      onGenerateRoute: (settings) {
        final args = settings.arguments;

        if (rutaFueraDelMvp(settings.name)) {
          return MaterialPageRoute(builder: (_) => const _FueraDelPiloto());
        }

        switch (settings.name) {
          case '/trabajador_detalle':
            if (args is String) {
              return MaterialPageRoute(
                builder: (_) => TrabajadorDetallePage(
                  rutTrabajador: args,
                ),
              );
            }
            break;

          case '/editar_trabajador':
            if (args is String) {
              return MaterialPageRoute(
                builder: (_) => EditarTrabajadorPage(
                  rut: args,
                ),
              );
            }
            break;

          case '/documentos_trabajador':
            if (args is String) {
              return MaterialPageRoute(
                builder: (_) => DocumentosTrabajadorPage(
                  rutTrabajador: args,
                ),
              );
            }
            break;

          case '/contratos_trabajador':
            if (args is String) {
              return MaterialPageRoute(
                builder: (_) => ContratosTrabajadorPage(
                  rutTrabajador: args,
                ),
              );
            }
            break;

          case '/calidad_casa_detalle':
            if (args is CasaModel) {
              return MaterialPageRoute(
                builder: (_) => const CasaDetallePage(),
                settings: settings,
              );
            }
            break;

          case '/calidad_plano':
            if (args is CasaModel) {
              return MaterialPageRoute(
                builder: (_) => const CalidadPlanoPage(),
                settings: settings,
              );
            }
            break;

          case '/calidad_observaciones':
            if (args is CasaModel) {
              return MaterialPageRoute(
                builder: (_) => const ObservacionesPage(),
                settings: settings,
              );
            }
            break;

          case '/calidad_espacios':
            if (args is CasaModel || args is CalidadEspaciosArgs) {
              return MaterialPageRoute(
                builder: (_) => const CalidadEspaciosPage(),
                settings: settings,
              );
            }
            break;

          case '/calidad_espacio_detalle':
            if (args is EspacioDetalleArgs) {
              return MaterialPageRoute(
                builder: (_) => const CalidadEspacioDetallePage(),
                settings: settings,
              );
            }
            break;

          case '/calidad_avances':
            if (args is TipoVistaAvanceCalidad) {
              return MaterialPageRoute(
                builder: (_) => const CalidadAvancesPage(),
                settings: settings,
              );
            }
            break;

          case '/calidad_partida_plan':
            if (args is PartidaPlanDetalleArgs) {
              return MaterialPageRoute(
                builder: (_) => const PartidaPlanDetallePage(),
                settings: settings,
              );
            }
            break;

          case '/calidad_proyecto_detalle':
            if (args is String) {
              return MaterialPageRoute(
                builder: (_) => const ProyectoDetallePage(),
                settings: settings,
              );
            }
            break;

          case '/avance_plano':
            if (args is int) {
              return MaterialPageRoute(
                builder: (_) => AvancePlanoPage(proyectoId: args),
                settings: settings,
              );
            }
            break;
        }

        return MaterialPageRoute(
          builder: (_) => const Scaffold(
            body: Center(
              child: Text(
                'Ruta no válida',
                style: TextStyle(fontSize: 16),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// En la edición MVP, las rutas fuera del piloto pasan a `onGenerateRoute`,
/// que muestra el aviso en vez del módulo.
Map<String, WidgetBuilder> _soloEdicion(Map<String, WidgetBuilder> rutas) => {
      for (final e in rutas.entries)
        if (!rutaFueraDelMvp(e.key)) e.key: e.value
    };

class _FueraDelPiloto extends StatelessWidget {
  const _FueraDelPiloto();

  @override
  Widget build(BuildContext context) => const ModuloDeshabilitadoPage(
        titulo: 'Este módulo',
        motivo:
            'Calidad y Avance llegan en la siguiente etapa. En el piloto se usan Prevención y RR.HH.',
      );
}
