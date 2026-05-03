import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// =======================================================
/// SERVICIO DE GENERACIÓN DE CONTRATO PDF
/// -------------------------------------------------------
/// Responsabilidad:
/// - Construir el documento PDF del contrato
/// - Guardarlo en el directorio de la aplicación
/// - Retornar el archivo generado para persistir su ruta
///
/// Compatible con:
/// - iOS
/// - Android
/// - macOS
/// =======================================================
class ContratoPdfService {
  /// -----------------------------------------------------
  /// GENERAR CONTRATO DE CONSTRUCCIÓN EN PDF
  /// -----------------------------------------------------
  /// Retorna:
  /// - File con path válido para ser almacenado en ContratosData
  ///
  /// Importante:
  /// - El path retornado debe guardarse en archivoPath
  ///   para permitir abrir el contrato posteriormente
  /// -----------------------------------------------------
  static Future<File> generarContratoConstruccionPdf({
    required Map<String, dynamic> data,
  }) async {
    final pdf = pw.Document();

    final now = DateTime.now();
    final fechaFmt = DateFormat('yyyy-MM-dd').format(now);

    // Construcción del contenido textual del contrato
    final bloques = _buildContratoBloques(data);

    // Página principal del documento
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          pw.Text(
            'CONTRATO DE TRABAJO PARA LA CONSTRUCCIÓN',
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 16),

          // Render dinámico de todos los bloques del contrato
          ...bloques.map(
            (texto) => pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 10),
              child: pw.Paragraph(
                text: texto,
                style: const pw.TextStyle(
                  fontSize: 10.5,
                  lineSpacing: 2,
                ),
              ),
            ),
          ),
        ],
      ),
    );

    // Directorio interno de la aplicación
    final dir = await getApplicationDocumentsDirectory();

    // Normalización del RUT para nombre de archivo
    final rut = (data['trab_rut'] ?? 'sin_rut')
        .toString()
        .replaceAll('.', '')
        .replaceAll('-', '');

    // Path final del contrato
    final filePath = '${dir.path}/Contrato_${rut}_$fechaFmt.pdf';

    final file = File(filePath);

    // Escritura física del PDF
    await file.writeAsBytes(await pdf.save());

    // Retorno explícito del archivo generado
    return file;
  }

  /// =====================================================
  /// CONSTRUCCIÓN DE BLOQUES TEXTUALES DEL CONTRATO
  /// -----------------------------------------------------
  /// Cada string representa una cláusula legal completa
  /// =====================================================
  static List<String> _buildContratoBloques(Map<String, dynamic> d) {
    String g(String k) => (d[k] ?? '').toString().trim();

    return [
      '''
En la ciudad de ${g('ciudad_firma')}, a ${g('dia')} días del mes de ${g('mes')} del año ${g('anio')}, entre la Empresa Constructora ${g('empresa_nombre')}, RUT ${g('empresa_rut')}, representada legalmente por ${g('rep_nombre')}, RUT ${g('rep_rut')}, con domicilio en ${g('empresa_domicilio')}, comuna de ${g('empresa_comuna')}, correo electrónico ${g('empresa_email')}, en adelante el empleador, y ${g('trab_nombre')}, RUT ${g('trab_rut')}, de nacionalidad ${g('trab_nacionalidad')}, con domicilio en ${g('trab_domicilio')}, comuna de ${g('trab_comuna')}, región ${g('trab_region')}, correo electrónico ${g('trab_email')}, en adelante el trabajador.
''',

      '''
PRIMERO. El trabajador se desempeñará como ${g('cargo')} en la obra denominada ${g('obra_nombre')}, ubicada en ${g('obra_ubicacion')}, comuna de ${g('obra_comuna')}, ciudad de ${g('ciudad_obra')}.
''',

      '''
SEGUNDO. El empleador pagará por la prestación de servicios del trabajador la suma de:
Por día trabajado: \$${g('pago_dia_num')} (${g('pago_dia_letras')} pesos).
A trato: \$${g('pago_trato_num')} (${g('pago_trato_detalle')}).
''',

      '''
TERCERO. El trabajador estará afiliado al sistema previsional AFP ${g('trab_afp')} y al sistema de salud ${g('trab_salud')}, conforme a la legislación vigente.
''',

      '''
CUARTO. Además de la remuneración señalada, el empleador pagará los siguientes conceptos:
Bono: ${g('bono')}
Incentivos: ${g('incentivos')}
Premios: ${g('premios')}
Gratificación: ${g('gratificacion')}
''',

      '''
QUINTO. La remuneración será pagada el día ${g('dia_pago')}. El trabajador recibirá un adelanto de \$${g('suple_num')} el día ${g('dia_suple')}.
''',

      '''
SEXTO. La jornada de trabajo será la siguiente:
Mañana: desde ${g('jornada_manana')} hasta ${g('jornada_manana_hasta')} horas.
Tarde: desde ${g('jornada_tarde')} hasta ${g('jornada_tarde_hasta')} horas.
Distribuida de lunes a ${g('dias_semana')}, con un descanso de colación de ${g('colacion_horas')} hora(s).
''',

      '''
SÉPTIMO. El presente contrato tendrá una duración de ${g('duracion')}.
''',

      '''
OCTAVO. Para todos los efectos legales, las partes fijan su domicilio en la ciudad de ${g('ciudad_jurisdiccion')}.
''',
    ];
  }
}
