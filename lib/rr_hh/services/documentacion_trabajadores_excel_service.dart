import 'dart:typed_data';
import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:excel/excel.dart';
import 'package:intl/intl.dart';

import '../../data/contratos_data.dart';
import '../../data/documentos_trabajador_data.dart';
import '../../data/rrhh_fecha_ingreso_helper.dart';

class DocumentacionTrabajadoresExcelExport {
  const DocumentacionTrabajadoresExcelExport({
    required this.filename,
    required this.bytes,
  });

  final String filename;
  final Uint8List bytes;
}

class DocumentacionTrabajadoresExcelService {
  static DocumentacionTrabajadoresExcelExport build({
    required List<Map<String, dynamic>> trabajadores,
    required String filtroEtiqueta,
  }) {
    final excel = Excel.createExcel();
    final defaultSheet = excel.getDefaultSheet() ?? 'Sheet1';
    excel.rename(defaultSheet, 'Trabajadores');

    final trabajadoresSheet = excel['Trabajadores'];
    final contratosSheet = excel['Contratos y anexos'];
    final documentosSheet = excel['Documentos'];
    final resumenSheet = excel['Resumen'];

    _appendResumen(resumenSheet, trabajadores, filtroEtiqueta);
    _appendTrabajadores(trabajadoresSheet, trabajadores);
    _appendContratos(contratosSheet, trabajadores);
    _appendDocumentos(documentosSheet, trabajadores);

    final bytes = excel.encode();
    if (bytes == null) {
      throw StateError('No se pudo generar el archivo Excel.');
    }

    final fecha = DateFormat('yyyy_MM_dd').format(DateTime.now());
    final slugFiltro = _slug(filtroEtiqueta.isEmpty ? 'todos' : filtroEtiqueta);

    return DocumentacionTrabajadoresExcelExport(
      filename: 'documentacion_trabajadores_${slugFiltro}_$fecha.xlsx',
      bytes: Uint8List.fromList(bytes),
    );
  }

  static void _appendResumen(
    Sheet sheet,
    List<Map<String, dynamic>> trabajadores,
    String filtroEtiqueta,
  ) {
    final totalContratos = trabajadores.fold<int>(
      0,
      (total, trabajador) =>
          total +
          ContratosData.obtenerContratosPorRut(
            (trabajador['rut'] ?? '').toString(),
          ).length,
    );
    final totalDocumentos = trabajadores.fold<int>(
      0,
      (total, trabajador) =>
          total +
          DocumentosTrabajadorData.obtenerDocumentosPorRut(
            (trabajador['rut'] ?? '').toString(),
          ).length,
    );

    sheet.appendRow([
      TextCellValue('Documentacion de trabajadores'),
      TextCellValue(DateFormat('dd-MM-yyyy HH:mm').format(DateTime.now())),
    ]);
    sheet.appendRow([
      TextCellValue('Filtro aplicado'),
      TextCellValue(filtroEtiqueta.isEmpty ? 'Todos' : filtroEtiqueta),
    ]);
    sheet.appendRow([
      TextCellValue('Trabajadores'),
      IntCellValue(trabajadores.length),
    ]);
    sheet.appendRow([
      TextCellValue('Contratos y anexos'),
      IntCellValue(totalContratos),
    ]);
    sheet.appendRow([
      TextCellValue('Documentos cargados'),
      IntCellValue(totalDocumentos),
    ]);
  }

  static void _appendTrabajadores(
    Sheet sheet,
    List<Map<String, dynamic>> trabajadores,
  ) {
    sheet.appendRow([
      TextCellValue('RUT'),
      TextCellValue('Trabajador'),
      TextCellValue('Estado laboral'),
      TextCellValue('Empresa'),
      TextCellValue('Tipo empresa'),
      TextCellValue('Obra'),
      TextCellValue('Cargo'),
      TextCellValue('Fecha ingreso'),
      TextCellValue('Fecha termino'),
      TextCellValue('Motivo finiquito'),
      TextCellValue('Fecha finiquito programada'),
      TextCellValue('Contratos'),
      TextCellValue('Anexos'),
      TextCellValue('Documentos'),
    ]);

    for (final trabajador in trabajadores) {
      final rut = (trabajador['rut'] ?? '').toString();
      final contratos = ContratosData.obtenerContratosPorRut(rut);
      final contratoBase = ContratosData.obtenerContratoBasePreferido(rut);
      final documentos = DocumentosTrabajadorData.obtenerDocumentosPorRut(rut);
      final anexos = contratos.where((item) => item['esAnexo'] == true).length;
      final bases = contratos.where((item) => item['esAnexo'] == false).length;

      sheet.appendRow([
        TextCellValue(rut),
        TextCellValue(_nombreCompleto(trabajador)),
        TextCellValue(
          ContratosData.obtenerDecisionRrhh(rut, trabajador: trabajador),
        ),
        TextCellValue((trabajador['empresa'] ?? '').toString()),
        TextCellValue((trabajador['tipo_empresa'] ?? '').toString()),
        TextCellValue((trabajador['hito'] ?? '').toString()),
        TextCellValue((trabajador['cargo'] ?? '').toString()),
        TextCellValue(_formatFecha(
          resolverFechaIngresoTrabajador(
            trabajador,
            contratoBase: contratoBase,
          ),
        )),
        TextCellValue(_formatFecha(contratoBase?['fechaTermino'])),
        TextCellValue(ContratosData.obtenerMotivoFiniquito(rut)),
        TextCellValue(_formatFecha(
          ContratosData.obtenerFechaFiniquitoProgramada(rut),
        )),
        IntCellValue(bases),
        IntCellValue(anexos),
        IntCellValue(documentos.length),
      ]);
    }
  }

  static void _appendContratos(
    Sheet sheet,
    List<Map<String, dynamic>> trabajadores,
  ) {
    sheet.appendRow([
      TextCellValue('RUT'),
      TextCellValue('Trabajador'),
      TextCellValue('Tipo'),
      TextCellValue('Categoria'),
      TextCellValue('Estado'),
      TextCellValue('Empresa'),
      TextCellValue('Obra'),
      TextCellValue('Fecha inicio'),
      TextCellValue('Fecha termino'),
      TextCellValue('Archivo'),
    ]);

    for (final trabajador in trabajadores) {
      final rut = (trabajador['rut'] ?? '').toString();
      for (final contrato in ContratosData.obtenerContratosPorRut(rut)) {
        sheet.appendRow([
          TextCellValue(rut),
          TextCellValue(_nombreCompleto(trabajador)),
          TextCellValue((contrato['tipo'] ?? '').toString()),
          TextCellValue(contrato['esAnexo'] == true ? 'Anexo' : 'Contrato'),
          TextCellValue((contrato['estado'] ?? '').toString()),
          TextCellValue(
            (contrato['empresa'] ?? trabajador['empresa'] ?? '').toString(),
          ),
          TextCellValue(
            (contrato['hito'] ?? trabajador['hito'] ?? '').toString(),
          ),
          TextCellValue(_formatFecha(contrato['fechaInicio'])),
          TextCellValue(_formatFecha(contrato['fechaTermino'])),
          TextCellValue((contrato['archivoPath'] ?? 'Sin archivo').toString()),
        ]);
      }
    }
  }

  static void _appendDocumentos(
    Sheet sheet,
    List<Map<String, dynamic>> trabajadores,
  ) {
    sheet.appendRow([
      TextCellValue('RUT'),
      TextCellValue('Trabajador'),
      TextCellValue('Tipo documento'),
      TextCellValue('Nombre archivo'),
      TextCellValue('Descripcion'),
      TextCellValue('Fecha carga'),
      TextCellValue('Archivo'),
    ]);

    for (final trabajador in trabajadores) {
      final rut = (trabajador['rut'] ?? '').toString();
      for (final documento
          in DocumentosTrabajadorData.obtenerDocumentosPorRut(rut)) {
        sheet.appendRow([
          TextCellValue(rut),
          TextCellValue(_nombreCompleto(trabajador)),
          TextCellValue((documento['tipoDocumento'] ?? '').toString()),
          TextCellValue((documento['nombreArchivo'] ?? '').toString()),
          TextCellValue((documento['descripcion'] ?? '').toString()),
          TextCellValue(_formatFecha(documento['fechaCarga'])),
          TextCellValue((documento['archivoPath'] ?? 'Sin archivo').toString()),
        ]);
      }
    }
  }

  static String _nombreCompleto(Map<String, dynamic> trabajador) {
    return '${trabajador['nombres'] ?? ''} ${trabajador['apellidos'] ?? ''}'
        .trim();
  }

  static String _formatFecha(dynamic fecha) {
    final parsed = _toDateTime(fecha);
    if (parsed == null) return '-';
    return DateFormat('dd-MM-yyyy').format(parsed);
  }

  static DateTime? _toDateTime(dynamic value) {
    if (value is DateTime) return value;
    if (value is String && value.isNotEmpty) return DateTime.tryParse(value);
    return null;
  }

  static String _slug(String value) {
    return value
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ñ', 'n')
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
  }
}

class DocumentacionTrabajadoresZipExport {
  const DocumentacionTrabajadoresZipExport({
    required this.filename,
    required this.bytes,
  });

  final String filename;
  final Uint8List bytes;
}

class DocumentacionTrabajadoresZipService {
  static const String seccionTodo = 'todo';
  static const String seccionDatos = 'datos';
  static const String seccionDocumentos = 'documentos';
  static const String seccionContratos = 'contratos';
  static const String seccionAnexos = 'anexos';
  static const String seccionFiniquito = 'finiquito';

  static DocumentacionTrabajadoresZipExport build({
    required List<Map<String, dynamic>> trabajadores,
    required String filtroEtiqueta,
    Map<String, Set<String>>? seccionesPorRut,
  }) {
    final archive = Archive();
    final fecha = DateFormat('yyyy_MM_dd').format(DateTime.now());
    final slugFiltro = DocumentacionTrabajadoresExcelService._slug(
      filtroEtiqueta.isEmpty ? 'todos' : filtroEtiqueta,
    );

    archive.addFile(
      _textFile(
        'README_documentacion.txt',
        [
          'Documentacion de trabajadores',
          'Fecha exportacion: ${DateFormat('dd-MM-yyyy HH:mm').format(DateTime.now())}',
          'Filtro aplicado: ${filtroEtiqueta.isEmpty ? 'Todos' : filtroEtiqueta}',
          'Trabajadores: ${trabajadores.length}',
          if (seccionesPorRut != null) 'Modo: seleccion manual por trabajador',
          '',
          'Cada carpeta representa un trabajador y separa datos, documentos personales, contratos, anexos y finiquito cuando aplica.',
        ].join('\n'),
      ),
    );

    for (final trabajador in trabajadores) {
      final rut = (trabajador['rut'] ?? '').toString();
      final nombre = DocumentacionTrabajadoresExcelService._nombreCompleto(
        trabajador,
      );
      final carpeta = '${_folderName(nombre)}_${_folderName(rut)}';
      final secciones = seccionesPorRut?[rut];
      final incluyeTodo = secciones == null || secciones.contains(seccionTodo);
      final incluyeDatos = incluyeTodo || secciones.contains(seccionDatos);
      final incluyeDocumentos =
          incluyeTodo || secciones.contains(seccionDocumentos);
      final incluyeContratos =
          incluyeTodo || secciones.contains(seccionContratos);
      final incluyeAnexos = incluyeTodo || secciones.contains(seccionAnexos);
      final incluyeFiniquito =
          incluyeTodo || secciones.contains(seccionFiniquito);

      if (incluyeDatos) {
        archive.addFile(
          _textFile(
            '$carpeta/00_datos_trabajador/datos_trabajador.txt',
            _buildDatosTrabajador(trabajador),
          ),
        );
      }

      if (incluyeDocumentos) {
        _addDocumentosTrabajador(archive, carpeta, trabajador);
      }
      if (incluyeContratos || incluyeAnexos) {
        _addContratosYAnexos(
          archive,
          carpeta,
          trabajador,
          incluirContratos: incluyeContratos,
          incluirAnexos: incluyeAnexos,
        );
      }

      final finiquito = _buildFiniquitoTxt(trabajador);
      if (incluyeFiniquito && finiquito != null) {
        archive.addFile(
          _textFile('$carpeta/04_finiquito/finiquito.txt', finiquito),
        );
      }
    }

    final encoded = ZipEncoder().encode(archive);
    if (encoded == null) {
      throw StateError('No se pudo generar el paquete documental.');
    }

    return DocumentacionTrabajadoresZipExport(
      filename: 'paquete_documental_${slugFiltro}_$fecha.zip',
      bytes: Uint8List.fromList(encoded),
    );
  }

  static ArchiveFile _textFile(String path, String content) {
    final bytes = utf8.encode(content);
    return ArchiveFile(path, bytes.length, bytes);
  }

  static void _addDocumentosTrabajador(
    Archive archive,
    String carpeta,
    Map<String, dynamic> trabajador,
  ) {
    final rut = (trabajador['rut'] ?? '').toString();
    final documentos = DocumentosTrabajadorData.obtenerDocumentosPorRut(rut);
    const base = '01_documentos_del_trabajador';

    archive.addFile(
      _textFile(
        '$carpeta/$base/manifiesto_documentos.csv',
        _buildDocumentosCsv(trabajador),
      ),
    );

    if (documentos.isEmpty) {
      archive.addFile(
        _textFile(
          '$carpeta/$base/sin_documentos_cargados.txt',
          'Este trabajador no tiene documentos personales cargados en la base local.',
        ),
      );
      return;
    }

    for (var i = 0; i < documentos.length; i++) {
      final documento = documentos[i];
      final tipo = (documento['tipoDocumento'] ?? 'Documento').toString();
      final nombreArchivo =
          (documento['nombreArchivo'] ?? 'documento.txt').toString();
      final subcarpeta = _documentFolder(tipo);
      final nombreSalida =
          '${(i + 1).toString().padLeft(2, '0')}_${_safeFileName(nombreArchivo)}';

      archive.addFile(
        _textFile(
          '$carpeta/$base/$subcarpeta/$nombreSalida',
          _buildDocumentoPlaceholder(documento),
        ),
      );
    }
  }

  static void _addContratosYAnexos(
    Archive archive,
    String carpeta,
    Map<String, dynamic> trabajador, {
    bool incluirContratos = true,
    bool incluirAnexos = true,
  }) {
    final rut = (trabajador['rut'] ?? '').toString();
    final contratos = ContratosData.obtenerContratosPorRut(rut);
    final contratosBase =
        contratos.where((item) => item['esAnexo'] == false).toList();
    final anexos = contratos.where((item) => item['esAnexo'] == true).toList();

    if (incluirContratos) {
      archive.addFile(
        _textFile(
          '$carpeta/02_contratos/manifiesto_contratos.csv',
          _buildContratosCsv(trabajador, incluirAnexos: false),
        ),
      );
    }
    if (incluirAnexos) {
      archive.addFile(
        _textFile(
          '$carpeta/03_anexos/manifiesto_anexos.csv',
          _buildContratosCsv(trabajador, soloAnexos: true),
        ),
      );
    }

    if (!incluirContratos) {
      // Contratos omitidos por seleccion manual.
    } else if (contratosBase.isEmpty) {
      archive.addFile(
        _textFile(
          '$carpeta/02_contratos/sin_contrato_cargado.txt',
          'Este trabajador no tiene contrato base cargado en la base local.',
        ),
      );
    } else {
      for (var i = 0; i < contratosBase.length; i++) {
        final contrato = contratosBase[i];
        final tipo = (contrato['tipo'] ?? 'Contrato').toString();
        archive.addFile(
          _textFile(
            '$carpeta/02_contratos/${(i + 1).toString().padLeft(2, '0')}_${_folderName(tipo)}.txt',
            _buildContratoTxt(contrato, trabajador),
          ),
        );
      }
    }

    if (!incluirAnexos) {
      // Anexos omitidos por seleccion manual.
    } else if (anexos.isEmpty) {
      archive.addFile(
        _textFile(
          '$carpeta/03_anexos/sin_anexos_cargados.txt',
          'Este trabajador no tiene anexos cargados en la base local.',
        ),
      );
    } else {
      for (var i = 0; i < anexos.length; i++) {
        final anexo = anexos[i];
        archive.addFile(
          _textFile(
            '$carpeta/03_anexos/${(i + 1).toString().padLeft(2, '0')}_anexo.txt',
            _buildContratoTxt(anexo, trabajador),
          ),
        );
      }
    }
  }

  static String _buildDatosTrabajador(Map<String, dynamic> trabajador) {
    final rut = (trabajador['rut'] ?? '').toString();
    final contratoBase = ContratosData.obtenerContratoBasePreferido(rut);

    final lines = [
      ['RUT', rut],
      [
        'Trabajador',
        DocumentacionTrabajadoresExcelService._nombreCompleto(trabajador),
      ],
      [
        'Estado laboral',
        ContratosData.obtenerDecisionRrhh(rut, trabajador: trabajador),
      ],
      ['Empresa', (trabajador['empresa'] ?? '').toString()],
      ['Tipo empresa', (trabajador['tipo_empresa'] ?? '').toString()],
      ['Obra', (trabajador['hito'] ?? '').toString()],
      ['Cargo', (trabajador['cargo'] ?? '').toString()],
      [
        'Fecha ingreso',
        DocumentacionTrabajadoresExcelService._formatFecha(
          resolverFechaIngresoTrabajador(
            trabajador,
            contratoBase: contratoBase,
          ),
        ),
      ],
      [
        'Fecha termino',
        DocumentacionTrabajadoresExcelService._formatFecha(
          contratoBase?['fechaTermino'],
        ),
      ],
    ];

    return lines.map((row) => '${row[0]}: ${row[1]}').join('\n');
  }

  static String _buildContratosCsv(
    Map<String, dynamic> trabajador, {
    bool incluirAnexos = true,
    bool soloAnexos = false,
  }) {
    final rut = (trabajador['rut'] ?? '').toString();
    final rows = <List<String>>[
      [
        'rut',
        'trabajador',
        'tipo',
        'categoria',
        'estado',
        'empresa',
        'obra',
        'fecha_inicio',
        'fecha_termino',
        'archivo',
      ],
    ];

    final contratos = ContratosData.obtenerContratosPorRut(rut).where((
      contrato,
    ) {
      final esAnexo = contrato['esAnexo'] == true;
      if (soloAnexos) return esAnexo;
      if (!incluirAnexos) return !esAnexo;
      return true;
    });

    for (final contrato in contratos) {
      rows.add([
        rut,
        DocumentacionTrabajadoresExcelService._nombreCompleto(trabajador),
        (contrato['tipo'] ?? '').toString(),
        contrato['esAnexo'] == true ? 'Anexo' : 'Contrato',
        (contrato['estado'] ?? '').toString(),
        (contrato['empresa'] ?? trabajador['empresa'] ?? '').toString(),
        (contrato['hito'] ?? trabajador['hito'] ?? '').toString(),
        DocumentacionTrabajadoresExcelService._formatFecha(
          contrato['fechaInicio'],
        ),
        DocumentacionTrabajadoresExcelService._formatFecha(
          contrato['fechaTermino'],
        ),
        (contrato['archivoPath'] ?? 'Sin archivo').toString(),
      ]);
    }

    return _toCsv(rows);
  }

  static String _buildContratoTxt(
    Map<String, dynamic> contrato,
    Map<String, dynamic> trabajador,
  ) {
    final rut = (trabajador['rut'] ?? '').toString();
    final esAnexo = contrato['esAnexo'] == true;
    final lines = [
      ['RUT', rut],
      [
        'Trabajador',
        DocumentacionTrabajadoresExcelService._nombreCompleto(trabajador),
      ],
      ['Tipo documento', esAnexo ? 'Anexo' : 'Contrato'],
      ['Tipo contrato', (contrato['tipo'] ?? '').toString()],
      ['Estado', (contrato['estado'] ?? '').toString()],
      [
        'Empresa',
        (contrato['empresa'] ?? trabajador['empresa'] ?? '').toString()
      ],
      ['Obra', (contrato['hito'] ?? trabajador['hito'] ?? '').toString()],
      [
        'Fecha inicio',
        DocumentacionTrabajadoresExcelService._formatFecha(
          contrato['fechaInicio'],
        ),
      ],
      [
        'Fecha termino',
        DocumentacionTrabajadoresExcelService._formatFecha(
          contrato['fechaTermino'],
        ),
      ],
      [
        'Archivo origen',
        (contrato['archivoPath'] ?? 'Sin archivo adjunto').toString()
      ],
    ];

    return lines.map((row) => '${row[0]}: ${row[1]}').join('\n');
  }

  static String _buildDocumentosCsv(Map<String, dynamic> trabajador) {
    final rut = (trabajador['rut'] ?? '').toString();
    final rows = <List<String>>[
      [
        'rut',
        'trabajador',
        'tipo_documento',
        'nombre_archivo',
        'descripcion',
        'fecha_carga',
        'archivo',
      ],
    ];

    for (final documento
        in DocumentosTrabajadorData.obtenerDocumentosPorRut(rut)) {
      rows.add([
        rut,
        DocumentacionTrabajadoresExcelService._nombreCompleto(trabajador),
        (documento['tipoDocumento'] ?? '').toString(),
        (documento['nombreArchivo'] ?? '').toString(),
        (documento['descripcion'] ?? '').toString(),
        DocumentacionTrabajadoresExcelService._formatFecha(
          documento['fechaCarga'],
        ),
        (documento['archivoPath'] ?? 'Sin archivo').toString(),
      ]);
    }

    return _toCsv(rows);
  }

  static String _buildDocumentoTxt(Map<String, dynamic> documento) {
    final lines = [
      ['Tipo documento', (documento['tipoDocumento'] ?? '').toString()],
      ['Nombre archivo', (documento['nombreArchivo'] ?? '').toString()],
      ['Descripcion', (documento['descripcion'] ?? '').toString()],
      [
        'Fecha carga',
        DocumentacionTrabajadoresExcelService._formatFecha(
          documento['fechaCarga'],
        ),
      ],
      [
        'Archivo origen',
        (documento['archivoPath'] ?? 'Sin archivo adjunto').toString()
      ],
    ];

    return lines.map((row) => '${row[0]}: ${row[1]}').join('\n');
  }

  static String _buildDocumentoPlaceholder(Map<String, dynamic> documento) {
    final nombreArchivo = (documento['nombreArchivo'] ?? '').toString();
    return [
      'Archivo documental exportado desde la base RRHH.',
      '',
      _buildDocumentoTxt(documento),
      '',
      'Nota demo: aqui debe ir el binario original de $nombreArchivo cuando el storage productivo este conectado.',
    ].join('\n');
  }

  static String? _buildFiniquitoTxt(Map<String, dynamic> trabajador) {
    final rut = (trabajador['rut'] ?? '').toString();
    final estado = ContratosData.obtenerDecisionRrhh(
      rut,
      trabajador: trabajador,
    );
    final esFiniquito = estado == 'Finiquitado' ||
        estado == 'Finiquito en proceso' ||
        estado == 'Por finiquitar';
    if (!esFiniquito) return null;

    return [
      'RUT: $rut',
      'Trabajador: ${DocumentacionTrabajadoresExcelService._nombreCompleto(trabajador)}',
      'Estado: $estado',
      'Motivo: ${ContratosData.obtenerMotivoFiniquito(rut)}',
      'Fecha programada: ${DocumentacionTrabajadoresExcelService._formatFecha(ContratosData.obtenerFechaFiniquitoProgramada(rut))}',
    ].join('\n');
  }

  static String _toCsv(List<List<String>> rows) {
    return rows
        .map(
          (row) =>
              row.map((value) => '"${value.replaceAll('"', '""')}"').join(','),
        )
        .join('\n');
  }

  static String _folderName(String value) {
    return value
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ñ', 'n')
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
  }

  static String _safeFileName(String value) {
    final cleaned = value
        .trim()
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ñ', 'n')
        .replaceAll(RegExp(r'[^a-z0-9._-]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');

    if (cleaned.isEmpty) return 'documento.txt';
    return cleaned.contains('.') ? cleaned : '$cleaned.txt';
  }

  static String _documentFolder(String tipo) {
    final normalized = tipo.toLowerCase();
    if (normalized.contains('personal')) return 'cedula_identidad';
    if (normalized.contains('antecedente')) return 'antecedentes';
    if (normalized.contains('afp')) return 'certificados_afp';
    if (normalized.contains('fonasa') || normalized.contains('salud')) {
      return 'certificados_salud';
    }
    if (normalized.contains('residencia')) return 'residencia';
    if (normalized.contains('finiquito')) return 'finiquitos';
    if (normalized.contains('laboral')) return 'documentos_laborales';
    return 'otros_documentos';
  }
}
