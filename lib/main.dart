import 'package:flutter/material.dart';
import 'pages/login_page.dart';
import 'pages/document_manager_page.dart';
import 'pages/ingresar_trabajador_page.dart';
import 'pages/contrato_page.dart';
import 'pages/documentos_trabajador_page.dart';
import 'pages/carpeta_personalizada_page.dart';
import 'pages/filtrar_documentos_page.dart';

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
      initialRoute: '/login', // ✅ arranca en login

      routes: {
        '/login': (context) => const LoginPage(),
        '/': (context) => const DocumentManagerPage(),
        '/ingresar': (context) => const IngresarTrabajadorPage(),
        '/contrato': (context) => ContratoPage(
              titulo: 'Contrato',
              nombreCarpeta: 'contrato',
            ),
        '/documentos': (context) => const DocumentosTrabajadorPage(),
        '/carpeta_personalizada': (context) => const CarpetaPersonalizadaPage(),
        '/filtrar': (context) => const FiltrarDocumentosPage(),
      },
    );
  }
}
