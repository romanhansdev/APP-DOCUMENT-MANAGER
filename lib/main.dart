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
import 'package:document_manager/rr_hh/cargar_asistencia_page.dart';
import 'package:document_manager/rr_hh/sueldos_planilla_page.dart';
import 'package:document_manager/pages/historial_page.dart';
import 'package:document_manager/pages/firma_page.dart';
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
import 'package:document_manager/prevencion/pages/ast_page.dart';
import 'package:document_manager/prevencion/pages/base_riesgos_page.dart';
import 'package:document_manager/prevencion/pages/gestion_usuarios_prevencion_page.dart';
import 'package:document_manager/prevencion/pages/inspecciones_reportes_page.dart';
import 'package:document_manager/prevencion/pages/metricas_seguridad_page.dart';
import 'package:document_manager/prevencion/pages/prevencion_obra_page.dart';
import 'package:document_manager/prevencion/pages/programa_preventivo_page.dart';
import 'package:document_manager/prevencion/pages/protocolos_minsal_page.dart';
import 'package:document_manager/prevencion/pages/zonas_restringidas_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es_CL');
  Intl.defaultLocale = 'es_CL';
  runApp(const ProviderScope(child: DocumentManagerApp()));
}

class DocumentManagerApp extends StatelessWidget {
  const DocumentManagerApp({super.key});

  static const _colorSeed = Color(0xFF2B5876);

  ThemeData _buildTheme() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: _colorSeed,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: const Color(0xFFF4F7FB),
      canvasColor: Colors.white,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: Color(0xFF274055),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Color(0xFFD7E1EA)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Color(0xFFD7E1EA)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: Color(0xFF2B5876),
            width: 1.5,
          ),
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
        ),
        headerBackgroundColor: const Color(0xFF2B5876),
        headerForegroundColor: Colors.white,
        dividerColor: const Color(0xFFDCE6EF),
        weekdayStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: Color(0xFF5C6E80),
        ),
        dayStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        yearStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        dayForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return const Color(0xFFB7C4D1);
          }
          if (states.contains(WidgetState.selected)) {
            return Colors.white;
          }
          return const Color(0xFF22313F);
        }),
        dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const Color(0xFF2B5876);
          }
          return null;
        }),
        todayForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Colors.white;
          }
          return const Color(0xFF2B5876);
        }),
        todayBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const Color(0xFF2B5876);
          }
          return const Color(0xFFDCE9F4);
        }),
        yearForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Colors.white;
          }
          return const Color(0xFF22313F);
        }),
        yearBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const Color(0xFF2B5876);
          }
          return null;
        }),
        cancelButtonStyle: TextButton.styleFrom(
          foregroundColor: const Color(0xFF5B6E80),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
        confirmButtonStyle: TextButton.styleFrom(
          foregroundColor: const Color(0xFF2B5876),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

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
      theme: _buildTheme(),
      initialRoute: '/',
      routes: {
        '/': (_) => const LoginPage(),
        '/login': (_) => const LoginPage(),
        '/home': (_) => const HomePage(),
        '/rrhh': (_) => const RrhhAccesoPage(),
        '/rrhh_panel': (_) => const RRHHMenuPage(),
        '/prevencion': (_) => const PrevencionMenuPage(),
        '/prevencion_obra': (_) => const PrevencionObraPage(),
        '/prevencion_usuarios': (_) => const GestionUsuariosPrevencionPage(),
        '/base_riesgos': (_) => const BaseRiesgosPage(),
        '/ast': (_) => const AstPage(),
        '/metricas_seguridad': (_) => const MetricasSeguridadPage(),
        '/protocolos_minsal': (_) => const ProtocolosMinsalPage(),
        '/programa_preventivo': (_) => const ProgramaPreventivoPage(),
        '/riesgos': (_) => const RiesgosPage(),
        '/charlas_seguridad': (_) => const CharlasSeguridadPage(),
        '/inspecciones_reportes': (_) => const InspeccionesReportesPage(),
        '/zonas_restringidas': (_) => const ZonasRestringidasPage(),
        '/calidad': (_) => const CalidadAccesoPage(),
        '/calidad_panel': (_) => const CalidadPage(),
        '/calidad_supervisores': (_) => const SupervisoresCalidadPage(),
        '/calidad_casas': (_) => const CasasPage(),
        '/calidad_galeria': (_) => const CalidadGaleriaPage(),
        '/calidad_programacion': (_) => const CalidadPlanillaProgramacionPage(),
        '/calidad_planilla_programacion': (_) =>
            const CalidadPlanillaProgramacionPage(),
        '/avance_plano': (_) => const AvancePlanoPage(),
        '/trabajadores': (_) => const TrabajadoresPage(),
        '/cargar_asistencia': (_) => const CargarAsistenciaPage(),
        '/sueldos_planilla': (_) => const SueldosPlanillaPage(),
        '/ingresar_trabajador': (_) => const IngresarTrabajadorPage(),
        '/filtrar_documentos': (_) => const FiltrarDocumentosPage(),
        '/historial': (_) => const HistorialPage(),
        '/firma': (_) => const FirmaPage(),
        '/carpeta_personalizada': (_) => const CarpetaPersonalizadaPage(),
      },
      onGenerateRoute: (settings) {
        final args = settings.arguments;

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
