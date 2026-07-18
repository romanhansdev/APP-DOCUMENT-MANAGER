import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/charlas_seguridad_catalogo_data.dart';
import '../data/charlas_seguridad_data.dart';
import '../data/prevencion_session.dart';
import '../models/asistente_charla_model.dart';
import '../models/charla_seguridad_catalogo_model.dart';
import '../models/charla_seguridad_model.dart';
import '../models/usuario_prevencion_model.dart';

class CargarCharlasDiariasPage extends StatefulWidget {
  const CargarCharlasDiariasPage({super.key});

  @override
  State<CargarCharlasDiariasPage> createState() =>
      _CargarCharlasDiariasPageState();
}

class _CargarCharlasDiariasPageState extends State<CargarCharlasDiariasPage> {
  static const _codigoFormato = 'GDR_AST_01';
  static const _revisionFormato = 'Rev. 01';
  static const _fechaRevisionFormato = '17/07/2026';

  final _repository = CharlasSeguridadRepository.instance;
  final _catalogo = CharlasSeguridadCatalogoRepository.instance;
  final _dateFormat = DateFormat('dd/MM/yyyy');
  final _monthFormat = DateFormat('MMMM yyyy', 'es_CL');
  final _temaController = TextEditingController();
  final _responsableController = TextEditingController();
  final _observacionesController = TextEditingController();
  final _asistenteNombreController = TextEditingController();
  final _asistenteRutController = TextEditingController();

  PlantillaCharlaSeguridad? _plantillaSeleccionada;
  UsuarioPrevencion? _supervisorSeleccionado;
  DateTime _mesVisible = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _fechaSeleccionada = DateTime.now();
  CharlaSeguridad? _charlaSeleccionada;
  final Set<String> _trabajosSeleccionados = <String>{};
  final Set<String> _recursosSeleccionados = <String>{};
  final Set<String> _riesgosSeleccionados = <String>{};
  final Set<String> _medidasSeleccionadas = <String>{};
  final List<AsistenteCharla> _asistentes = <AsistenteCharla>[];
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _plantillaSeleccionada =
        _catalogo.todas.isEmpty ? null : _catalogo.todas.first;
    _inicializarSupervisor();
    _abrirDia(_fechaSeleccionada);
  }

  @override
  void dispose() {
    _temaController.dispose();
    _responsableController.dispose();
    _observacionesController.dispose();
    _asistenteNombreController.dispose();
    _asistenteRutController.dispose();
    super.dispose();
  }

  void _inicializarSupervisor() {
    final obra = PrevencionSession.instance.obraActiva;
    if (obra == null) {
      return;
    }

    final supervisores =
        PrevencionSession.instance.obtenerSupervisoresDeObra(obra.id);
    _supervisorSeleccionado = supervisores.isEmpty ? null : supervisores.first;
  }

  List<String> _trabajosPlantilla(PlantillaCharlaSeguridad? plantilla) {
    return plantilla?.trabajosOperacion.isNotEmpty == true
        ? plantilla!.trabajosOperacion
        : CharlasSeguridadCatalogoRepository.trabajosOperacionBase;
  }

  List<String> _recursosPlantilla(PlantillaCharlaSeguridad? plantilla) {
    return plantilla?.recursosUtilizados.isNotEmpty == true
        ? plantilla!.recursosUtilizados
        : CharlasSeguridadCatalogoRepository.recursosUtilizadosBase;
  }

  List<String> _riesgosPlantilla(PlantillaCharlaSeguridad? plantilla) {
    return plantilla?.riesgosClaves.isNotEmpty == true
        ? plantilla!.riesgosClaves
        : CharlasSeguridadCatalogoRepository.riesgosInherentesBase;
  }

  List<String> _medidasPlantilla(PlantillaCharlaSeguridad? plantilla) {
    return plantilla?.medidasPrevencion.isNotEmpty == true
        ? plantilla!.medidasPrevencion
        : CharlasSeguridadCatalogoRepository.medidasPrevencionBase;
  }

  void _aplicarPlantilla(PlantillaCharlaSeguridad? plantilla) {
    _plantillaSeleccionada = plantilla;
    _temaController.text = plantilla?.tema ?? '';
    _trabajosSeleccionados
      ..clear()
      ..addAll(_trabajosPlantilla(plantilla).take(2));
    _recursosSeleccionados
      ..clear()
      ..addAll(_recursosPlantilla(plantilla).take(2));
    _riesgosSeleccionados
      ..clear()
      ..addAll(_riesgosPlantilla(plantilla).take(3));
    _medidasSeleccionadas
      ..clear()
      ..addAll(_medidasPlantilla(plantilla).take(3));
  }

  void _abrirDia(DateTime fecha) {
    final obra = PrevencionSession.instance.obraActiva;
    if (obra == null) {
      return;
    }

    final normalizada = DateTime(fecha.year, fecha.month, fecha.day);
    final existente =
        _repository.obtenerPrimeraPorObraYFecha(obra.id, normalizada);

    setState(() {
      _fechaSeleccionada = normalizada;
      _mesVisible = DateTime(normalizada.year, normalizada.month);
      _charlaSeleccionada = existente;

      if (existente == null) {
        _aplicarPlantilla(_plantillaSeleccionada);
        final supervisor = _supervisorSeleccionado;
        _responsableController.text = supervisor?.nombre ?? '';
        _observacionesController.clear();
        _asistentes.clear();
      } else {
        _plantillaSeleccionada = existente.plantillaId == null
            ? _plantillaSeleccionada
            : _catalogo.obtenerPorId(existente.plantillaId!);
        _temaController.text = existente.tema;
        _responsableController.text = existente.supervisor;
        _observacionesController.text = existente.observaciones;
        _trabajosSeleccionados
          ..clear()
          ..addAll(existente.trabajosOperacion);
        _recursosSeleccionados
          ..clear()
          ..addAll(existente.recursosUtilizados);
        _riesgosSeleccionados
          ..clear()
          ..addAll(existente.riesgosClaves);
        _medidasSeleccionadas
          ..clear()
          ..addAll(existente.medidasPrevencion);
        _asistentes
          ..clear()
          ..addAll(existente.asistentesDetalle);
        final supervisores =
            PrevencionSession.instance.obtenerSupervisoresDeObra(obra.id);
        _supervisorSeleccionado =
            supervisores.cast<UsuarioPrevencion?>().firstWhere(
                  (item) =>
                      item?.id == existente.supervisorId ||
                      item?.nombre == existente.supervisor,
                  orElse: () => _supervisorSeleccionado,
                );
      }
    });
  }

  void _cambiarMes(int delta) {
    setState(() {
      _mesVisible = DateTime(_mesVisible.year, _mesVisible.month + delta);
    });
  }

  void _toggleItem(Set<String> destino, String item, bool value) {
    setState(() {
      if (value) {
        destino.add(item);
      } else {
        destino.remove(item);
      }
    });
  }

  void _agregarAsistente() {
    final nombre = _asistenteNombreController.text.trim();
    final rut = _asistenteRutController.text.trim();
    if (nombre.isEmpty) {
      return;
    }

    setState(() {
      _asistentes.add(
        AsistenteCharla(
          nombre: nombre,
          rut: rut.isEmpty ? null : rut,
          observacion: 'Firma pendiente en registro físico',
        ),
      );
      _asistenteNombreController.clear();
      _asistenteRutController.clear();
    });
  }

  void _quitarAsistente(int index) {
    setState(() {
      _asistentes.removeAt(index);
    });
  }

  CharlaSeguridad _buildCharla({
    required String id,
    required DateTime fecha,
    required PlantillaCharlaSeguridad? plantilla,
    required UsuarioPrevencion supervisor,
    required String responsable,
  }) {
    final session = PrevencionSession.instance;
    final obra = session.obraActiva!;
    final usuario = session.usuarioActivo!;
    final programaId =
        'PM-${fecha.year}-${fecha.month.toString().padLeft(2, '0')}-${obra.id}';

    return CharlaSeguridad(
      id: id,
      obraId: obra.id,
      obraNombre: obra.nombre,
      registradoPor: usuario.nombre,
      supervisorId: supervisor.id,
      plantillaId: plantilla?.id,
      categoria: plantilla?.categoria,
      supervisor: responsable,
      sector: 'Charla diaria',
      tema: _temaController.text.trim(),
      objetivo: plantilla?.objetivo ?? '',
      acuerdos: plantilla?.acuerdos ?? '',
      asistentes: _asistentes.map((asistente) => asistente.nombre).toList(),
      asistentesDetalle: List<AsistenteCharla>.from(_asistentes),
      trabajosOperacion: _trabajosSeleccionados.toList()..sort(),
      recursosUtilizados: _recursosSeleccionados.toList()..sort(),
      riesgosClaves: _riesgosSeleccionados.toList()..sort(),
      medidasPrevencion: _medidasSeleccionadas.toList()..sort(),
      referenciasNormativas:
          List<String>.from(plantilla?.referenciasNormativas ?? const []),
      fuentesApoyo: plantilla?.fuentes
              .map((fuente) => '${fuente.entidad}: ${fuente.titulo}')
              .toList() ??
          const [],
      observaciones: _observacionesController.text.trim(),
      evidenciaPath: _charlaSeleccionada?.evidenciaPath,
      fotoPersonalPath: _charlaSeleccionada?.fotoPersonalPath,
      fotoRegistroFirmadoPath: _charlaSeleccionada?.fotoRegistroFirmadoPath,
      fecha: fecha,
      generadaDesdePrograma: true,
      programaMensualId: programaId,
      programaMensualNombre:
          'Programa mensual ${fecha.month.toString().padLeft(2, '0')} - ${obra.nombre}',
      estado: _charlaSeleccionada?.estado ?? EstadoCharla.pendiente,
    );
  }

  Future<void> _guardarCharla() async {
    final supervisor = _supervisorSeleccionado;
    final obra = PrevencionSession.instance.obraActiva;
    final responsable = _responsableController.text.trim();
    final tema = _temaController.text.trim();

    if (supervisor == null ||
        obra == null ||
        responsable.isEmpty ||
        tema.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Completa responsable, tema y supervisor.'),
        ),
      );
      return;
    }

    setState(() {
      _guardando = true;
    });

    try {
      final charla = _buildCharla(
        id: _charlaSeleccionada?.id ?? _repository.generarNuevoId(),
        fecha: _fechaSeleccionada,
        plantilla: _plantillaSeleccionada,
        supervisor: supervisor,
        responsable: responsable,
      );

      if (_charlaSeleccionada == null) {
        _repository.agregarCharla(charla);
      } else {
        _repository.actualizarCharla(charla);
      }

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _charlaSeleccionada == null
                ? 'Charla diaria cargada correctamente.'
                : 'Charla diaria actualizada correctamente.',
          ),
        ),
      );
      _abrirDia(_fechaSeleccionada);
    } finally {
      if (mounted) {
        setState(() {
          _guardando = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = PrevencionSession.instance;
    final usuario = session.usuarioActivo;
    final obra = session.obraActiva;

    if (usuario == null || usuario.rol == RolPrevencion.supervisor) {
      return const Scaffold(
        body: Center(
          child: Text(
            'Solo el Administrador o Prevencionista puede cargar charlas.',
          ),
        ),
      );
    }

    if (obra == null) {
      return const Scaffold(
        body: Center(child: Text('Selecciona una obra para cargar charlas.')),
      );
    }

    final supervisores = session.obtenerSupervisoresDeObra(obra.id);
    final cargadasMes = _repository.contarCharlasDelMes(
      obraId: obra.id,
      mes: _mesVisible.month,
      anio: _mesVisible.year,
    );
    final faltantes = (20 - cargadasMes).clamp(0, 20);
    final cumple = faltantes == 0;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F4F7),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        title: const Text('Cargar Charlas Diarias'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Programa mensual - ${obra.nombre}',
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1F1F1F),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Selecciona un día del calendario para cargar o revisar la charla diaria en formato GDR_AST_01.',
              style: TextStyle(
                fontSize: 15,
                color: Color(0xFF6B6B6B),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            _buildCalendario(
              obraId: obra.id,
              cargadasMes: cargadasMes,
              faltantes: faltantes,
              cumple: cumple,
            ),
            const SizedBox(height: 20),
            _buildFormatoCharla(supervisores),
          ],
        ),
      ),
    );
  }

  Widget _buildCalendario({
    required String obraId,
    required int cargadasMes,
    required int faltantes,
    required bool cumple,
  }) {
    final primerDia = DateTime(_mesVisible.year, _mesVisible.month);
    final diasMes = DateTime(_mesVisible.year, _mesVisible.month + 1, 0).day;
    final offset = primerDia.weekday - 1;
    final celdas = offset + diasMes;
    final filas = (celdas / 7).ceil();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE6E6E6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => _cambiarMes(-1),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  _monthFormat.format(_mesVisible),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => _cambiarMes(1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: cumple ? const Color(0xFFEAF7EF) : const Color(0xFFFFF4E6),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color:
                    cumple ? const Color(0xFFB9E3C7) : const Color(0xFFFFD7A3),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  cumple
                      ? Icons.verified_outlined
                      : Icons.warning_amber_rounded,
                  color: cumple
                      ? const Color(0xFF2E9E62)
                      : const Color(0xFFE67E22),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    cumple
                        ? '$cargadasMes/20 charlas cargadas este mes.'
                        : '$cargadasMes/20 charlas cargadas este mes. Faltan $faltantes.',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Row(
            children: [
              _DiaSemana('L'),
              _DiaSemana('M'),
              _DiaSemana('M'),
              _DiaSemana('J'),
              _DiaSemana('V'),
              _DiaSemana('S'),
              _DiaSemana('D'),
            ],
          ),
          const SizedBox(height: 8),
          ...List.generate(filas, (fila) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: List.generate(7, (columna) {
                  final indice = fila * 7 + columna;
                  final dia = indice - offset + 1;
                  if (dia < 1 || dia > diasMes) {
                    return const Expanded(child: SizedBox(height: 54));
                  }

                  final fecha =
                      DateTime(_mesVisible.year, _mesVisible.month, dia);
                  final charla =
                      _repository.obtenerPrimeraPorObraYFecha(obraId, fecha);
                  final tieneCharla = charla != null;
                  final seleccionado = _fechaSeleccionada.year == fecha.year &&
                      _fechaSeleccionada.month == fecha.month &&
                      _fechaSeleccionada.day == fecha.day;

                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => _abrirDia(fecha),
                        child: Container(
                          height: 54,
                          decoration: BoxDecoration(
                            color: seleccionado
                                ? const Color(0xFF8E44AD)
                                : tieneCharla
                                    ? const Color(0xFFEAF7EF)
                                    : const Color(0xFFF7F7F7),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: seleccionado
                                  ? const Color(0xFF8E44AD)
                                  : tieneCharla
                                      ? const Color(0xFFB9E3C7)
                                      : const Color(0xFFE6E6E6),
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                dia.toString(),
                                style: TextStyle(
                                  color: seleccionado
                                      ? Colors.white
                                      : const Color(0xFF1F1F1F),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Icon(
                                tieneCharla
                                    ? Icons.check_circle
                                    : Icons.radio_button_unchecked,
                                size: 15,
                                color: seleccionado
                                    ? Colors.white
                                    : tieneCharla
                                        ? const Color(0xFF2E9E62)
                                        : const Color(0xFFB0B0B0),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildFormatoCharla(List<UsuarioPrevencion> supervisores) {
    final modo = _charlaSeleccionada == null ? 'Nueva carga' : 'Edición';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE6E6E6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildEncabezadoFormato(modo, supervisores),
          const SizedBox(height: 18),
          _buildSeccionChecklist(
            titulo: '1. Trabajo u Operación',
            items: _trabajosPlantilla(_plantillaSeleccionada),
            seleccionados: _trabajosSeleccionados,
          ),
          _buildSeccionChecklist(
            titulo: '2. Recurso Utilizado, Equipo, Herramientas',
            items: _recursosPlantilla(_plantillaSeleccionada),
            seleccionados: _recursosSeleccionados,
          ),
          _buildSeccionChecklist(
            titulo: '3. Identificación del Riesgo Inherente',
            items: _riesgosPlantilla(_plantillaSeleccionada),
            seleccionados: _riesgosSeleccionados,
          ),
          _buildSeccionChecklist(
            titulo: '4. Medidas de Prevención',
            items: _medidasPlantilla(_plantillaSeleccionada),
            seleccionados: _medidasSeleccionadas,
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _observacionesController,
            minLines: 3,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: '5. Observaciones',
              filled: true,
              fillColor: Color(0xFFF8F8F8),
            ),
          ),
          const SizedBox(height: 18),
          _buildRegistroCapacitacion(),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: _guardando ? null : _guardarCharla,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF8E44AD),
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.save_outlined),
            label: Text(
              _charlaSeleccionada == null
                  ? 'Guardar charla del día'
                  : 'Actualizar charla del día',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEncabezadoFormato(
    String modo,
    List<UsuarioPrevencion> supervisores,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            const _FormatoDato('Código', _codigoFormato),
            const _FormatoDato('N° revisión', _revisionFormato),
            const _FormatoDato('Fecha revisión', _fechaRevisionFormato),
            _FormatoDato('Modo', modo),
          ],
        ),
        const SizedBox(height: 14),
        DropdownButtonFormField<PlantillaCharlaSeguridad>(
          initialValue: _plantillaSeleccionada,
          decoration: const InputDecoration(
            labelText: 'Plantilla de charla',
            filled: true,
            fillColor: Color(0xFFF8F8F8),
          ),
          items: _catalogo.todas
              .map(
                (plantilla) => DropdownMenuItem(
                  value: plantilla,
                  child: Text(plantilla.tema),
                ),
              )
              .toList(),
          onChanged: (value) {
            setState(() {
              _aplicarPlantilla(value);
            });
          },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<UsuarioPrevencion>(
          initialValue: _supervisorSeleccionado,
          decoration: const InputDecoration(
            labelText: 'Responsable / supervisor asignado',
            filled: true,
            fillColor: Color(0xFFF8F8F8),
          ),
          items: supervisores
              .map(
                (supervisor) => DropdownMenuItem(
                  value: supervisor,
                  child: Text(supervisor.nombre),
                ),
              )
              .toList(),
          onChanged: (value) {
            setState(() {
              _supervisorSeleccionado = value;
              _responsableController.text = value?.nombre ?? '';
            });
          },
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _responsableController,
          decoration: const InputDecoration(
            labelText: 'Responsable',
            filled: true,
            fillColor: Color(0xFFF8F8F8),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _temaController,
          decoration: const InputDecoration(
            labelText: 'Tema tratado',
            filled: true,
            fillColor: Color(0xFFF8F8F8),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _FormatoDato(
                'Fecha',
                _dateFormat.format(_fechaSeleccionada),
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: _FormatoDato('Firma responsable', 'Pendiente terreno'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSeccionChecklist({
    required String titulo,
    required List<String> items,
    required Set<String> seleccionados,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1F1F1F),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: items.map((item) {
              final selected = seleccionados.contains(item);
              return FilterChip(
                label: Text(item),
                selected: selected,
                onSelected: (value) => _toggleItem(seleccionados, item, value),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildRegistroCapacitacion() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '6. Registro de Capacitación e Instrucción',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1F1F1F),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              flex: 2,
              child: TextField(
                controller: _asistenteNombreController,
                decoration: const InputDecoration(
                  labelText: 'Nombre',
                  filled: true,
                  fillColor: Color(0xFFF8F8F8),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _asistenteRutController,
                decoration: const InputDecoration(
                  labelText: 'RUT',
                  filled: true,
                  fillColor: Color(0xFFF8F8F8),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: _agregarAsistente,
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFE1E1E1)),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              const _RegistroHeader(),
              if (_asistentes.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(14),
                  child: Text('Sin asistentes cargados.'),
                )
              else
                ..._asistentes.asMap().entries.map((entry) {
                  final index = entry.key;
                  final asistente = entry.value;
                  return _RegistroRow(
                    asistente: asistente,
                    onDelete: () => _quitarAsistente(index),
                  );
                }),
            ],
          ),
        ),
      ],
    );
  }
}

class _DiaSemana extends StatelessWidget {
  const _DiaSemana(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          color: Color(0xFF6B6B6B),
        ),
      ),
    );
  }
}

class _FormatoDato extends StatelessWidget {
  const _FormatoDato(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 170),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F8F8),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE1E1E1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF6B6B6B),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: Color(0xFF1F1F1F),
            ),
          ),
        ],
      ),
    );
  }
}

class _RegistroHeader extends StatelessWidget {
  const _RegistroHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: const BoxDecoration(
        color: Color(0xFFF0ECF4),
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
      ),
      child: const Row(
        children: [
          Expanded(flex: 2, child: Text('Nombre')),
          Expanded(child: Text('RUT')),
          Expanded(child: Text('Firma')),
          SizedBox(width: 40),
        ],
      ),
    );
  }
}

class _RegistroRow extends StatelessWidget {
  const _RegistroRow({
    required this.asistente,
    required this.onDelete,
  });

  final AsistenteCharla asistente;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFECECEC))),
      ),
      child: Row(
        children: [
          Expanded(flex: 2, child: Text(asistente.nombre)),
          Expanded(child: Text(asistente.rut ?? '-')),
          Expanded(
            child: Text(
              asistente.tieneFirmaDigital ? 'Digital' : 'Física',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          SizedBox(
            width: 40,
            child: IconButton(
              onPressed: onDelete,
              icon: const Icon(Icons.close),
            ),
          ),
        ],
      ),
    );
  }
}
