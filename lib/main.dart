import 'package:flutter/material.dart';

// =====================
// PÁGINAS BASE
// =====================
import 'package:document_manager/pages/login_page.dart';
import 'package:document_manager/pages/home_page.dart';
import 'package:document_manager/rr_hh/rrhh_menu_page.dart';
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
import 'package:document_manager/pages/firma_page.dart';
import 'package:document_manager/rr_hh/carpeta_personalizada_page.dart';

// =====================
// CALIDAD
// =====================
import 'package:document_manager/calidad/pages/calidad_page.dart';
import 'package:document_manager/calidad/pages/calidad_plano_page.dart';
import 'package:document_manager/calidad/pages/casas_page.dart';
import 'package:document_manager/calidad/pages/casa_detalle_page.dart';
import 'package:document_manager/calidad/pages/calidad_espacios_page.dart';
import 'package:document_manager/calidad/pages/calidad_espacio_detalle_page.dart';
import 'package:document_manager/calidad/pages/calidad_galeria_page.dart';
import 'package:document_manager/calidad/pages/calidad_avances_page.dart';
import 'package:document_manager/calidad/pages/calidad_programacion_page.dart';
import 'package:document_manager/calidad/pages/observaciones_page.dart';
import 'package:document_manager/calidad/pages/partida_plan_detalle_page.dart';
import 'package:document_manager/calidad/models/casa_model.dart';
import 'package:document_manager/calidad/models/espacios_calidad_model.dart';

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

void main() {
  runApp(const DocumentManagerApp());
}

class DocumentManagerApp extends StatelessWidget {
  const DocumentManagerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Document Manager',
      debugShowCheckedModeBanner: false,
      initialRoute: '/',
      routes: {
        '/': (_) => const LoginPage(),
        '/login': (_) => const LoginPage(),
        '/home': (_) => const HomePage(),
        '/rrhh': (_) => const RRHHMenuPage(),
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
        '/calidad': (_) => const CalidadPage(),
        '/calidad_casas': (_) => const CasasPage(),
        '/calidad_galeria': (_) => const CalidadGaleriaPage(),
        '/calidad_programacion': (_) => const CalidadProgramacionPage(),
        '/trabajadores': (_) => const TrabajadoresPage(),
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
            if (args is CasaModel) {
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
