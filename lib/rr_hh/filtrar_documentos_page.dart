import 'package:flutter/material.dart';

import '../data/contratos_data.dart';
import '../data/documentos_trabajador_data.dart';
import '../data/historial_busquedas_data.dart';
import '../data/rrhh_fecha_ingreso_helper.dart';
import '../data/trabajadores_data.dart';
import 'rrhh_ui.dart';

class FiltrarDocumentosPage extends StatefulWidget {
  const FiltrarDocumentosPage({super.key});

  @override
  State<FiltrarDocumentosPage> createState() => _FiltrarDocumentosPageState();
}

class _FiltrarDocumentosPageState extends State<FiltrarDocumentosPage> {
  final TextEditingController _busquedaController = TextEditingController();
  final TextEditingController _rutController = TextEditingController();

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
    final estado = ContratosData.obtenerEstadoLaboral(
      rut,
      trabajador: trabajador,
    );
    final obra = (trabajador['hito'] ?? '').toString();
    HistorialBusquedasData.registrarTrabajadorConsultado(
      rut: rut,
      nombreCompleto: nombreCompleto,
      estado: estado,
      obra: obra,
      origen: 'Filtro de documentos',
    );
  }

  static const List<String> _categorias = [
    'Trabajador',
    'Todo',
    'Contrato',
    'Anexo',
    'Documento del trabajador',
  ];

  static const List<String> _estados = [
    'Todos',
    'Vigente',
    'Finiquito en proceso',
    'Finiquitado',
    'Vencido',
  ];

  String _categoriaSeleccionada = 'Trabajador';
  String _estadoSeleccionado = 'Todos';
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
      final estadoTrabajador = ContratosData.obtenerEstadoLaboral(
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
              ruta: '/contratos_trabajador',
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

      final estadoTrabajador = ContratosData.obtenerEstadoLaboral(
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
            ruta: '/documentos_trabajador',
            argumentos: rut,
          ),
        );
      }
    }

    return resultados;
  }

  List<_AlertaFiniquito> _obtenerAlertasFiniquito() {
    final hoy = DateTime.now();
    final limite = hoy.add(const Duration(days: 45));
    final alertas = <_AlertaFiniquito>[];

    for (final trabajador in TrabajadoresData.obtenerTrabajadores()) {
      final rut = (trabajador['rut'] ?? '').toString();
      final contrato = ContratosData.obtenerContratoBasePreferido(rut);
      if (contrato == null) continue;

      final estado = ContratosData.obtenerEstadoLaboral(
        rut,
        trabajador: trabajador,
      );
      if (estado == 'Finiquitado') continue;

      final fechaTermino =
          ContratosData.obtenerFechaFiniquitoProgramada(rut) ??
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
    return valores.any((valor) => valor.toLowerCase().contains(termino));
  }

  bool _coincideRut(String rutBuscado, String rutReal) {
    if (rutBuscado.isEmpty) return true;
    return rutReal.toLowerCase().contains(rutBuscado);
  }

  bool _coincideEstado(String estado) {
    return _estadoSeleccionado == 'Todos' || _estadoSeleccionado == estado;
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
      _fechaIngresoDesde = null;
      _fechaIngresoHasta = null;
      _categoriaSeleccionada = 'Trabajador';
    });
  }

  Color _colorCategoria(String categoria) {
    switch (categoria) {
      case 'Trabajador':
        return Colors.indigo;
      case 'Contrato':
        return Colors.deepPurple;
      case 'Anexo':
        return Colors.teal;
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
    if (estado.contains('Finiquitado')) return Colors.red;
    if (estado.contains('Vencido')) return Colors.redAccent;
    if (estado.contains('Cargado')) return Colors.blueGrey;
    return Colors.grey;
  }

  @override
  Widget build(BuildContext context) {
    final resultados = _construirResultados();
    final alertas = _obtenerAlertasFiniquito();

    return Scaffold(
      appBar: RrhhUi.appBar('Filtrar documentos'),
      backgroundColor: RrhhUi.background,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (alertas.isNotEmpty) ...[
            _panelAlertas(alertas),
            const SizedBox(height: 16),
          ],
          Container(
            padding: const EdgeInsets.all(16),
            decoration: RrhhUi.cardDecoration(),
            child: Column(
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _categoriaSeleccionada,
                  decoration: RrhhUi.inputDecoration(
                    'Que estas buscando',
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
                    'Puedes buscar automaticamente al cambiar los filtros o usar el boton Buscar.',
                    style: TextStyle(
                      fontSize: 12,
                      color: RrhhUi.textMuted,
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _busquedaController,
                  decoration: RrhhUi.inputDecoration(
                    'Nombre, empresa, obra o archivo',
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
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    resultados.isEmpty
                        ? 'Sin coincidencias con los filtros actuales.'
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
          const SizedBox(height: 12),
          if (resultados.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 36),
              child: Center(
                child: Text(
                  'No se encontraron coincidencias para el filtro actual.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            )
          else
            ...resultados.map((resultado) {
              final colorCategoria = _colorCategoria(resultado.categoria);
              final colorEstado = _colorEstado(resultado.estado);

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
                  leading: CircleAvatar(
                    backgroundColor: colorCategoria.withValues(alpha: 0.12),
                    child: Icon(
                      resultado.icono,
                      color: colorCategoria,
                    ),
                  ),
                  title: Text(resultado.titulo),
                  subtitle: Text(resultado.subtitulo),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        resultado.categoria,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: colorCategoria,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        resultado.estado,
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
        ],
      ),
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
                          : Colors.blue.withValues(alpha: 0.12),
                      child: Icon(
                        alerta.esUrgente ? Icons.warning_amber : Icons.schedule,
                        color: alerta.esUrgente ? Colors.orange : Colors.blue,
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
  final String ruta;
  final Object argumentos;

  const _ResultadoFiltro({
    required this.categoria,
    required this.titulo,
    required this.subtitulo,
    required this.estado,
    required this.ruta,
    required this.argumentos,
  });

  IconData get icono {
    switch (categoria) {
      case 'Trabajador':
        return Icons.person;
      case 'Contrato':
        return Icons.description;
      case 'Anexo':
        return Icons.attach_file;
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
