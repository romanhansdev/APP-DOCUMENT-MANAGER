import 'package:document_manager/core/remoto/arranque_sincronizacion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

// =====================
// PÁGINAS BASE
// =====================
import 'package:document_manager/core/marca/marca.dart';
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
import 'package:document_manager/calidad/pages/levantamientos_page.dart';
import 'package:document_manager/calidad/pages/panel_produccion_page.dart';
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

  static const _colorSeed = Marca.navy;

  ThemeData _buildTheme() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: _colorSeed,
      brightness: Brightness.light,
    ).copyWith(
      primary: Marca.navy,
      onPrimary: Colors.white,
      secondary: Marca.naranja,
      onSecondary: Colors.white,
      tertiary: Marca.naranja,
      surface: Colors.white,
      onSurface: Marca.tinta,
      error: Marca.error,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: const Color(0xFFF3F4F9),
      canvasColor: Colors.white,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: Marca.navy,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: Marca.tinta,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: Marca.linea),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: Marca.navy,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(64, 48),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: Marca.navy,
          foregroundColor: Colors.white,
          minimumSize: const Size(64, 48),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: Marca.navy,
          minimumSize: const Size(64, 48),
          side: const BorderSide(color: Marca.linea),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: Marca.navy),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: Marca.naranja,
        foregroundColor: Colors.white,
      ),
      progressIndicatorTheme:
          const ProgressIndicatorThemeData(color: Marca.naranja),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: Marca.navy,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
        ),
        side: const BorderSide(color: Marca.linea),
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
          borderSide: const BorderSide(color: Color(0xFFE1E4EE)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Color(0xFFE1E4EE)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: Marca.naranja,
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
        headerBackgroundColor: const Color(0xFF1F2E4D),
        headerForegroundColor: Colors.white,
        dividerColor: const Color(0xFFE1E4EE),
        weekdayStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: Color(0xFF6B7084),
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
            return const Color(0xFFB9BDCB);
          }
          if (states.contains(WidgetState.selected)) {
            return Colors.white;
          }
          return const Color(0xFF1B1D2E);
        }),
        dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const Color(0xFF1F2E4D);
          }
          return null;
        }),
        todayForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Colors.white;
          }
          return const Color(0xFF1F2E4D);
        }),
        todayBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const Color(0xFF1F2E4D);
          }
          return const Color(0xFFFDEBDC);
        }),
        yearForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Colors.white;
          }
          return const Color(0xFF1B1D2E);
        }),
        yearBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const Color(0xFF1F2E4D);
          }
          return null;
        }),
        cancelButtonStyle: TextButton.styleFrom(
          foregroundColor: const Color(0xFF6B7084),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
        confirmButtonStyle: TextButton.styleFrom(
          foregroundColor: const Color(0xFF1F2E4D),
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
        '/calidad_levantamientos': (_) => const LevantamientosPage(),
        '/calidad_produccion': (_) => const PanelProduccionPage(),
        '/avance_plano': (_) => const AvancePlanoPage(),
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
