import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/platform/binary_file_exporter.dart';
import '../../core/platform/pdf_exporter.dart';
import '../../data/trabajadores_data.dart';
import '../models/calidad_usuario_model.dart';
import '../models/casa_model.dart';
import '../models/partida_model.dart';
import '../models/plan_partida_casa_model.dart';
import '../models/planilla_programacion_model.dart';
import '../repositories/casas_repository.dart';
import '../repositories/partidas_repository.dart';
import '../repositories/planilla_programacion_repository.dart';
import '../repositories/plan_partidas_casa_repository.dart';
import '../repositories/proyectos_calidad_repository.dart';
import '../repositories/usuarios_calidad_repository.dart';
import '../services/planilla_programacion_excel_service.dart';
import '../services/planilla_programacion_pdf_service.dart';

class PlanillaProgramacionArgs {
  const PlanillaProgramacionArgs({
    this.casaId,
  });

  final String? casaId;
}

class CalidadPlanillaProgramacionPage extends StatefulWidget {
  const CalidadPlanillaProgramacionPage({super.key});

  @override
  State<CalidadPlanillaProgramacionPage> createState() =>
      _CalidadPlanillaProgramacionPageState();
}

class _CalidadPlanillaProgramacionPageState
    extends State<CalidadPlanillaProgramacionPage> {
  final CasasRepository _casasRepository = CasasRepository.instance;
  final PartidasRepository _partidasRepository = PartidasRepository.instance;
  final PlanPartidasCasaRepository _planPartidasRepository =
      PlanPartidasCasaRepository.instance;
  final ProyectosCalidadRepository _proyectosRepository =
      ProyectosCalidadRepository.instance;
  final UsuariosCalidadRepository _usuariosCalidadRepository =
      UsuariosCalidadRepository.instance;
  final PlanillaProgramacionRepository _planillaRepository =
      PlanillaProgramacionRepository.instance;
  final ScrollController _tablaScrollController = ScrollController();

  CasaModel? _casaSeleccionada;
  _ModoVistaCasas _modoVistaCasas = _ModoVistaCasas.unaCasa;
  final Set<String> _casasComparadasIds = <String>{};
  DateTime _mesVisible = DateTime(DateTime.now().year, DateTime.now().month, 1);
  bool _argumentosCargados = false;

  @override
  void initState() {
    super.initState();
    _casasRepository.addListener(_refrescar);
    _planillaRepository.addListener(_refrescar);
  }

  @override
  void dispose() {
    _casasRepository.removeListener(_refrescar);
    _planillaRepository.removeListener(_refrescar);
    _tablaScrollController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_argumentosCargados) return;
    _argumentosCargados = true;
    final args =
        ModalRoute.of(context)?.settings.arguments as PlanillaProgramacionArgs?;
    if (args?.casaId != null) {
      _casaSeleccionada = _casasRepository.obtenerPorId(args!.casaId!);
    }
  }

  void _refrescar() {
    if (mounted) {
      setState(() {});
    }
  }

  String _formatearFecha(DateTime? fecha) {
    if (fecha == null) return 'Sin fecha';
    return DateFormat('dd/MM/yyyy').format(fecha);
  }

  String _nombreMes(DateTime fecha) {
    return DateFormat('MMMM yyyy', 'es_CL').format(fecha);
  }

  String _weekdayAbrev(DateTime fecha) {
    const mapa = {
      DateTime.monday: 'L',
      DateTime.tuesday: 'MA',
      DateTime.wednesday: 'MI',
      DateTime.thursday: 'J',
      DateTime.friday: 'V',
      DateTime.saturday: 'S',
      DateTime.sunday: 'D',
    };
    return mapa[fecha.weekday] ?? '';
  }

  DateTime _fechaReferenciaPlanilla() {
    final hoy = DateTime.now();
    if (hoy.year == _mesVisible.year && hoy.month == _mesVisible.month) {
      return hoy;
    }
    return DateTime(_mesVisible.year, _mesVisible.month + 1, 0);
  }

  bool _esMismoDia(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  bool _esFinDeSemana(DateTime fecha) {
    return fecha.weekday == DateTime.saturday ||
        fecha.weekday == DateTime.sunday;
  }

  List<DateTime> _diasDelMes(DateTime fecha) {
    final inicio = DateTime(fecha.year, fecha.month, 1);
    final fin = DateTime(fecha.year, fecha.month + 1, 0);
    final dias = <DateTime>[];
    for (var dia = inicio.day; dia <= fin.day; dia++) {
      dias.add(DateTime(fecha.year, fecha.month, dia));
    }
    return dias;
  }

  List<UsuarioCalidad> _supervisoresPlataforma() {
    return _usuariosCalidadRepository.todos
        .where(
          (usuario) => usuario.activo && usuario.rol == RolCalidad.supervisor,
        )
        .toList(growable: false);
  }

  List<String> _maestrosSugeridos() {
    return TrabajadoresData.obtenerTrabajadores()
        .where((trabajador) {
          final cargo = (trabajador['cargo'] ?? '').toString().toLowerCase();
          final estado = (trabajador['estado'] ?? '').toString();
          return cargo.contains('maestro') && estado != 'Finiquitado';
        })
        .map((trabajador) {
          final nombres = (trabajador['nombres'] ?? '').toString().trim();
          final apellidos = (trabajador['apellidos'] ?? '').toString().trim();
          return '$nombres $apellidos'.trim();
        })
        .where((nombre) => nombre.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
  }

  String _etiquetaResponsable(FilaPlanillaProgramacionModel fila) {
    final responsable = (fila.responsable ?? '').trim();
    if (responsable.isEmpty) {
      return 'Sin responsable';
    }
    return (fila.responsableUsuarioId ?? '').trim().isNotEmpty
        ? '@$responsable'
        : responsable;
  }

  List<CasaModel> _casasVisibles(List<CasaModel> casas) {
    final casaBase =
        _casaSeleccionada ?? (casas.isNotEmpty ? casas.first : null);
    switch (_modoVistaCasas) {
      case _ModoVistaCasas.unaCasa:
        return casaBase == null ? <CasaModel>[] : <CasaModel>[casaBase];
      case _ModoVistaCasas.todas:
        return casas;
      case _ModoVistaCasas.comparar:
        final comparadas = casas
            .where((casa) => _casasComparadasIds.contains(casa.id))
            .toList(growable: false);
        if (comparadas.isNotEmpty) {
          return comparadas;
        }
        return casaBase == null ? <CasaModel>[] : <CasaModel>[casaBase];
    }
  }

  Future<void> _seleccionarCasasComparacion(List<CasaModel> casas) async {
    final seleccionTemporal = Set<String>.from(
      _casasComparadasIds.isEmpty && _casaSeleccionada != null
          ? <String>{_casaSeleccionada!.id}
          : _casasComparadasIds,
    );

    final resultado = await showDialog<Set<String>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Elegir casas para comparar'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: casas
                    .map(
                      (casa) => CheckboxListTile(
                        value: seleccionTemporal.contains(casa.id),
                        title: Text(casa.nombre),
                        subtitle: Text(casa.tipo),
                        controlAffinity: ListTileControlAffinity.leading,
                        onChanged: (value) {
                          setDialogState(() {
                            if (value == true) {
                              seleccionTemporal.add(casa.id);
                            } else {
                              seleccionTemporal.remove(casa.id);
                            }
                          });
                        },
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () {
                setDialogState(() {
                  seleccionTemporal
                    ..clear()
                    ..addAll(casas.map((casa) => casa.id));
                });
              },
              child: const Text('Marcar todas'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, seleccionTemporal),
              child: const Text('Aplicar'),
            ),
          ],
        ),
      ),
    );

    if (!mounted || resultado == null || resultado.isEmpty) return;

    setState(() {
      _modoVistaCasas = _ModoVistaCasas.comparar;
      _casasComparadasIds
        ..clear()
        ..addAll(resultado);
      _casaSeleccionada = casas.firstWhere(
        (casa) => resultado.contains(casa.id),
        orElse: () => casas.first,
      );
    });
  }

  String _tituloFormularioPlanilla({
    required _OrigenPlanilla origen,
    required bool editando,
    required bool creandoNuevaPartida,
  }) {
    if (editando) {
      return 'Editar fila de programación';
    }
    if (creandoNuevaPartida) {
      return 'Nueva actividad / partida';
    }
    switch (origen) {
      case _OrigenPlanilla.actividad:
        return 'Agregar actividad';
      case _OrigenPlanilla.responsable:
        return 'Agregar responsable';
      case _OrigenPlanilla.casa:
        return 'Agregar fila por casa';
      case _OrigenPlanilla.datoExtra:
        return 'Agregar dato extra';
      case _OrigenPlanilla.meta:
        return 'Agregar meta';
      case _OrigenPlanilla.general:
        return 'Agregar programación';
    }
  }

  String _mensajeFormularioPlanilla({
    required _OrigenPlanilla origen,
    required bool creandoNuevaPartida,
  }) {
    if (creandoNuevaPartida) {
      return 'Desde ACTIVIDAD vas a crear una partida nueva, asociarla a una casa y dejarla lista en la planificación.';
    }
    switch (origen) {
      case _OrigenPlanilla.actividad:
        return 'Asocia la fila a una partida existente y completa sus fechas de planificación.';
      case _OrigenPlanilla.responsable:
        return 'Crea una fila nueva y deja asignado al responsable desde el inicio.';
      case _OrigenPlanilla.casa:
        return 'Selecciona la casa correcta para que la programación quede dentro de esa base.';
      case _OrigenPlanilla.datoExtra:
        return 'Usa este flujo cuando necesites agregar cuadrilla, sector o cualquier campo extra de apoyo.';
      case _OrigenPlanilla.meta:
        return 'Define la meta o cantidad esperada para seguir el cumplimiento dentro de la planilla.';
      case _OrigenPlanilla.general:
        return 'Completa la fila de programación y conéctala a la partida real de la app.';
    }
  }

  double _anchoFormularioPlanilla(BuildContext context) {
    final anchoPantalla = MediaQuery.of(context).size.width;
    if (anchoPantalla < 760) {
      return anchoPantalla - 32;
    }
    final anchoCalculado = anchoPantalla * 0.56;
    return anchoCalculado.clamp(760.0, 1020.0);
  }

  void _sincronizarPlanPartida({
    required CasaModel casa,
    required String partidaId,
    required DateTime fechaInicio,
    required DateTime fechaTermino,
    required String? responsable,
    required String? responsableUsuarioId,
  }) {
    final casaActualizada = _casasRepository.obtenerPorId(casa.id) ?? casa;
    final planActual = _planPartidasRepository.obtenerPlan(
      casaId: casaActualizada.id,
      partidaId: partidaId,
    );
    final indice = casaActualizada.partidaIds.indexOf(partidaId);
    final orden = indice >= 0 ? indice + 1 : casaActualizada.partidaIds.length;

    _planPartidasRepository.guardarPlan(
      casaId: casaActualizada.id,
      partidaId: partidaId,
      orden: orden == 0 ? 1 : orden,
      estado: planActual?.estado ?? EstadoPlanPartidaCasa.pendiente,
      fechaInicio: fechaInicio,
      fechaTermino: fechaTermino,
      responsable: responsable,
      responsableUsuarioId: responsableUsuarioId,
    );
  }

  Color _colorEstadoFila(EstadoFilaProgramacion estado) {
    switch (estado) {
      case EstadoFilaProgramacion.pendiente:
        return const Color(0xFF8A8FA3);
      case EstadoFilaProgramacion.enCurso:
        return const Color(0xFF1F2E4D);
      case EstadoFilaProgramacion.porVencer:
        return const Color(0xFFA96A12);
      case EstadoFilaProgramacion.atrasada:
        return const Color(0xFFAE3E44);
      case EstadoFilaProgramacion.cumplida:
        return const Color(0xFF2B7A4B);
    }
  }

  Color _colorCelda(EstadoCeldaProgramacion estado) {
    switch (estado) {
      case EstadoCeldaProgramacion.programada:
        return const Color(0xFFF7FBFE);
      case EstadoCeldaProgramacion.enProceso:
        return const Color(0xFFD7ECF8);
      case EstadoCeldaProgramacion.completada:
        return const Color(0xFFDCEEDC);
      case EstadoCeldaProgramacion.observada:
        return const Color(0xFFF7D7D8);
    }
  }

  Future<DateTime?> _seleccionarFecha(DateTime? inicial) async {
    final hoy = DateTime.now();
    return showDatePicker(
      context: context,
      initialDate: inicial ?? hoy,
      firstDate: DateTime(hoy.year - 1),
      lastDate: DateTime(hoy.year + 3),
    );
  }

  void _irInicioTabla() {
    if (!_tablaScrollController.hasClients) return;
    _tablaScrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  void _moverTabla(double delta) {
    if (!_tablaScrollController.hasClients) return;
    final destino = (_tablaScrollController.offset + delta).clamp(
      0.0,
      _tablaScrollController.position.maxScrollExtent,
    );
    _tablaScrollController.animateTo(
      destino,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _exportarExcelProgramacion({
    required String proyectoNombre,
    required List<CasaModel> casas,
    required Map<String, List<FilaPlanillaProgramacionModel>> filasPorCasa,
    required Map<String, List<FilaPlanillaProgramacionModel>> alertasPorCasa,
  }) async {
    if (casas.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No hay casas visibles para exportar.'),
        ),
      );
      return;
    }

    try {
      final diasDelMes = _diasDelMes(_mesVisible);
      final casasExport = casas.map((casa) {
        final filasCasa = filasPorCasa[casa.id] ?? const [];
        final cumplimientoCasa = filasCasa.isEmpty
            ? 0.0
            : filasCasa
                    .map((fila) => fila.porcentajeCumplimiento)
                    .reduce((a, b) => a + b) /
                filasCasa.length;
        return PlanillaProgramacionCasaExportData(
          casaId: casa.id,
          casaNombre: casa.nombre,
          cumplimientoPromedio: cumplimientoCasa,
          filas: filasCasa.map((fila) {
            final partida = _partidasRepository.obtenerPorId(fila.partidaId);
            final datoExtra =
                ((fila.campoExtraNombre ?? '').trim().isNotEmpty &&
                        (fila.campoExtraValor ?? '').trim().isNotEmpty)
                    ? '${fila.campoExtraNombre}: ${fila.campoExtraValor}'
                    : (fila.campoExtraValor ?? fila.campoExtraNombre ?? '');
            final estadoVisual = _planillaRepository.obtenerEstadoVisual(
              fila,
              fechaReferencia: _fechaReferenciaPlanilla(),
              mesVisible: _mesVisible,
            );
            return PlanillaProgramacionFilaExportData(
              actividad: partida?.nombre ?? fila.partidaId,
              responsable: _etiquetaResponsable(fila),
              casaNombre: casa.nombre,
              fechaInicio: fila.fechaInicio,
              fechaTermino: fila.fechaTermino,
              meta: fila.meta,
              estado: estadoVisual.etiqueta,
              porcentajeCumplimiento: fila.porcentajeCumplimiento,
              datoExtra: datoExtra,
              celdas: fila.celdas,
            );
          }).toList(growable: false),
        );
      }).toList(growable: false);

      final alertasExport = alertasPorCasa.entries.expand((entry) {
        final casaNombre =
            casas.firstWhere((casa) => casa.id == entry.key).nombre;
        return entry.value.map((fila) {
          final partida = _partidasRepository.obtenerPorId(fila.partidaId);
          final estadoVisual = _planillaRepository.obtenerEstadoVisual(
            fila,
            fechaReferencia: _fechaReferenciaPlanilla(),
            mesVisible: _mesVisible,
          );
          return PlanillaProgramacionAlertaExportData(
            casaNombre: casaNombre,
            actividad: partida?.nombre ?? fila.partidaId,
            responsable: _etiquetaResponsable(fila),
            estado: estadoVisual.etiqueta,
            fechaTermino: fila.fechaTermino,
          );
        });
      }).toList(growable: false);

      final export = PlanillaProgramacionExcelService.build(
        proyectoNombre: proyectoNombre,
        mesVisible: _mesVisible,
        diasDelMes: diasDelMes,
        casas: casasExport,
        alertas: alertasExport,
      );

      await exportBinaryFile(
        bytes: export.bytes,
        filename: export.filename,
        mimeType:
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Planilla exportada: ${export.filename}'),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo exportar la programación a Excel.'),
        ),
      );
    }
  }

  Future<void> _exportarPdfProgramacion({
    required String proyectoNombre,
    required List<CasaModel> casas,
    required Map<String, List<FilaPlanillaProgramacionModel>> filasPorCasa,
    required Map<String, List<FilaPlanillaProgramacionModel>> alertasPorCasa,
  }) async {
    if (casas.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No hay casas visibles para exportar.'),
        ),
      );
      return;
    }

    try {
      final diasDelMes = _diasDelMes(_mesVisible);
      final fechaReferencia = _fechaReferenciaPlanilla();
      final casasExport = casas.map((casa) {
        final filasCasa = filasPorCasa[casa.id] ?? const [];
        final cumplimientoCasa = filasCasa.isEmpty
            ? 0.0
            : filasCasa
                    .map((fila) => fila.porcentajeCumplimiento)
                    .reduce((a, b) => a + b) /
                filasCasa.length;
        return PlanillaProgramacionCasaExportData(
          casaId: casa.id,
          casaNombre: casa.nombre,
          cumplimientoPromedio: cumplimientoCasa,
          filas: filasCasa.map((fila) {
            final partida = _partidasRepository.obtenerPorId(fila.partidaId);
            final datoExtra =
                ((fila.campoExtraNombre ?? '').trim().isNotEmpty &&
                        (fila.campoExtraValor ?? '').trim().isNotEmpty)
                    ? '${fila.campoExtraNombre}: ${fila.campoExtraValor}'
                    : (fila.campoExtraValor ?? fila.campoExtraNombre ?? '');
            final estadoVisual = _planillaRepository.obtenerEstadoVisual(
              fila,
              fechaReferencia: fechaReferencia,
              mesVisible: _mesVisible,
            );
            return PlanillaProgramacionFilaExportData(
              actividad: partida?.nombre ?? fila.partidaId,
              responsable: _etiquetaResponsable(fila),
              casaNombre: casa.nombre,
              fechaInicio: fila.fechaInicio,
              fechaTermino: fila.fechaTermino,
              meta: fila.meta,
              estado: estadoVisual.etiqueta,
              porcentajeCumplimiento: fila.porcentajeCumplimiento,
              datoExtra: datoExtra,
              celdas: fila.celdas,
            );
          }).toList(growable: false),
        );
      }).toList(growable: false);

      final alertasExport = alertasPorCasa.entries.expand((entry) {
        final casaNombre =
            casas.firstWhere((casa) => casa.id == entry.key).nombre;
        return entry.value.map((fila) {
          final partida = _partidasRepository.obtenerPorId(fila.partidaId);
          final estadoVisual = _planillaRepository.obtenerEstadoVisual(
            fila,
            fechaReferencia: fechaReferencia,
            mesVisible: _mesVisible,
          );
          return PlanillaProgramacionAlertaExportData(
            casaNombre: casaNombre,
            actividad: partida?.nombre ?? fila.partidaId,
            responsable: _etiquetaResponsable(fila),
            estado: estadoVisual.etiqueta,
            fechaTermino: fila.fechaTermino,
          );
        });
      }).toList(growable: false);

      final export = await PlanillaProgramacionPdfService.build(
        proyectoNombre: proyectoNombre,
        mesVisible: _mesVisible,
        diasDelMes: diasDelMes,
        casas: casasExport,
        alertas: alertasExport,
      );

      await exportPdfBytes(
        bytes: export.bytes,
        filename: export.filename,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('PDF exportado: ${export.filename}'),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo exportar la programación a PDF.'),
        ),
      );
    }
  }

  Future<void> _editarCelda({
    required FilaPlanillaProgramacionModel fila,
    required DateTime fecha,
  }) async {
    final existente =
        fila.celdas.cast<CeldaPlanillaProgramacionModel?>().firstWhere(
              (celda) => celda != null && _esMismoDia(celda.fecha, fecha),
              orElse: () => null,
            );
    if (existente == null) return;

    final valorController = TextEditingController(text: existente.valor);
    var estado = existente.estado;

    final guardado = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Celda ${DateFormat('dd/MM', 'es_CL').format(fecha)}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: valorController,
                  decoration: const InputDecoration(
                    labelText: 'Casa / unidad del día',
                    hintText: 'Ej: 71, 73, 75',
                    helperText:
                        'Si repites el mismo número en varios días, significa que esa actividad dura esos días en esa casa.',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<EstadoCeldaProgramacion>(
                  initialValue: estado,
                  decoration: const InputDecoration(
                    labelText: 'Estado de la celda',
                    border: OutlineInputBorder(),
                  ),
                  items: EstadoCeldaProgramacion.values
                      .map(
                        (item) => DropdownMenuItem(
                          value: item,
                          child: Text(item.etiqueta),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    setDialogState(() {
                      estado = value;
                    });
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () {
                _planillaRepository.actualizarCelda(
                  filaId: fila.id,
                  fecha: fecha,
                  valor: valorController.text,
                  estado: estado,
                );
                Navigator.pop(context, true);
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );

    if (!mounted || guardado != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Celda actualizada.')),
    );
  }

  Future<void> _mostrarFormularioFila({
    required CasaModel casaInicial,
    FilaPlanillaProgramacionModel? fila,
    _OrigenPlanilla origen = _OrigenPlanilla.general,
  }) async {
    final formKey = GlobalKey<FormState>();
    final supervisores = _supervisoresPlataforma();
    final maestrosSugeridos = _maestrosSugeridos();
    final creandoNuevaPartida = fila == null &&
        (origen == _OrigenPlanilla.actividad || casaInicial.partidaIds.isEmpty);
    final partidaNombreController = TextEditingController(
      text: creandoNuevaPartida ? '' : null,
    );
    final partidaDescripcionController = TextEditingController(
      text: creandoNuevaPartida ? '' : null,
    );
    final metaController = TextEditingController(text: fila?.meta ?? '');
    final extraNombreController = TextEditingController(
      text: fila?.campoExtraNombre ?? '',
    );
    final extraValorController = TextEditingController(
      text: fila?.campoExtraValor ?? '',
    );
    final maestroController = TextEditingController(
      text: (fila?.responsableUsuarioId ?? '').isEmpty
          ? (fila?.responsable ?? '')
          : '',
    );

    var casaSeleccionada = casaInicial;
    var casaSeleccionadaId = casaInicial.id;
    var partidaSeleccionadaId = fila?.partidaId ??
        (casaInicial.partidaIds.isNotEmpty
            ? casaInicial.partidaIds.first
            : null);
    var fechaInicio = fila?.fechaInicio ?? DateTime.now();
    var fechaTermino = fila?.fechaTermino ?? DateTime.now();
    var responsableEsSupervisor =
        (fila?.responsableUsuarioId ?? '').isNotEmpty || fila == null;
    UsuarioCalidad? supervisorSeleccionado =
        supervisores.cast<UsuarioCalidad?>().firstWhere(
              (usuario) => usuario?.id == fila?.responsableUsuarioId,
              orElse: () => supervisores.isNotEmpty ? supervisores.first : null,
            );

    final guardado = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Dialog(
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: _anchoFormularioPlanilla(context),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _tituloFormularioPlanilla(
                          origen: origen,
                          editando: fila != null,
                          creandoNuevaPartida: creandoNuevaPartida,
                        ),
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1B1D2E),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _mensajeFormularioPlanilla(
                          origen: origen,
                          creandoNuevaPartida: creandoNuevaPartida,
                        ),
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.45,
                          color: Color(0xFF6B7084),
                        ),
                      ),
                      const SizedBox(height: 20),
                      DropdownButtonFormField<String>(
                        initialValue: casaSeleccionadaId,
                        decoration: const InputDecoration(
                          labelText: 'Casa',
                          border: OutlineInputBorder(),
                        ),
                        items: _casasRepository.todas
                            .map(
                              (casa) => DropdownMenuItem(
                                value: casa.id,
                                child: Text(casa.nombre),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value == null) return;
                          final casa = _casasRepository.obtenerPorId(value);
                          if (casa == null) return;
                          setDialogState(() {
                            casaSeleccionadaId = casa.id;
                            casaSeleccionada = casa;
                            if (!creandoNuevaPartida) {
                              partidaSeleccionadaId = casa.partidaIds.isEmpty
                                  ? null
                                  : casa.partidaIds.first;
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 16),
                      if (creandoNuevaPartida) ...[
                        TextFormField(
                          controller: partidaNombreController,
                          decoration: const InputDecoration(
                            labelText: 'Actividad / partida nueva',
                            hintText: 'Ej: Cerámica muro baño',
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if ((value ?? '').trim().isEmpty) {
                              return 'Ingresa el nombre de la actividad.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: partidaDescripcionController,
                          minLines: 2,
                          maxLines: 4,
                          decoration: const InputDecoration(
                            labelText: 'Descripción de la partida',
                            hintText:
                                'Ej: Terminación de cerámica interior en muros del baño.',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ] else ...[
                        DropdownButtonFormField<String>(
                          initialValue: partidaSeleccionadaId,
                          decoration: const InputDecoration(
                            labelText: 'Partida asociada',
                            border: OutlineInputBorder(),
                          ),
                          items: casaSeleccionada.partidaIds
                              .map((partidaId) {
                                final partida =
                                    _partidasRepository.obtenerPorId(partidaId);
                                if (partida == null) return null;
                                return DropdownMenuItem<String>(
                                  value: partida.id,
                                  child: Text(partida.nombre),
                                );
                              })
                              .whereType<DropdownMenuItem<String>>()
                              .toList(),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Selecciona una partida para continuar.';
                            }
                            return null;
                          },
                          onChanged: (value) {
                            if (value == null) return;
                            setDialogState(() {
                              partidaSeleccionadaId = value;
                            });
                          },
                        ),
                      ],
                      const SizedBox(height: 16),
                      DropdownButtonFormField<bool>(
                        initialValue: responsableEsSupervisor,
                        decoration: const InputDecoration(
                          labelText: 'Tipo de responsable',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: true,
                            child: Text('Supervisor de plataforma'),
                          ),
                          DropdownMenuItem(
                            value: false,
                            child: Text('Maestro / nombre libre'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          setDialogState(() {
                            responsableEsSupervisor = value;
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      if (responsableEsSupervisor)
                        DropdownButtonFormField<UsuarioCalidad>(
                          initialValue: supervisorSeleccionado,
                          decoration: const InputDecoration(
                            labelText: 'Supervisor etiquetado',
                            border: OutlineInputBorder(),
                          ),
                          items: supervisores
                              .map(
                                (usuario) => DropdownMenuItem(
                                  value: usuario,
                                  child: Text('@${usuario.nombre}'),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value == null) return;
                            setDialogState(() {
                              supervisorSeleccionado = value;
                            });
                          },
                        )
                      else
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextFormField(
                              controller: maestroController,
                              decoration: const InputDecoration(
                                labelText: 'Nombre del maestro',
                                border: OutlineInputBorder(),
                              ),
                              validator: (_) {
                                if (!responsableEsSupervisor &&
                                    maestroController.text.trim().isEmpty) {
                                  return 'Ingresa un nombre para planificar.';
                                }
                                return null;
                              },
                            ),
                            if (maestrosSugeridos.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: maestrosSugeridos
                                    .take(10)
                                    .map(
                                      (nombre) => ActionChip(
                                        label: Text(nombre),
                                        onPressed: () {
                                          setDialogState(() {
                                            maestroController.text = nombre;
                                          });
                                        },
                                      ),
                                    )
                                    .toList(),
                              ),
                            ],
                          ],
                        ),
                      const SizedBox(height: 18),
                      Wrap(
                        spacing: 20,
                        runSpacing: 12,
                        children: [
                          SizedBox(
                            width: 260,
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading:
                                  const Icon(Icons.event_available_outlined),
                              title: const Text('Fecha de inicio'),
                              subtitle: Text(_formatearFecha(fechaInicio)),
                              onTap: () async {
                                final fecha =
                                    await _seleccionarFecha(fechaInicio);
                                if (fecha == null) return;
                                setDialogState(() {
                                  fechaInicio = fecha;
                                  if (fechaTermino.isBefore(fechaInicio)) {
                                    fechaTermino = fechaInicio;
                                  }
                                });
                              },
                            ),
                          ),
                          SizedBox(
                            width: 260,
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(Icons.event_outlined),
                              title: const Text('Fecha de término'),
                              subtitle: Text(_formatearFecha(fechaTermino)),
                              onTap: () async {
                                final fecha =
                                    await _seleccionarFecha(fechaTermino);
                                if (fecha == null) return;
                                setDialogState(() {
                                  fechaTermino = fecha.isBefore(fechaInicio)
                                      ? fechaInicio
                                      : fecha;
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: metaController,
                        decoration: const InputDecoration(
                          labelText: 'Meta / cantidad',
                          hintText: 'Ej: 2 muros por día',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: extraNombreController,
                              decoration: const InputDecoration(
                                labelText: 'Campo extra',
                                hintText: 'Ej: Sector',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: extraValorController,
                              decoration: const InputDecoration(
                                labelText: 'Valor',
                                hintText: 'Ej: 77',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('Cancelar'),
                          ),
                          const SizedBox(width: 12),
                          ElevatedButton(
                            onPressed: () {
                              if (formKey.currentState?.validate() != true) {
                                return;
                              }

                              final responsableFinal = responsableEsSupervisor
                                  ? supervisorSeleccionado?.nombre
                                  : maestroController.text.trim();
                              final responsableUsuarioIdFinal =
                                  responsableEsSupervisor
                                      ? supervisorSeleccionado?.id
                                      : null;

                              PartidaCalidadModel? partidaFinal =
                                  partidaSeleccionadaId == null
                                      ? null
                                      : _partidasRepository
                                          .obtenerPorId(partidaSeleccionadaId!);
                              CasaModel casaFinal = casaSeleccionada;

                              if (creandoNuevaPartida) {
                                partidaFinal = _partidasRepository.crearPartida(
                                  nombre: partidaNombreController.text,
                                  descripcion:
                                      partidaDescripcionController.text.trim(),
                                );
                                _casasRepository.agregarPartidaACasa(
                                  casaId: casaSeleccionada.id,
                                  partidaId: partidaFinal.id,
                                );
                                casaFinal = _casasRepository
                                        .obtenerPorId(casaSeleccionada.id) ??
                                    casaSeleccionada;
                                _planPartidasRepository.sincronizarPartidasCasa(
                                  casaId: casaFinal.id,
                                  partidaIds: casaFinal.partidaIds,
                                );
                              }

                              if (partidaFinal == null) {
                                return;
                              }

                              if (fila == null) {
                                _planillaRepository.agregarFila(
                                  proyectoId: casaFinal.proyectoId,
                                  etapaId: casaFinal.etapaId,
                                  casaId: casaFinal.id,
                                  partidaId: partidaFinal.id,
                                  fechaInicio: fechaInicio,
                                  fechaTermino: fechaTermino,
                                  responsable: responsableFinal,
                                  responsableUsuarioId:
                                      responsableUsuarioIdFinal,
                                  campoExtraNombre: extraNombreController.text,
                                  campoExtraValor: extraValorController.text,
                                  meta: metaController.text,
                                );
                              } else {
                                _planillaRepository.actualizarFila(
                                  filaId: fila.id,
                                  proyectoId: casaFinal.proyectoId,
                                  etapaId: casaFinal.etapaId,
                                  casaId: casaFinal.id,
                                  partidaId: partidaFinal.id,
                                  fechaInicio: fechaInicio,
                                  fechaTermino: fechaTermino,
                                  responsable: responsableFinal,
                                  responsableUsuarioId:
                                      responsableUsuarioIdFinal,
                                  campoExtraNombre: extraNombreController.text,
                                  campoExtraValor: extraValorController.text,
                                  meta: metaController.text,
                                );
                              }

                              _sincronizarPlanPartida(
                                casa: casaFinal,
                                partidaId: partidaFinal.id,
                                fechaInicio: fechaInicio,
                                fechaTermino: fechaTermino,
                                responsable: responsableFinal,
                                responsableUsuarioId: responsableUsuarioIdFinal,
                              );

                              Navigator.pop(context, true);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF1F2E4D),
                              foregroundColor: Colors.white,
                            ),
                            child: Text(
                              fila == null
                                  ? (creandoNuevaPartida
                                      ? 'Crear actividad'
                                      : 'Agregar fila')
                                  : 'Guardar cambios',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (!mounted || guardado != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          fila == null
              ? 'Programación agregada correctamente.'
              : 'Fila actualizada correctamente.',
        ),
      ),
    );
  }

  Widget _chipResumen(String texto) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF0F7),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        texto,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Color(0xFF1F2E4D),
        ),
      ),
    );
  }

  Widget _columnaHeader(
    String texto,
    double width, {
    VoidCallback? onAdd,
  }) {
    return Container(
      width: width,
      height: 56,
      padding: const EdgeInsets.all(8),
      decoration: const BoxDecoration(
        color: Color(0xFFF2F5F8),
        border: Border(
          right: BorderSide(color: Color(0xFFD8E3EC)),
          bottom: BorderSide(color: Color(0xFFD8E3EC)),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              texto,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1B1D2E),
              ),
            ),
          ),
          if (onAdd != null)
            InkWell(
              onTap: onAdd,
              borderRadius: BorderRadius.circular(999),
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: const Color(0xFF1F2E4D).withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.add,
                  size: 16,
                  color: Color(0xFF1F2E4D),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _diaHeader(DateTime fecha) {
    final esWeekend = _esFinDeSemana(fecha);
    return Container(
      width: 50,
      height: 56,
      decoration: BoxDecoration(
        color: esWeekend ? const Color(0xFFEAB1B1) : const Color(0xFFDDEBB9),
        border: const Border(
          right: BorderSide(color: Color(0xFFD8E3EC)),
          bottom: BorderSide(color: Color(0xFFD8E3EC)),
        ),
      ),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            _weekdayAbrev(fecha),
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${fecha.day}',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _textoCelda({
    required double width,
    required String texto,
    Color? backgroundColor,
    TextAlign textAlign = TextAlign.left,
  }) {
    return Container(
      width: width,
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.all(8),
      alignment: textAlign == TextAlign.center
          ? Alignment.center
          : Alignment.centerLeft,
      decoration: BoxDecoration(
        color: backgroundColor ?? Colors.white,
        border: const Border(
          right: BorderSide(color: Color(0xFFE1E4EE)),
          bottom: BorderSide(color: Color(0xFFE1E4EE)),
        ),
      ),
      child: Text(
        texto,
        textAlign: textAlign,
        style: const TextStyle(
          fontSize: 12,
          color: Color(0xFF1B1D2E),
        ),
      ),
    );
  }

  Widget _textoCeldaEditable({
    required double width,
    required String texto,
    required VoidCallback onTap,
    String? tooltip,
    Color? backgroundColor,
  }) {
    return Tooltip(
      message: tooltip ?? 'Editar',
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: width,
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.all(8),
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            color: backgroundColor ?? Colors.white,
            border: const Border(
              right: BorderSide(color: Color(0xFFE1E4EE)),
              bottom: BorderSide(color: Color(0xFFE1E4EE)),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  texto,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF1B1D2E),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.edit_outlined,
                size: 16,
                color: Color(0xFF6B7D90),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _celdaDia({
    required FilaPlanillaProgramacionModel fila,
    required DateTime fecha,
  }) {
    final celda =
        fila.celdas.cast<CeldaPlanillaProgramacionModel?>().firstWhere(
              (item) => item != null && _esMismoDia(item.fecha, fecha),
              orElse: () => null,
            );
    final baseColor =
        _esFinDeSemana(fecha) ? const Color(0xFFF8E1E1) : Colors.white;

    if (celda == null) {
      return _textoCelda(
        width: 50,
        texto: '',
        backgroundColor: baseColor,
        textAlign: TextAlign.center,
      );
    }

    return InkWell(
      onTap: () => _editarCelda(
        fila: fila,
        fecha: fecha,
      ),
      child: Container(
        width: 50,
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.all(6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: _colorCelda(celda.estado),
          border: const Border(
            right: BorderSide(color: Color(0xFFE1E4EE)),
            bottom: BorderSide(color: Color(0xFFE1E4EE)),
          ),
        ),
        child: Text(
          celda.valor,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildTablaPlanilla({
    required CasaModel casa,
    required List<FilaPlanillaProgramacionModel> filas,
  }) {
    final dias = _diasDelMes(_mesVisible);
    final fechaReferenciaPlanilla = _fechaReferenciaPlanilla();
    const actividadWidth = 240.0;
    const responsableWidth = 220.0;
    const casaWidth = 160.0;
    const extraWidth = 180.0;
    const metaWidth = 170.0;

    if (filas.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FBFE),
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Text(
          'Todavía no hay filas de programación para esta casa. Usa "Agregar programación" para empezar la planilla.',
          style: TextStyle(
            fontSize: 13,
            color: Color(0xFF6B7084),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            OutlinedButton.icon(
              onPressed: _irInicioTabla,
              icon: const Icon(Icons.first_page_rounded),
              label: const Text('Ir al inicio'),
            ),
            OutlinedButton.icon(
              onPressed: () => _moverTabla(-420),
              icon: const Icon(Icons.chevron_left_rounded),
              label: const Text('Mover izquierda'),
            ),
            OutlinedButton.icon(
              onPressed: () => _moverTabla(420),
              icon: const Icon(Icons.chevron_right_rounded),
              label: const Text('Mover derecha'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Scrollbar(
          controller: _tablaScrollController,
          thumbVisibility: true,
          trackVisibility: true,
          child: SingleChildScrollView(
            controller: _tablaScrollController,
            scrollDirection: Axis.horizontal,
            physics: const ClampingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _columnaHeader(
                      'ACTIVIDAD',
                      actividadWidth,
                      onAdd: () => _mostrarFormularioFila(
                        casaInicial: casa,
                        origen: _OrigenPlanilla.actividad,
                      ),
                    ),
                    _columnaHeader(
                      'RESPONSABLE',
                      responsableWidth,
                      onAdd: () => _mostrarFormularioFila(
                        casaInicial: casa,
                        origen: _OrigenPlanilla.responsable,
                      ),
                    ),
                    _columnaHeader(
                      'CASA',
                      casaWidth,
                      onAdd: () => _mostrarFormularioFila(
                        casaInicial: casa,
                        origen: _OrigenPlanilla.casa,
                      ),
                    ),
                    _columnaHeader(
                      'DATO EXTRA',
                      extraWidth,
                      onAdd: () => _mostrarFormularioFila(
                        casaInicial: casa,
                        origen: _OrigenPlanilla.datoExtra,
                      ),
                    ),
                    _columnaHeader(
                      'META',
                      metaWidth,
                      onAdd: () => _mostrarFormularioFila(
                        casaInicial: casa,
                        origen: _OrigenPlanilla.meta,
                      ),
                    ),
                    ...dias.map(_diaHeader),
                  ],
                ),
                ...filas.map(
                  (fila) {
                    final partida =
                        _partidasRepository.obtenerPorId(fila.partidaId);
                    final estadoVisual =
                        _planillaRepository.obtenerEstadoVisual(
                      fila,
                      fechaReferencia: fechaReferenciaPlanilla,
                      mesVisible: _mesVisible,
                    );
                    final textoExtra = ((fila.campoExtraNombre ?? '')
                                .trim()
                                .isNotEmpty &&
                            (fila.campoExtraValor ?? '').trim().isNotEmpty)
                        ? '${fila.campoExtraNombre}: ${fila.campoExtraValor}'
                        : (fila.campoExtraValor ?? fila.campoExtraNombre ?? '');
                    return IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          InkWell(
                            onTap: () => _mostrarFormularioFila(
                              casaInicial: casa,
                              fila: fila,
                            ),
                            child: Container(
                              width: actividadWidth,
                              constraints: const BoxConstraints(minHeight: 58),
                              padding: const EdgeInsets.all(8),
                              decoration: const BoxDecoration(
                                color: Color(0xFFF8FBFE),
                                border: Border(
                                  right: BorderSide(color: Color(0xFFE1E4EE)),
                                  bottom: BorderSide(color: Color(0xFFE1E4EE)),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    partida?.nombre ?? fila.partidaId,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF1B1D2E),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${_formatearFecha(fila.fechaInicio)} · ${_formatearFecha(fila.fechaTermino)}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFF6B7084),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: _colorEstadoFila(estadoVisual)
                                              .withValues(alpha: 0.12),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          estadoVisual.etiqueta,
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            color:
                                                _colorEstadoFila(estadoVisual),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          _textoCeldaEditable(
                            width: responsableWidth,
                            texto: _etiquetaResponsable(fila),
                            backgroundColor: Colors.white,
                            tooltip: 'Editar responsable',
                            onTap: () => _mostrarFormularioFila(
                              casaInicial: casa,
                              fila: fila,
                              origen: _OrigenPlanilla.responsable,
                            ),
                          ),
                          _textoCeldaEditable(
                            width: casaWidth,
                            texto: casa.nombre,
                            backgroundColor: Colors.white,
                            tooltip: 'Editar casa',
                            onTap: () => _mostrarFormularioFila(
                              casaInicial: casa,
                              fila: fila,
                              origen: _OrigenPlanilla.casa,
                            ),
                          ),
                          _textoCeldaEditable(
                            width: extraWidth,
                            texto: textoExtra,
                            backgroundColor: Colors.white,
                            tooltip: 'Editar dato extra',
                            onTap: () => _mostrarFormularioFila(
                              casaInicial: casa,
                              fila: fila,
                              origen: _OrigenPlanilla.datoExtra,
                            ),
                          ),
                          _textoCeldaEditable(
                            width: metaWidth,
                            texto: fila.meta,
                            backgroundColor: Colors.white,
                            tooltip: 'Editar meta',
                            onTap: () => _mostrarFormularioFila(
                              casaInicial: casa,
                              fila: fila,
                              origen: _OrigenPlanilla.meta,
                            ),
                          ),
                          ...dias.map(
                            (fecha) => _celdaDia(fila: fila, fecha: fecha),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final casas = _casasRepository.todas;
    final casaActiva =
        _casaSeleccionada ?? (casas.isNotEmpty ? casas.first : null);
    final casasVisibles = _casasVisibles(casas);
    final casaPrincipal =
        casasVisibles.isNotEmpty ? casasVisibles.first : casaActiva;
    final proyecto = casaPrincipal == null
        ? null
        : _proyectosRepository.obtenerPorId(casaPrincipal.proyectoId);
    final fechaReferenciaPlanilla = _fechaReferenciaPlanilla();
    final filasPorCasa = <String, List<FilaPlanillaProgramacionModel>>{
      for (final casa in casasVisibles)
        casa.id: _planillaRepository.obtenerFilas(
          proyectoId: casa.proyectoId,
          casaId: casa.id,
        ),
    };
    final filas =
        filasPorCasa.values.expand((items) => items).toList(growable: false);
    final alertasPorCasa = <String, List<FilaPlanillaProgramacionModel>>{
      for (final casa in casasVisibles)
        casa.id: _planillaRepository.obtenerAlertas(
          proyectoId: casa.proyectoId,
          casaId: casa.id,
          fechaReferencia: fechaReferenciaPlanilla,
          mesVisible: _mesVisible,
        ),
    };
    final alertas =
        alertasPorCasa.values.expand((items) => items).toList(growable: false);
    final cumplimientoPromedio = filas.isEmpty
        ? 0.0
        : filas
                .map((fila) => fila.porcentajeCumplimiento)
                .reduce((a, b) => a + b) /
            filas.length;

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F9),
      appBar: AppBar(
        title: const Text('Planilla de programación'),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1F2E4D),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: const LinearGradient(
                colors: [
                  Color(0xFFEEF0F7),
                  Color(0xFFDDE2EF),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Planilla de programación',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1B1D2E),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Crea filas ligadas a partidas reales, responsables, casas y días del calendario para trabajar la planificación dentro de la app.',
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.45,
                    color: Color(0xFF6B7084),
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    if (proyecto != null) _chipResumen(proyecto.nombre),
                    if (casasVisibles.length == 1 && casaPrincipal != null)
                      _chipResumen(casaPrincipal.nombre),
                    if (casasVisibles.length > 1)
                      _chipResumen('${casasVisibles.length} casas visibles'),
                    _chipResumen(
                        '${cumplimientoPromedio.toStringAsFixed(0)}% cumplimiento'),
                    _chipResumen(
                      '${alertas.length} alertas en ${DateFormat('MMM', 'es_CL').format(_mesVisible).toUpperCase()}',
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (casaActiva == null)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFE1E4EE)),
              ),
              child: const Text(
                'No hay casas disponibles para programar.',
              ),
            )
          else ...[
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFE1E4EE)),
              ),
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 260,
                    child: DropdownButtonFormField<String>(
                      initialValue: casaActiva.id,
                      decoration: const InputDecoration(
                        labelText: 'Casa de la planilla',
                        border: OutlineInputBorder(),
                      ),
                      items: casas
                          .map(
                            (casa) => DropdownMenuItem(
                              value: casa.id,
                              child: Text(casa.nombre),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value == null) return;
                        final casa = _casasRepository.obtenerPorId(value);
                        if (casa == null) return;
                        setState(() {
                          _modoVistaCasas = _ModoVistaCasas.unaCasa;
                          _casasComparadasIds.clear();
                          _casaSeleccionada = casa;
                        });
                      },
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('1 casa'),
                        selected: _modoVistaCasas == _ModoVistaCasas.unaCasa,
                        onSelected: (_) {
                          setState(() {
                            _modoVistaCasas = _ModoVistaCasas.unaCasa;
                            _casasComparadasIds.clear();
                          });
                        },
                      ),
                      ChoiceChip(
                        label: const Text('Todas'),
                        selected: _modoVistaCasas == _ModoVistaCasas.todas,
                        onSelected: (_) {
                          setState(() {
                            _modoVistaCasas = _ModoVistaCasas.todas;
                            _casasComparadasIds
                              ..clear()
                              ..addAll(casas.map((casa) => casa.id));
                          });
                        },
                      ),
                      ChoiceChip(
                        label: Text(
                          _casasComparadasIds.isEmpty
                              ? 'Comparar'
                              : 'Comparar (${_casasComparadasIds.length})',
                        ),
                        selected: _modoVistaCasas == _ModoVistaCasas.comparar,
                        onSelected: (_) => _seleccionarCasasComparacion(casas),
                      ),
                    ],
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      setState(() {
                        _mesVisible = DateTime(
                            _mesVisible.year, _mesVisible.month - 1, 1);
                      });
                    },
                    icon: const Icon(Icons.chevron_left),
                    label: const Text('Mes anterior'),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF7FBFE),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFDDE2EF)),
                    ),
                    child: Text(
                      _nombreMes(_mesVisible),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1B1D2E),
                      ),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      setState(() {
                        _mesVisible = DateTime(
                            _mesVisible.year, _mesVisible.month + 1, 1);
                      });
                    },
                    icon: const Icon(Icons.chevron_right),
                    label: const Text('Mes siguiente'),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => _mostrarFormularioFila(
                      casaInicial: casaPrincipal ?? casaActiva,
                    ),
                    icon: const Icon(Icons.playlist_add_outlined),
                    label: const Text('Agregar programación'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1F2E4D),
                      foregroundColor: Colors.white,
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: proyecto == null
                        ? null
                        : () => _exportarExcelProgramacion(
                              proyectoNombre: proyecto.nombre,
                              casas: casasVisibles,
                              filasPorCasa: filasPorCasa,
                              alertasPorCasa: alertasPorCasa,
                            ),
                    icon: const Icon(Icons.table_view_outlined),
                    label: const Text('Exportar Excel'),
                  ),
                  OutlinedButton.icon(
                    onPressed: proyecto == null
                        ? null
                        : () => _exportarPdfProgramacion(
                              proyectoNombre: proyecto.nombre,
                              casas: casasVisibles,
                              filasPorCasa: filasPorCasa,
                              alertasPorCasa: alertasPorCasa,
                            ),
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    label: const Text('Exportar PDF'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            if (casasVisibles.length > 1)
              Container(
                margin: const EdgeInsets.only(bottom: 18),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFE1E4EE)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Comparativo de casas',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1B1D2E),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Revisa el avance de varias casas al mismo tiempo y compáralas dentro del mismo mes de programación.',
                      style: TextStyle(
                        fontSize: 13,
                        color: Color(0xFF6B7084),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: casasVisibles.map((casa) {
                        final filasCasa = filasPorCasa[casa.id] ?? const [];
                        final cumplimientoCasa = filasCasa.isEmpty
                            ? 0.0
                            : filasCasa
                                    .map((fila) => fila.porcentajeCumplimiento)
                                    .reduce((a, b) => a + b) /
                                filasCasa.length;
                        final alertasCasa =
                            alertasPorCasa[casa.id]?.length ?? 0;
                        return Container(
                          width: 210,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FBFE),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: const Color(0xFFDCE7F0)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                casa.nombre,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF1B1D2E),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${cumplimientoCasa.toStringAsFixed(0)}% de avance',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF1F2E4D),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${filasCasa.length} filas · $alertasCasa alertas',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF6B7084),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFE1E4EE)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Alertas de plazo',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1B1D2E),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Filas que están atrasadas o próximas a cumplir su fecha de término dentro de ${_nombreMes(_mesVisible)}${casasVisibles.length > 1 ? ' para las casas visibles' : ''}.',
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF6B7084),
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (alertas.isEmpty)
                    Text(
                      'No hay alertas activas para esta selección en ${_nombreMes(_mesVisible)}.',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF6B7084),
                      ),
                    )
                  else
                    ...alertas.map((fila) {
                      final partida =
                          _partidasRepository.obtenerPorId(fila.partidaId);
                      final estadoVisual =
                          _planillaRepository.obtenerEstadoVisual(
                        fila,
                        fechaReferencia: fechaReferenciaPlanilla,
                        mesVisible: _mesVisible,
                      );
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _colorEstadoFila(estadoVisual)
                              .withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: _colorEstadoFila(estadoVisual)
                                .withValues(alpha: 0.25),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              estadoVisual == EstadoFilaProgramacion.atrasada
                                  ? Icons.warning_amber_rounded
                                  : Icons.notifications_active_outlined,
                              color: _colorEstadoFila(estadoVisual),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                '${casas.firstWhere((casa) => casa.id == fila.casaId, orElse: () => casaPrincipal ?? casaActiva).nombre} · ${partida?.nombre ?? fila.partidaId} · ${_etiquetaResponsable(fila)} · vence ${_formatearFecha(fila.fechaTermino)}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF1B1D2E),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFE1E4EE)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Tabla de programación',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1B1D2E),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Vista tipo planilla por actividad, responsable, casa y días del calendario. Toca una celda para registrar avance diario.',
                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF6B7084),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...casasVisibles.map((casa) {
                    final filasCasa = filasPorCasa[casa.id] ?? const [];
                    final cumplimientoCasa = filasCasa.isEmpty
                        ? 0.0
                        : filasCasa
                                .map((fila) => fila.porcentajeCumplimiento)
                                .reduce((a, b) => a + b) /
                            filasCasa.length;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (casasVisibles.length > 1) ...[
                            Row(
                              children: [
                                Text(
                                  casa.nombre,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF1B1D2E),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                _chipResumen(
                                  '${cumplimientoCasa.toStringAsFixed(0)}% avance',
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                          ],
                          _buildTablaPlanilla(
                            casa: casa,
                            filas: filasCasa,
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

enum _OrigenPlanilla {
  actividad,
  responsable,
  casa,
  datoExtra,
  meta,
  general,
}

enum _ModoVistaCasas {
  unaCasa,
  todas,
  comparar,
}
