import 'package:flutter/material.dart';

import '../core/platform/binary_file_exporter.dart';
import '../data/contratos_data.dart';
import '../data/documentos_trabajador_data.dart';
import '../data/historial_busquedas_data.dart';
import '../data/rrhh_fecha_ingreso_helper.dart';
import '../data/trabajadores_data.dart';
import 'rrhh_ui.dart';
import 'services/documentacion_trabajadores_excel_service.dart';
import 'package:document_manager/core/marca/marca.dart';

class FiltrarDocumentosPage extends StatefulWidget {
  const FiltrarDocumentosPage({super.key});

  @override
  State<FiltrarDocumentosPage> createState() => _FiltrarDocumentosPageState();
}

class _FiltrarDocumentosPageState extends State<FiltrarDocumentosPage> {
  final TextEditingController _busquedaController = TextEditingController();
  final TextEditingController _rutController = TextEditingController();
  bool _exportandoExcel = false;
  bool _exportandoZip = false;
  bool _exportandoSeleccion = false;
  bool _busquedaEjecutada = false;
  final Set<String> _resultadosSeleccionados = <String>{};

  void _registrarAperturaResultado(_ResultadoFiltro resultado) {
    if (resultado.ruta != '/trabajador_detalle') {
      return;
    }
    final rut = resultado.argumentos.toString();
    final trabajador = TrabajadoresData.obtenerPorRut(rut);
    if (trabajador == null) {
      return;
    }
    final nombreCompleto =
        '${trabajador['nombres'] ?? ''} ${trabajador['apellidos'] ?? ''}'
            .trim();
    final estado = ContratosData.obtenerDecisionRrhh(
      rut,
      trabajador: trabajador,
    );
    final obra = (trabajador['hito'] ?? '').toString();
    HistorialBusquedasData.registrarTrabajadorConsultado(
      rut: rut,
      nombreCompleto: nombreCompleto,
      estado: estado,
      obra: obra,
      origen: 'Documentacion de trabajadores',
    );
  }

  static const List<String> _categorias = [
    'Trabajador',
    'Todo',
    'Contrato',
    'Anexo',
    'Finiquito',
    'Documento del trabajador',
  ];

  static const List<String> _estados = [
    'Todos',
    'Vigente',
    'Finiquito en proceso',
    'Finiquitado',
    'Por finiquitar',
    'Por renovar',
    'Vencido',
  ];

  String _categoriaSeleccionada = 'Trabajador';
  String _estadoSeleccionado = 'Todos';
  String _obraSeleccionada = 'Todas las obras';
  DateTime? _fechaIngresoDesde;
  DateTime? _fechaIngresoHasta;

  @override
  void initState() {
    super.initState();
    _busquedaController.addListener(_aplicarFiltros);
    _rutController.addListener(_aplicarFiltros);
  }

  @override
  void dispose() {
    _busquedaController.removeListener(_aplicarFiltros);
    _rutController.removeListener(_aplicarFiltros);
    _busquedaController.dispose();
    _rutController.dispose();
    super.dispose();
  }

  void _aplicarFiltros() {
    if (!mounted) return;
    setState(() {});
  }

  void _buscarAhora() {
    final resultados = _construirResultados();
    if (_tieneFiltrosActivos()) {
      HistorialBusquedasData.registrarBusqueda(
        categoria: _categoriaSeleccionada,
        resumen: _construirResumenBusqueda(),
        cantidadResultados: resultados.length,
        termino: _busquedaController.text,
        rut: _rutController.text,
        estado: _estadoSeleccionado == 'Todos' ? null : _estadoSeleccionado,
        fechaDesde: _fechaIngresoDesde,
        fechaHasta: _fechaIngresoHasta,
      );
    }
    setState(() {});
  }

  bool _tieneFiltrosActivos() {
    return _busquedaController.text.trim().isNotEmpty ||
        _rutController.text.trim().isNotEmpty ||
        _estadoSeleccionado != 'Todos' ||
        _obraSeleccionada != 'Todas las obras' ||
        _categoriaSeleccionada != 'Trabajador' ||
        _fechaIngresoDesde != null ||
        _fechaIngresoHasta != null;
  }

  String _construirResumenBusqueda() {
    final partes = <String>[];
    final termino = _busquedaController.text.trim();
    final rut = _rutController.text.trim();

    partes.add(_categoriaSeleccionada);

    if (termino.isNotEmpty) {
      partes.add('texto: $termino');
    }
    if (rut.isNotEmpty) {
      partes.add('RUT: $rut');
    }
    if (_estadoSeleccionado != 'Todos') {
      partes.add('estado: $_estadoSeleccionado');
    }
    if (_obraSeleccionada != 'Todas las obras') {
      partes.add('obra: $_obraSeleccionada');
    }
    if (_fechaIngresoDesde != null || _fechaIngresoHasta != null) {
      final desde = _fechaIngresoDesde == null
          ? '-'
          : _formatearFecha(_fechaIngresoDesde);
      final hasta = _fechaIngresoHasta == null
          ? '-'
          : _formatearFecha(_fechaIngresoHasta);
      partes.add('ingreso: $desde a $hasta');
    }

    return partes.join(' · ');
  }

  List<_ResultadoFiltro> _construirResultados() {
    final termino = _busquedaController.text.trim().toLowerCase();
    final rutBuscado = _rutController.text.trim().toLowerCase();
    final trabajadores = TrabajadoresData.obtenerTrabajadores();
    final resultados = <_ResultadoFiltro>[];

    for (final trabajador in trabajadores) {
      final rut = (trabajador['rut'] ?? '').toString();
      final nombres = (trabajador['nombres'] ?? '').toString();
      final apellidos = (trabajador['apellidos'] ?? '').toString();
      final nombreCompleto = '$nombres $apellidos'.trim();
      final empresa = (trabajador['empresa'] ?? '').toString();
      final estadoTrabajador = ContratosData.obtenerDecisionRrhh(
        rut,
        trabajador: trabajador,
      );
      final obra = (trabajador['hito'] ?? '').toString();
      final contratoBase = ContratosData.obtenerContratoBasePreferido(rut);
      final fechaIngreso = resolverFechaIngresoTrabajador(
        trabajador,
        contratoBase: contratoBase,
      );

      if (!_cumpleFiltroRangoFecha(fechaIngreso)) continue;
      if (!_coincideRut(rutBuscado, rut)) continue;
      if (!_coincideEstado(estadoTrabajador)) continue;
      if (!_coincideObra(obra)) continue;

      if (_coincideCategoria('Trabajador') &&
          _coincideTexto(
            termino,
            [nombreCompleto, rut, empresa, estadoTrabajador, obra],
          )) {
        resultados.add(
          _ResultadoFiltro(
            categoria: 'Trabajador',
            titulo: nombreCompleto,
            subtitulo: 'RUT: $rut\nIngreso: ${_formatearFecha(fechaIngreso)}'
                '\nEmpresa: $empresa${obra.isEmpty ? '' : '\nObra: $obra'}',
            estado: estadoTrabajador,
            estadoTrabajador: estadoTrabajador,
            rut: rut,
            seccionExportacion: DocumentacionTrabajadoresZipService.seccionTodo,
            ruta: '/trabajador_detalle',
            argumentos: rut,
          ),
        );
      }

      final contratos = ContratosData.obtenerContratosPorRut(rut);

      for (final contrato
          in contratos.where((item) => item['esAnexo'] == false)) {
        final tipo = (contrato['tipo'] ?? 'Contrato').toString();
        final estado = (contrato['estado'] ?? 'Sin estado').toString();
        final hito = (contrato['hito'] ?? trabajador['hito'] ?? '').toString();
        final fechaInicio = _parseFecha(contrato['fechaInicio']);

        if (!_cumpleFiltroRangoFecha(fechaInicio)) continue;
        if (!_coincideEstado(estado)) continue;

        if (_coincideCategoria('Contrato') &&
            _coincideTexto(
              termino,
              [nombreCompleto, rut, tipo, estado, empresa, hito],
            )) {
          resultados.add(
            _ResultadoFiltro(
              categoria: 'Contrato',
              titulo: '$tipo - $nombreCompleto',
              subtitulo: 'RUT: $rut\nIngreso: ${_formatearFecha(fechaInicio)}'
                  '\nEmpresa: $empresa${hito.isEmpty ? '' : '\nObra: $hito'}',
              estado: estado,
              estadoTrabajador: estadoTrabajador,
              rut: rut,
              seccionExportacion:
                  DocumentacionTrabajadoresZipService.seccionContratos,
              ruta: '/contratos_trabajador',
              argumentos: rut,
            ),
          );
        }
      }

      for (final anexo in contratos.where((item) => item['esAnexo'] == true)) {
        final estado = (anexo['estado'] ?? 'Sin estado').toString();
        final inicio = _parseFecha(anexo['fechaInicio']);
        final terminoAnexo = _parseFecha(anexo['fechaTermino']);

        if (!_cumpleFiltroRangoFecha(inicio)) continue;
        if (!_coincideEstado(estado)) continue;

        if (_coincideCategoria('Anexo') &&
            _coincideTexto(
              termino,
              [
                nombreCompleto,
                rut,
                estado,
                _formatearFecha(inicio),
                _formatearFecha(terminoAnexo),
                empresa,
              ],
            )) {
          resultados.add(
            _ResultadoFiltro(
              categoria: 'Anexo',
              titulo: 'Anexo - $nombreCompleto',
              subtitulo: 'RUT: $rut\nDesde ${_formatearFecha(inicio)} '
                  'hasta ${_formatearFecha(terminoAnexo)}',
              estado: estado,
              estadoTrabajador: estadoTrabajador,
              rut: rut,
              seccionExportacion:
                  DocumentacionTrabajadoresZipService.seccionAnexos,
              ruta: '/contratos_trabajador',
              argumentos: rut,
            ),
          );
        }
      }

      final esFlujoFiniquito = estadoTrabajador == 'Finiquitado' ||
          estadoTrabajador == 'Finiquito en proceso' ||
          estadoTrabajador == 'Por finiquitar';
      if (esFlujoFiniquito && _coincideCategoria('Finiquito')) {
        final fechaFiniquito =
            ContratosData.obtenerFechaFiniquitoProgramada(rut) ??
                _parseFecha(contratoBase?['fechaTermino']);
        final motivo = ContratosData.obtenerMotivoFiniquito(rut);
        if (_coincideTexto(
          termino,
          [
            nombreCompleto,
            rut,
            empresa,
            obra,
            estadoTrabajador,
            motivo,
            _formatearFecha(fechaFiniquito),
          ],
        )) {
          resultados.add(
            _ResultadoFiltro(
              categoria: 'Finiquito',
              titulo: 'Finiquito - $nombreCompleto',
              subtitulo: 'RUT: $rut'
                  '\nEmpresa: $empresa${obra.isEmpty ? '' : '\nObra: $obra'}'
                  '\nFecha: ${_formatearFecha(fechaFiniquito)}'
                  '${motivo.isEmpty ? '' : '\nMotivo: $motivo'}',
              estado: estadoTrabajador,
              estadoTrabajador: estadoTrabajador,
              rut: rut,
              seccionExportacion:
                  DocumentacionTrabajadoresZipService.seccionFiniquito,
              ruta: '/documentos_trabajador',
              argumentos: rut,
            ),
          );
        }
      }
    }

    for (final documento in DocumentosTrabajadorData.obtenerTodos()) {
      final rut = (documento['rutTrabajador'] ?? '').toString();
      if (!_coincideRut(rutBuscado, rut)) continue;

      final trabajador = TrabajadoresData.obtenerPorRut(rut);
      if (trabajador == null) continue;
      final obra = (trabajador['hito'] ?? '').toString();
      if (!_coincideObra(obra)) continue;

      final estadoTrabajador = ContratosData.obtenerDecisionRrhh(
        rut,
        trabajador: trabajador,
      );
      if (!_coincideEstado(estadoTrabajador)) continue;

      final fechaIngreso = resolverFechaIngresoTrabajador(trabajador);
      if (!_cumpleFiltroRangoFecha(fechaIngreso)) continue;

      final nombreCompleto =
          '${trabajador['nombres'] ?? ''} ${trabajador['apellidos'] ?? ''}'
              .trim();
      final tipo = (documento['tipoDocumento'] ?? 'Documento').toString();
      final nombreArchivo =
          (documento['nombreArchivo'] ?? 'Documento').toString();
      final descripcion = (documento['descripcion'] ?? '').toString();
      final fecha = _parseFecha(documento['fechaCarga']);

      if (_coincideCategoria('Documento del trabajador') &&
          _coincideTexto(
            termino,
            [
              nombreCompleto,
              rut,
              tipo,
              nombreArchivo,
              descripcion,
              _formatearFecha(fecha),
            ],
          )) {
        resultados.add(
          _ResultadoFiltro(
            categoria: 'Documento del trabajador',
            titulo: '$tipo - $nombreCompleto',
            subtitulo:
                'RUT: $rut\nArchivo: $nombreArchivo${descripcion.isEmpty ? '' : '\n$descripcion'}',
            estado: 'Cargado el ${_formatearFecha(fecha)}',
            estadoTrabajador: estadoTrabajador,
            rut: rut,
            seccionExportacion:
                DocumentacionTrabajadoresZipService.seccionDocumentos,
            ruta: '/documentos_trabajador',
            argumentos: rut,
          ),
        );
      }
    }

    return resultados;
  }

  List<Map<String, dynamic>> _trabajadoresFiltradosParaExportar() {
    final termino = _busquedaController.text.trim().toLowerCase();
    final rutBuscado = _rutController.text.trim().toLowerCase();
    final trabajadores = <Map<String, dynamic>>[];

    for (final trabajador in TrabajadoresData.obtenerTrabajadores()) {
      final rut = (trabajador['rut'] ?? '').toString();
      final nombres = (trabajador['nombres'] ?? '').toString();
      final apellidos = (trabajador['apellidos'] ?? '').toString();
      final nombreCompleto = '$nombres $apellidos'.trim();
      final empresa = (trabajador['empresa'] ?? '').toString();
      final obra = (trabajador['hito'] ?? '').toString();
      final cargo = (trabajador['cargo'] ?? '').toString();
      final estado = ContratosData.obtenerDecisionRrhh(
        rut,
        trabajador: trabajador,
      );
      final contratoBase = ContratosData.obtenerContratoBasePreferido(rut);
      final fechaIngreso = resolverFechaIngresoTrabajador(
        trabajador,
        contratoBase: contratoBase,
      );

      if (!_cumpleFiltroRangoFecha(fechaIngreso)) continue;
      if (!_coincideRut(rutBuscado, rut)) continue;
      if (!_coincideEstado(estado)) continue;
      if (!_coincideObra(obra)) continue;
      if (!_coincideTrabajadorConCategoria(rut, estado)) continue;
      if (!_coincideTexto(
        termino,
        [nombreCompleto, rut, empresa, obra, cargo, estado],
      )) {
        continue;
      }

      trabajadores.add(trabajador);
    }

    return trabajadores;
  }

  bool _coincideTrabajadorConCategoria(String rut, String estado) {
    switch (_categoriaSeleccionada) {
      case 'Contrato':
        return ContratosData.obtenerContratosPorRut(rut)
            .any((item) => item['esAnexo'] == false);
      case 'Anexo':
        return ContratosData.obtenerContratosPorRut(rut)
            .any((item) => item['esAnexo'] == true);
      case 'Finiquito':
        return estado == 'Finiquitado' ||
            estado == 'Finiquito en proceso' ||
            estado == 'Por finiquitar';
      case 'Documento del trabajador':
        return DocumentosTrabajadorData.obtenerDocumentosPorRut(rut).isNotEmpty;
      default:
        return true;
    }
  }

  _ResumenDocumental _construirResumenDocumental(
    List<Map<String, dynamic>> trabajadores,
  ) {
    var finiquitados = 0;
    var enProceso = 0;
    var contratos = 0;
    var anexos = 0;
    var documentos = 0;

    for (final trabajador in trabajadores) {
      final rut = (trabajador['rut'] ?? '').toString();
      final estado = ContratosData.obtenerDecisionRrhh(
        rut,
        trabajador: trabajador,
      );
      if (estado == 'Finiquitado') {
        finiquitados++;
      }
      if (estado == 'Finiquito en proceso' || estado == 'Por finiquitar') {
        enProceso++;
      }

      final contratosTrabajador = ContratosData.obtenerContratosPorRut(rut);
      contratos +=
          contratosTrabajador.where((item) => item['esAnexo'] == false).length;
      anexos +=
          contratosTrabajador.where((item) => item['esAnexo'] == true).length;
      documentos +=
          DocumentosTrabajadorData.obtenerDocumentosPorRut(rut).length;
    }

    return _ResumenDocumental(
      trabajadores: trabajadores.length,
      finiquitados: finiquitados,
      finiquitosEnProceso: enProceso,
      contratos: contratos,
      anexos: anexos,
      documentos: documentos,
    );
  }

  List<_ResultadoFiltro> _resultadosSeleccionadosVisibles(
    List<_ResultadoFiltro> resultados,
  ) {
    return resultados
        .where((resultado) =>
            _resultadosSeleccionados.contains(resultado.selectionKey))
        .toList();
  }

  void _alternarResultadoSeleccionado(_ResultadoFiltro resultado) {
    setState(() {
      if (_resultadosSeleccionados.contains(resultado.selectionKey)) {
        _resultadosSeleccionados.remove(resultado.selectionKey);
      } else {
        _resultadosSeleccionados.add(resultado.selectionKey);
      }
    });
  }

  void _seleccionarResultadosVisibles(List<_ResultadoFiltro> resultados) {
    setState(() {
      for (final resultado in resultados) {
        _resultadosSeleccionados.add(resultado.selectionKey);
      }
    });
  }

  void _limpiarSeleccion() {
    setState(_resultadosSeleccionados.clear);
  }

  Map<String, Set<String>> _construirSeccionesSeleccionadas(
    List<_ResultadoFiltro> seleccionados,
  ) {
    final secciones = <String, Set<String>>{};

    for (final resultado in seleccionados) {
      final rut = resultado.rut;
      final actuales = secciones.putIfAbsent(
        rut,
        () => <String>{DocumentacionTrabajadoresZipService.seccionDatos},
      );

      if (resultado.seccionExportacion ==
          DocumentacionTrabajadoresZipService.seccionTodo) {
        actuales
          ..clear()
          ..add(DocumentacionTrabajadoresZipService.seccionTodo);
        continue;
      }

      if (!actuales.contains(DocumentacionTrabajadoresZipService.seccionTodo)) {
        actuales.add(resultado.seccionExportacion);
      }
    }

    return secciones;
  }

  Future<void> _descargarSeleccionados(
    List<_ResultadoFiltro> resultados,
  ) async {
    if (_exportandoSeleccion) return;

    final seleccionados = _resultadosSeleccionadosVisibles(resultados);
    if (seleccionados.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecciona al menos un trabajador o documento.'),
        ),
      );
      return;
    }

    final ruts = seleccionados.map((resultado) => resultado.rut).toSet();
    final trabajadores = TrabajadoresData.obtenerTrabajadores()
        .where(
            (trabajador) => ruts.contains((trabajador['rut'] ?? '').toString()))
        .toList();

    setState(() => _exportandoSeleccion = true);
    try {
      final export = DocumentacionTrabajadoresZipService.build(
        trabajadores: trabajadores,
        filtroEtiqueta: 'seleccion_${seleccionados.length}_items',
        seccionesPorRut: _construirSeccionesSeleccionadas(seleccionados),
      );
      await exportBinaryFile(
        bytes: export.bytes,
        filename: export.filename,
        mimeType: 'application/zip',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Seleccion exportada: ${export.filename}')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo exportar la seleccion documental.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _exportandoSeleccion = false);
      }
    }
  }

  Future<void> _exportarExcelDocumentacion() async {
    if (_exportandoExcel) return;

    final trabajadores = _trabajadoresFiltradosParaExportar();
    if (trabajadores.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No hay trabajadores para exportar con estos filtros.'),
        ),
      );
      return;
    }

    setState(() => _exportandoExcel = true);
    try {
      final export = DocumentacionTrabajadoresExcelService.build(
        trabajadores: trabajadores,
        filtroEtiqueta: _construirResumenBusqueda(),
      );
      await exportBinaryFile(
        bytes: export.bytes,
        filename: export.filename,
        mimeType:
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Listado exportado: ${export.filename}')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo exportar la documentacion a Excel.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _exportandoExcel = false);
      }
    }
  }

  Future<void> _prepararPaqueteDocumental() async {
    if (_exportandoZip) return;

    final trabajadores = _trabajadoresFiltradosParaExportar();
    if (trabajadores.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('No hay trabajadores para empaquetar con estos filtros.'),
        ),
      );
      return;
    }

    setState(() => _exportandoZip = true);
    try {
      final export = DocumentacionTrabajadoresZipService.build(
        trabajadores: trabajadores,
        filtroEtiqueta: _construirResumenBusqueda(),
      );
      await exportBinaryFile(
        bytes: export.bytes,
        filename: export.filename,
        mimeType: 'application/zip',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Paquete exportado: ${export.filename}')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo preparar el paquete documental.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _exportandoZip = false);
      }
    }
  }

  List<_AlertaFiniquito> _obtenerAlertasFiniquito() {
    final hoy = DateTime.now();
    final limite = hoy.add(const Duration(days: 45));
    final alertas = <_AlertaFiniquito>[];

    for (final trabajador in TrabajadoresData.obtenerTrabajadores()) {
      final rut = (trabajador['rut'] ?? '').toString();
      final contrato = ContratosData.obtenerContratoBasePreferido(rut);
      if (contrato == null) continue;

      final estado = ContratosData.obtenerDecisionRrhh(
        rut,
        trabajador: trabajador,
      );
      if (estado == 'Finiquitado') continue;

      final fechaTermino = ContratosData.obtenerFechaFiniquitoProgramada(rut) ??
          _parseFecha(contrato['fechaTermino']);
      if (fechaTermino == null) continue;

      final terminaPronto =
          !_soloFecha(fechaTermino).isAfter(_soloFecha(limite));
      final yaVencio = _soloFecha(fechaTermino).isBefore(_soloFecha(hoy)) ||
          _mismoDia(fechaTermino, hoy);

      if (!terminaPronto &&
          estado != 'Finiquito en proceso' &&
          estado != 'Por finiquitar') {
        continue;
      }

      final nombres = (trabajador['nombres'] ?? '').toString();
      final apellidos = (trabajador['apellidos'] ?? '').toString();
      final nombreCompleto = '$nombres $apellidos'.trim();
      final diasRestantes =
          _soloFecha(fechaTermino).difference(_soloFecha(hoy)).inDays;

      alertas.add(
        _AlertaFiniquito(
          rut: rut,
          nombreCompleto: nombreCompleto,
          empresa: (trabajador['empresa'] ?? '').toString(),
          obra: (trabajador['hito'] ?? contrato['hito'] ?? '').toString(),
          estado: estado,
          fechaTermino: fechaTermino,
          diasRestantes: diasRestantes,
          esUrgente: yaVencio ||
              estado == 'Finiquito en proceso' ||
              estado == 'Por finiquitar',
        ),
      );
    }

    alertas.sort((a, b) => a.fechaTermino.compareTo(b.fechaTermino));
    return alertas;
  }

  bool _coincideCategoria(String categoriaResultado) {
    return _categoriaSeleccionada == 'Todo' ||
        _categoriaSeleccionada == categoriaResultado;
  }

  bool _coincideTexto(String termino, List<String> valores) {
    if (termino.isEmpty) return true;
    final terminoNormalizado = _normalizarTexto(termino);
    return valores.any(
      (valor) => _normalizarTexto(valor).contains(terminoNormalizado),
    );
  }

  bool _coincideRut(String rutBuscado, String rutReal) {
    if (rutBuscado.isEmpty) return true;
    return rutReal.toLowerCase().contains(rutBuscado);
  }

  bool _coincideEstado(String estado) {
    if (_estadoSeleccionado == 'Todos') return true;
    if (_estadoSeleccionado == estado) return true;
    if (_estadoSeleccionado == 'Vencido' && estado == 'Por renovar') {
      return true;
    }
    return false;
  }

  bool _coincideObra(String obra) {
    return _obraSeleccionada == 'Todas las obras' ||
        _normalizarTexto(obra) == _normalizarTexto(_obraSeleccionada);
  }

  String _normalizarTexto(String valor) {
    return valor
        .trim()
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ü', 'u')
        .replaceAll('ñ', 'n');
  }

  bool _cumpleFiltroRangoFecha(DateTime? fecha) {
    if (fecha == null) {
      return _fechaIngresoDesde == null && _fechaIngresoHasta == null;
    }

    final fechaNormalizada = _soloFecha(fecha);
    if (_fechaIngresoDesde != null &&
        fechaNormalizada.isBefore(_soloFecha(_fechaIngresoDesde!))) {
      return false;
    }
    if (_fechaIngresoHasta != null &&
        fechaNormalizada.isAfter(_soloFecha(_fechaIngresoHasta!))) {
      return false;
    }
    return true;
  }

  DateTime _soloFecha(DateTime fecha) {
    return DateTime(fecha.year, fecha.month, fecha.day);
  }

  bool _mismoDia(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  DateTime? _parseFecha(dynamic fecha) {
    if (fecha is DateTime) return fecha;
    if (fecha is String && fecha.isNotEmpty) return DateTime.tryParse(fecha);
    return null;
  }

  String _formatearFecha(dynamic fecha) {
    final fechaParseada = _parseFecha(fecha);
    if (fechaParseada == null) return '-';
    return fechaParseada.toLocal().toString().split(' ')[0];
  }

  Future<void> _seleccionarFecha({required bool desde}) async {
    final fechaActual = desde ? _fechaIngresoDesde : _fechaIngresoHasta;
    final seleccion = await showDatePicker(
      context: context,
      initialDate: fechaActual ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (seleccion == null) return;

    setState(() {
      if (desde) {
        _fechaIngresoDesde = seleccion;
      } else {
        _fechaIngresoHasta = seleccion;
      }
    });
  }

  void _limpiarFiltros() {
    setState(() {
      _busquedaController.clear();
      _rutController.clear();
      _estadoSeleccionado = 'Todos';
      _obraSeleccionada = 'Todas las obras';
      _fechaIngresoDesde = null;
      _fechaIngresoHasta = null;
      _categoriaSeleccionada = 'Trabajador';
      _busquedaEjecutada = false;
      _resultadosSeleccionados.clear();
    });
  }

  Color _colorCategoria(String categoria) {
    switch (categoria) {
      case 'Trabajador':
        return Marca.navy;
      case 'Contrato':
        return Marca.navy;
      case 'Anexo':
        return Marca.navyClaro;
      case 'Finiquito':
        return Colors.redAccent;
      case 'Documento del trabajador':
        return Colors.blueGrey;
      default:
        return Colors.grey;
    }
  }

  Color _colorEstado(String estado) {
    if (estado.contains('Vigente')) return Colors.green;
    if (estado.contains('Finiquito en proceso')) return Colors.orange;
    if (estado.contains('Por finiquitar')) return Colors.orange;
    if (estado.contains('Por renovar')) return Marca.navy;
    if (estado.contains('Finiquitado')) return Colors.red;
    if (estado.contains('Vencido')) return Colors.redAccent;
    if (estado.contains('Cargado')) return Colors.blueGrey;
    return Colors.grey;
  }

  @override
  Widget build(BuildContext context) {
    final resultados =
        _busquedaEjecutada ? _construirResultados() : <_ResultadoFiltro>[];
    final alertas = _obtenerAlertasFiniquito();
    final obrasDisponibles = [
      'Todas las obras',
      ...TrabajadoresData.obtenerObrasDisponibles(),
    ];
    final trabajadoresExportables = _busquedaEjecutada
        ? _trabajadoresFiltradosParaExportar()
        : <Map<String, dynamic>>[];
    final resumenGeneral = _construirResumenDocumental(
      TrabajadoresData.obtenerTrabajadores(),
    );
    final resumenFiltrado =
        _construirResumenDocumental(trabajadoresExportables);
    final seleccionadosVisibles = _resultadosSeleccionadosVisibles(resultados);

    return Scaffold(
      appBar: RrhhUi.appBar('Documentacion de trabajadores'),
      backgroundColor: RrhhUi.background,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _panelResumenDocumental(resumenGeneral),
          const SizedBox(height: 16),
          _accesosRapidosDocumentacion(),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: RrhhUi.cardDecoration(),
            child: Column(
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _categoriaSeleccionada,
                  decoration: RrhhUi.inputDecoration(
                    'Carpeta documental',
                    icon: Icons.tune_rounded,
                  ),
                  items: _categorias
                      .map(
                        (categoria) => DropdownMenuItem(
                          value: categoria,
                          child: Text(categoria),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _categoriaSeleccionada = value);
                  },
                ),
                const SizedBox(height: 10),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Trabajadores, contratos, anexos, finiquitos y documentos alojados por carpeta.',
                    style: TextStyle(
                      fontSize: 12,
                      color: RrhhUi.textMuted,
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _obraSeleccionada,
                  decoration: RrhhUi.inputDecoration(
                    'Obra de la empresa',
                    icon: Icons.apartment_rounded,
                  ),
                  items: obrasDisponibles
                      .map(
                        (obra) => DropdownMenuItem(
                          value: obra,
                          child: Text(obra),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _obraSeleccionada = value);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _busquedaController,
                  decoration: RrhhUi.inputDecoration(
                    'Nombre, empresa, cargo o archivo',
                    icon: Icons.search_rounded,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _rutController,
                  decoration: RrhhUi.inputDecoration(
                    'Filtrar por RUT',
                    icon: Icons.badge_outlined,
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _estadoSeleccionado,
                  decoration: RrhhUi.inputDecoration(
                    'Estado',
                    icon: Icons.flag_outlined,
                  ),
                  items: _estados
                      .map(
                        (estado) => DropdownMenuItem(
                          value: estado,
                          child: Text(estado),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _estadoSeleccionado = value);
                  },
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final compact = constraints.maxWidth < 720;
                    if (compact) {
                      return Column(
                        children: [
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () => _seleccionarFecha(desde: true),
                              style: RrhhUi.secondaryButtonStyle,
                              icon: const Icon(Icons.calendar_today),
                              label: Text(
                                _fechaIngresoDesde == null
                                    ? 'Ingreso desde'
                                    : _formatearFecha(_fechaIngresoDesde),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () => _seleccionarFecha(desde: false),
                              style: RrhhUi.secondaryButtonStyle,
                              icon: const Icon(Icons.event),
                              label: Text(
                                _fechaIngresoHasta == null
                                    ? 'Ingreso hasta'
                                    : _formatearFecha(_fechaIngresoHasta),
                              ),
                            ),
                          ),
                        ],
                      );
                    }

                    return Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _seleccionarFecha(desde: true),
                            style: RrhhUi.secondaryButtonStyle,
                            icon: const Icon(Icons.calendar_today),
                            label: Text(
                              _fechaIngresoDesde == null
                                  ? 'Ingreso desde'
                                  : _formatearFecha(_fechaIngresoDesde),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _seleccionarFecha(desde: false),
                            style: RrhhUi.secondaryButtonStyle,
                            icon: const Icon(Icons.event),
                            label: Text(
                              _fechaIngresoHasta == null
                                  ? 'Ingreso hasta'
                                  : _formatearFecha(_fechaIngresoHasta),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final compact = constraints.maxWidth < 880;
                    if (compact) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ElevatedButton.icon(
                            onPressed: _buscarAhora,
                            style: RrhhUi.primaryButtonStyle,
                            icon: const Icon(Icons.search_rounded),
                            label: const Text('Buscar'),
                          ),
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: _limpiarFiltros,
                              icon: const Icon(Icons.refresh),
                              label: const Text('Limpiar filtros'),
                            ),
                          ),
                        ],
                      );
                    }

                    return Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _buscarAhora,
                            style: RrhhUi.primaryButtonStyle,
                            icon: const Icon(Icons.search_rounded),
                            label: const Text('Buscar'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        TextButton.icon(
                          onPressed: _limpiarFiltros,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Limpiar filtros'),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 12),
                _accionesExportacion(resumenFiltrado),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    resultados.isEmpty
                        ? _busquedaEjecutada
                            ? 'Sin coincidencias con los filtros actuales.'
                            : 'Realiza una busqueda para ver trabajadores.'
                        : 'Coincidencias encontradas: ${resultados.length}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: RrhhUi.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '${resultados.length} resultado(s)',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: RrhhUi.textPrimary,
            ),
          ),
          if (resultados.isNotEmpty) ...[
            const SizedBox(height: 10),
            _barraSeleccionResultados(
              resultados: resultados,
              seleccionados: seleccionadosVisibles.length,
            ),
          ],
          const SizedBox(height: 12),
          if (resultados.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 36),
              child: Center(
                child: Text(
                  _busquedaEjecutada
                      ? 'No se encontraron coincidencias para el filtro actual.'
                      : 'Realiza una nueva busqueda para mostrar trabajadores.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.grey),
                ),
              ),
            )
          else
            ...resultados.map((resultado) {
              final colorCategoria = _colorCategoria(resultado.categoria);
              final colorEstado = _colorEstado(resultado.estado);
              final colorEstadoTrabajador =
                  _colorEstado(resultado.estadoTrabajador);
              final seleccionado = _resultadosSeleccionados.contains(
                resultado.selectionKey,
              );

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: RrhhUi.cardDecoration(),
                child: ListTile(
                  onTap: () {
                    _registrarAperturaResultado(resultado);
                    Navigator.pushNamed(
                      context,
                      resultado.ruta,
                      arguments: resultado.argumentos,
                    );
                  },
                  leading: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Checkbox(
                        value: seleccionado,
                        onChanged: (_) =>
                            _alternarResultadoSeleccionado(resultado),
                      ),
                      CircleAvatar(
                        backgroundColor: colorCategoria.withValues(alpha: 0.12),
                        child: Icon(
                          resultado.icono,
                          color: colorCategoria,
                        ),
                      ),
                    ],
                  ),
                  title: Text(resultado.titulo),
                  subtitle: Text(resultado.subtitulo),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        resultado.estadoTrabajador,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: colorEstadoTrabajador,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        resultado.categoria == 'Documento del trabajador'
                            ? resultado.estado
                            : resultado.categoria,
                        style: TextStyle(
                          fontSize: 12,
                          color: colorEstado,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          if (alertas.isNotEmpty) ...[
            const SizedBox(height: 16),
            _panelAlertas(alertas),
          ],
        ],
      ),
    );
  }

  Widget _panelResumenDocumental(_ResumenDocumental resumen) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: RrhhUi.cardDecoration(
        color: RrhhUi.surfaceSoft,
        highlighted: true,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 760;
          final cards = [
            _metricCard(
              icon: Icons.groups_rounded,
              label: 'Trabajadores',
              value: resumen.trabajadores.toString(),
              color: Marca.navy,
            ),
            _metricCard(
              icon: Icons.assignment_turned_in_rounded,
              label: 'Finiquitados',
              value: resumen.finiquitados.toString(),
              color: Colors.redAccent,
            ),
            _metricCard(
              icon: Icons.pending_actions_rounded,
              label: 'En proceso',
              value: resumen.finiquitosEnProceso.toString(),
              color: Colors.orange,
            ),
            _metricCard(
              icon: Icons.folder_copy_rounded,
              label: 'Docs.',
              value: resumen.totalRespaldos.toString(),
              color: Colors.blueGrey,
            ),
          ];

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Documentacion de trabajadores',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: RrhhUi.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Base documental conectada por trabajador, empresa, obra, contrato, anexo y finiquito.',
                style: TextStyle(color: RrhhUi.textMuted, height: 1.35),
              ),
              const SizedBox(height: 14),
              if (compact)
                Column(
                  children: cards
                      .map(
                        (card) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: card,
                        ),
                      )
                      .toList(),
                )
              else
                Row(
                  children: cards
                      .map(
                        (card) => Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(right: 10),
                            child: card,
                          ),
                        ),
                      )
                      .toList(),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _barraSeleccionResultados({
    required List<_ResultadoFiltro> resultados,
    required int seleccionados,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: RrhhUi.border),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 760;
          final info = Text(
            seleccionados == 0
                ? 'Marca trabajadores o documentos para descargar solo esa seleccion.'
                : '$seleccionados seleccionado(s) para ZIP documental.',
            style: const TextStyle(
              color: RrhhUi.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          );
          final actions = Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => _seleccionarResultadosVisibles(resultados),
                icon: const Icon(Icons.select_all_rounded, size: 18),
                label: const Text('Seleccionar visibles'),
              ),
              OutlinedButton.icon(
                onPressed: seleccionados == 0 ? null : _limpiarSeleccion,
                icon: const Icon(Icons.clear_rounded, size: 18),
                label: const Text('Limpiar'),
              ),
              ElevatedButton.icon(
                onPressed: seleccionados == 0 || _exportandoSeleccion
                    ? null
                    : () => _descargarSeleccionados(resultados),
                style: RrhhUi.primaryButtonStyle.copyWith(
                  minimumSize: const WidgetStatePropertyAll(Size(0, 42)),
                  padding: const WidgetStatePropertyAll(
                    EdgeInsets.symmetric(horizontal: 14),
                  ),
                ),
                icon: _exportandoSeleccion
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.archive_rounded, size: 18),
                label: Text(
                  _exportandoSeleccion
                      ? 'Preparando...'
                      : 'Descargar seleccionados',
                ),
              ),
            ],
          );

          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                info,
                const SizedBox(height: 10),
                actions,
              ],
            );
          }

          return Row(
            children: [
              Expanded(child: info),
              actions,
            ],
          );
        },
      ),
    );
  }

  Widget _metricCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      constraints: const BoxConstraints(minHeight: 74),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: RrhhUi.border),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: color.withValues(alpha: 0.12),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: RrhhUi.textPrimary,
                  ),
                ),
                Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: RrhhUi.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _accesosRapidosDocumentacion() {
    final accesos = [
      (
        label: 'Todos',
        icon: Icons.groups_rounded,
        categoria: 'Trabajador',
        estado: 'Todos',
      ),
      (
        label: 'Finiquitados',
        icon: Icons.assignment_turned_in_rounded,
        categoria: 'Finiquito',
        estado: 'Finiquitado',
      ),
      (
        label: 'Finiquitos en proceso',
        icon: Icons.pending_actions_rounded,
        categoria: 'Finiquito',
        estado: 'Finiquito en proceso',
      ),
      (
        label: 'Por finiquitar',
        icon: Icons.event_busy_rounded,
        categoria: 'Finiquito',
        estado: 'Por finiquitar',
      ),
      (
        label: 'Por renovar',
        icon: Icons.autorenew_rounded,
        categoria: 'Trabajador',
        estado: 'Por renovar',
      ),
      (
        label: 'Con anexos',
        icon: Icons.attach_file_rounded,
        categoria: 'Anexo',
        estado: 'Todos',
      ),
      (
        label: 'Documentos',
        icon: Icons.folder_open_rounded,
        categoria: 'Documento del trabajador',
        estado: 'Todos',
      ),
    ];

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: accesos.map((acceso) {
        final seleccionado = _categoriaSeleccionada == acceso.categoria &&
            _estadoSeleccionado == acceso.estado;
        final total = _contarAccesoRapido(
          categoria: acceso.categoria,
          estado: acceso.estado,
        );
        return FilterChip(
          selected: seleccionado,
          avatar: Icon(
            acceso.icon,
            size: 18,
            color: seleccionado ? Colors.white : RrhhUi.primaryDark,
          ),
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(acceso.label),
              const SizedBox(width: 6),
              _contadorChip(total, seleccionado),
            ],
          ),
          selectedColor: RrhhUi.primary,
          checkmarkColor: Colors.white,
          labelStyle: TextStyle(
            color: seleccionado ? Colors.white : RrhhUi.textPrimary,
            fontWeight: FontWeight.w600,
          ),
          backgroundColor: Colors.white,
          side: const BorderSide(color: RrhhUi.border),
          onSelected: (_) {
            setState(() {
              _busquedaController.clear();
              _rutController.clear();
              _fechaIngresoDesde = null;
              _fechaIngresoHasta = null;
              _categoriaSeleccionada = acceso.categoria;
              _estadoSeleccionado = acceso.estado;
              _busquedaEjecutada = true;
              _resultadosSeleccionados.clear();
            });
          },
        );
      }).toList(),
    );
  }

  int _contarAccesoRapido({
    required String categoria,
    required String estado,
  }) {
    var total = 0;

    for (final trabajador in TrabajadoresData.obtenerTrabajadores()) {
      final rut = (trabajador['rut'] ?? '').toString();
      final obra = (trabajador['hito'] ?? '').toString();
      if (!_coincideObra(obra)) {
        continue;
      }
      final estadoTrabajador = ContratosData.obtenerDecisionRrhh(
        rut,
        trabajador: trabajador,
      );

      if (estado != 'Todos' &&
          estadoTrabajador != estado &&
          !(estado == 'Vencido' && estadoTrabajador == 'Por renovar')) {
        continue;
      }

      switch (categoria) {
        case 'Contrato':
          if (ContratosData.obtenerContratosPorRut(rut)
              .any((item) => item['esAnexo'] == false)) {
            total++;
          }
          break;
        case 'Anexo':
          if (ContratosData.obtenerContratosPorRut(rut)
              .any((item) => item['esAnexo'] == true)) {
            total++;
          }
          break;
        case 'Finiquito':
          if (estadoTrabajador == 'Finiquitado' ||
              estadoTrabajador == 'Finiquito en proceso' ||
              estadoTrabajador == 'Por finiquitar') {
            total++;
          }
          break;
        case 'Documento del trabajador':
          if (DocumentosTrabajadorData.obtenerDocumentosPorRut(rut)
              .isNotEmpty) {
            total++;
          }
          break;
        case 'Trabajador':
        default:
          total++;
      }
    }

    return total;
  }

  Widget _contadorChip(int total, bool seleccionado) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: seleccionado
            ? Colors.white.withValues(alpha: 0.18)
            : RrhhUi.surfaceSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        total.toString(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: seleccionado ? Colors.white : RrhhUi.primaryDark,
        ),
      ),
    );
  }

  Widget _accionesExportacion(_ResumenDocumental resumen) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 760;
        final excelButton = ElevatedButton.icon(
          onPressed: _exportandoExcel ? null : _exportarExcelDocumentacion,
          style: RrhhUi.primaryButtonStyle,
          icon: _exportandoExcel
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.download_rounded),
          label: Text(
            _exportandoExcel ? 'Descargando...' : 'Descargar Excel filtrado',
          ),
        );
        final packageButton = OutlinedButton.icon(
          onPressed: resumen.trabajadores == 0 || _exportandoZip
              ? null
              : _prepararPaqueteDocumental,
          style: RrhhUi.secondaryButtonStyle,
          icon: _exportandoZip
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.archive_rounded),
          label: Text(
            _exportandoZip ? 'Preparando...' : 'Descargar ZIP documental',
          ),
        );

        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              excelButton,
              const SizedBox(height: 10),
              packageButton,
            ],
          );
        }

        return Row(
          children: [
            Expanded(child: excelButton),
            const SizedBox(width: 12),
            Expanded(child: packageButton),
          ],
        );
      },
    );
  }

  Widget _panelAlertas(List<_AlertaFiniquito> alertas) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: RrhhUi.cardDecoration(
        color: const Color(0xFFFFF6E9),
        highlighted: true,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Proximos finiquitos',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Si, esto es practico y muchas apps RRHH lo usan para anticipar cierres de contrato y no dejar trabajadores sin gestion.',
            style: TextStyle(color: Colors.black87),
          ),
          const SizedBox(height: 12),
          ...alertas.take(4).map(
                (alerta) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    onTap: () {
                      HistorialBusquedasData.registrarTrabajadorConsultado(
                        rut: alerta.rut,
                        nombreCompleto: alerta.nombreCompleto,
                        estado: alerta.estado,
                        obra: alerta.obra,
                        origen: 'Alerta de finiquito',
                      );
                      Navigator.pushNamed(
                        context,
                        '/trabajador_detalle',
                        arguments: alerta.rut,
                      );
                    },
                    leading: CircleAvatar(
                      backgroundColor: alerta.esUrgente
                          ? Colors.orange.withValues(alpha: 0.16)
                          : Marca.navyClaro.withValues(alpha: 0.12),
                      child: Icon(
                        alerta.esUrgente ? Icons.warning_amber : Icons.schedule,
                        color: alerta.esUrgente ? Colors.orange : Marca.navyClaro,
                      ),
                    ),
                    title: Text(alerta.nombreCompleto),
                    subtitle: Text(
                      'Termino: ${_formatearFecha(alerta.fechaTermino)}'
                      '${alerta.obra.isEmpty ? '' : '\nObra: ${alerta.obra}'}',
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          alerta.estado,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: _colorEstado(alerta.estado),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          alerta.diasRestantes < 0
                              ? 'Atrasado ${alerta.diasRestantes.abs()} d'
                              : '${alerta.diasRestantes} d',
                          style: TextStyle(
                            fontSize: 12,
                            color: alerta.esUrgente
                                ? Colors.orange
                                : Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _ResultadoFiltro {
  final String categoria;
  final String titulo;
  final String subtitulo;
  final String estado;
  final String estadoTrabajador;
  final String rut;
  final String seccionExportacion;
  final String ruta;
  final Object argumentos;

  const _ResultadoFiltro({
    required this.categoria,
    required this.titulo,
    required this.subtitulo,
    required this.estado,
    required this.estadoTrabajador,
    required this.rut,
    required this.seccionExportacion,
    required this.ruta,
    required this.argumentos,
  });

  String get selectionKey => '$rut|$categoria|$titulo|$estado';

  IconData get icono {
    switch (categoria) {
      case 'Trabajador':
        return Icons.person;
      case 'Contrato':
        return Icons.description;
      case 'Anexo':
        return Icons.attach_file;
      case 'Finiquito':
        return Icons.assignment_turned_in_rounded;
      case 'Documento del trabajador':
        return Icons.folder_open;
      default:
        return Icons.search;
    }
  }
}

class _AlertaFiniquito {
  final String rut;
  final String nombreCompleto;
  final String empresa;
  final String obra;
  final String estado;
  final DateTime fechaTermino;
  final int diasRestantes;
  final bool esUrgente;

  const _AlertaFiniquito({
    required this.rut,
    required this.nombreCompleto,
    required this.empresa,
    required this.obra,
    required this.estado,
    required this.fechaTermino,
    required this.diasRestantes,
    required this.esUrgente,
  });
}

class _ResumenDocumental {
  final int trabajadores;
  final int finiquitados;
  final int finiquitosEnProceso;
  final int contratos;
  final int anexos;
  final int documentos;

  const _ResumenDocumental({
    required this.trabajadores,
    required this.finiquitados,
    required this.finiquitosEnProceso,
    required this.contratos,
    required this.anexos,
    required this.documentos,
  });

  int get totalRespaldos => contratos + anexos + documentos;
}
