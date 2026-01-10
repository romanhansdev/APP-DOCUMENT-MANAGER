import 'package:flutter/material.dart';

// =====================
// PÁGINAS BASE
// =====================
import 'pages/login_page.dart';
import 'pages/home_page.dart';
import 'pages/rrhh_menu_page.dart';
import 'pages/trabajadores_page.dart';
import 'pages/ingresar_trabajador_page.dart';
import 'pages/editar_trabajador_page.dart';
import 'pages/trabajador_detalle_page.dart';

// =====================
// RRHH / DOCUMENTOS
// =====================
import 'pages/documentos_trabajador_page.dart';
import 'pages/contratos_trabajador_page.dart';
import 'pages/filtrar_documentos_page.dart';
import 'pages/historial_page.dart';
import 'pages/firma_page.dart';
import 'pages/carpeta_personalizada_page.dart';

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
      initialRoute: '/login',

      // =====================
      // RUTAS SIN ARGUMENTOS
      // =====================
      routes: {
        '/login': (_) => const LoginPage(),
        '/home': (_) => const HomePage(),
        '/rrhh': (_) => const RRHHMenuPage(),
        '/trabajadores': (_) => const TrabajadoresPage(),
        '/ingresar_trabajador': (_) => const IngresarTrabajadorPage(),
        '/filtrar_documentos': (_) => const FiltrarDocumentosPage(),
        '/historial': (_) => const HistorialPage(),
        '/firma': (_) => const FirmaPage(),
        '/carpeta_personalizada': (_) => const CarpetaPersonalizadaPage(),
      },

      // =====================
      // RUTAS CON ARGUMENTOS
      // =====================
      onGenerateRoute: (settings) {
        final args = settings.arguments;

        switch (settings.name) {
          // =====================
          // DETALLE DEL TRABAJADOR
          // =====================
          case '/trabajador_detalle':
            if (args is String) {
              return MaterialPageRoute(
                builder: (_) => TrabajadorDetallePage(
                  rutTrabajador: args,
                ),
              );
            }
            break;

          // =====================
          // EDITAR TRABAJADOR
          // =====================
          case '/editar_trabajador':
            if (args is String) {
              return MaterialPageRoute(
                builder: (_) => EditarTrabajadorPage(
                  rut: args,
                ),
              );
            }
            break;

          // =====================
          // DOCUMENTOS DEL TRABAJADOR
          // =====================
          case '/documentos_trabajador':
            if (args is String) {
              return MaterialPageRoute(
                builder: (_) => DocumentosTrabajadorPage(
                  rutTrabajador: args,
                ),
              );
            }
            break;

          // =====================
          // CONTRATOS DEL TRABAJADOR
          // =====================
          case '/contratos_trabajador':
            if (args is String) {
              return MaterialPageRoute(
                builder: (_) => ContratosTrabajadorPage(
                  rutTrabajador: args,
                ),
              );
            }
            break;
        }

        // =====================
        // FALLBACK
        // =====================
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
