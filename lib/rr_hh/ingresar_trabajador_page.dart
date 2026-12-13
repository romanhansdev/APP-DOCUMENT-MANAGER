import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../data/contratos_data.dart';
import '../data/documentos_trabajador_data.dart';
import '../data/rrhh_obras_data.dart';
import '../data/trabajadores_data.dart';
import 'cedula/camara_cedula.dart';
import 'cedula/datos_cedula.dart';
import 'cedula/escaner_cedula_page.dart';
import 'rrhh_ui.dart';

class IngresarTrabajadorPage extends StatefulWidget {
  const IngresarTrabajadorPage({super.key});

  @override
  State<IngresarTrabajadorPage> createState() => _IngresarTrabajadorPageState();
}

class _IngresarTrabajadorPageState extends State<IngresarTrabajadorPage> {
  final nombresController = TextEditingController();
  final apellidosController = TextEditingController();
  final documentoController = TextEditingController();
  final nacionalidadController = TextEditingController();
  final empresaController = TextEditingController();
  final emailController = TextEditingController();
  final direccionController = TextEditingController();
  final comunaController = TextEditingController();
  final regionController = TextEditingController();
  final procedenciaController = TextEditingController();
  final afpController = TextEditingController();
  final saludController = TextEditingController();
  final cargoController = TextEditingController();

  String tipoEmpresa = 'Empresa mandante';
  String tipoContrato = 'Plazo fijo';
  String? obraSeleccionada;

  DateTime? fechaInicio;
  DateTime? fechaTermino;
  DateTime? fechaNacimiento;
  String sexo = '';

  /// Lectura de la cédula (si se escaneó) y los campos que vinieron de ella.
  ResultadoEscaneoCedula? _cedula;
  final Set<String> _desdeCedula = {};
  String? archivoContractualPath;

  bool _argumentosAplicados = false;
  bool _esRenovacion = false;
  bool _mostrarErrores = false;

  bool get esIndefinido => tipoContrato == 'Plazo indefinido';
  bool get esAnexo => tipoContrato == 'Anexo';
  bool get rutExiste =>
      TrabajadoresData.existeTrabajador(documentoController.text.trim());
  bool get esRenovacion => _esRenovacion;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_argumentosAplicados) return;
    _argumentosAplicados = true;

    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is! Map) return;

    final cedula = args['cedula'];
    if (cedula is ResultadoEscaneoCedula) {
      _aplicarCedula(cedula);
      return;
    }

    final rut = args['rut'];
    final modo = args['modo'];
    _esRenovacion = modo == 'renovacion';

    if (rut is String && rut.trim().isNotEmpty) {
      documentoController.text = rut.trim();
      _cargarDatosExistentes(rut.trim());
    }

    if (modo == 'anexo') {
      tipoContrato = 'Anexo';
    }

    if (_esRenovacion) {
      _prepararRenovacion(
          rut is String ? rut.trim() : documentoController.text.trim());
    }
  }

  void _cargarDatosExistentes(String rut) {
    final trabajador = TrabajadoresData.obtenerPorRut(rut);
    if (trabajador == null) return;

    nombresController.text = trabajador['nombres'] ?? '';
    apellidosController.text = trabajador['apellidos'] ?? '';
    nacionalidadController.text = trabajador['nacionalidad'] ?? '';
    empresaController.text = trabajador['empresa'] ?? '';
    emailController.text = trabajador['email'] ?? '';
    direccionController.text = trabajador['direccion'] ?? '';
    comunaController.text = trabajador['comuna'] ?? '';
    regionController.text = trabajador['region'] ?? '';
    procedenciaController.text = trabajador['procedencia'] ?? '';
    afpController.text = trabajador['afp'] ?? '';
    saludController.text = trabajador['salud'] ?? '';
    cargoController.text = trabajador['cargo'] ?? '';
    fechaNacimiento =
        DateTime.tryParse((trabajador['fecha_nacimiento'] ?? '').toString());
    sexo = (trabajador['sexo'] ?? '').toString();
    obraSeleccionada = (trabajador['hito'] ?? '').toString().trim().isEmpty
        ? null
        : (trabajador['hito'] ?? '').toString().trim();

    if ((trabajador['tipo_empresa'] ?? '').toString().isNotEmpty) {
      tipoEmpresa = trabajador['tipo_empresa'];
    }

    setState(() {});
  }

  Future<void> _escanearCedula() async {
    final r = await Navigator.push<ResultadoEscaneoCedula>(
      context,
      MaterialPageRoute(builder: (_) => const EscanerCedulaPage()),
    );
    if (r != null && mounted) _aplicarCedula(r);
  }

  /// Llena la ficha con lo leído. Si el RUT ya está en RR.HH., parte desde su ficha.
  void _aplicarCedula(ResultadoEscaneoCedula r) {
    final d = r.datos;
    final existente = trabajadorPorRun(d.run);
    final rut = existente != null ? (existente['rut'] ?? '').toString() : d.run;
    documentoController.text = rut;
    if (existente != null) _cargarDatosExistentes(rut);
    void poner(TextEditingController c, String v, String etiqueta) {
      if (v.trim().isEmpty) return;
      c.text = v.trim();
      _desdeCedula.add(etiqueta);
    }

    _desdeCedula.clear();
    if (rut.isNotEmpty) _desdeCedula.add('Numero de documento / RUT');
    poner(nombresController, d.nombres, 'Nombres');
    poner(apellidosController, d.apellidos, 'Apellidos');
    poner(nacionalidadController, d.nacionalidad, 'Nacionalidad');
    if (d.fechaNacimiento != null) {
      fechaNacimiento = d.fechaNacimiento;
      _desdeCedula.add('Fecha de nacimiento');
    }
    if (d.sexo.isNotEmpty) {
      sexo = d.sexo;
      _desdeCedula.add('Sexo');
    }
    setState(() => _cedula = r);
  }

  void _guardarFotosCedula(String rut) {
    final c = _cedula;
    if (c == null) return;
    for (final (lado, ruta) in [
      ('frente', c.fotoFrentePath),
      ('reverso', c.fotoReversoPath)
    ]) {
      if (ruta == null) continue;
      DocumentosTrabajadorData.agregarDocumento(
        rutTrabajador: rut,
        tipoDocumento: 'Cédula de identidad',
        nombreArchivo: 'cedula_$lado.jpg',
        descripcion: 'Cédula de identidad ($lado), escaneada al ingresar',
        archivoPath: ruta,
      );
    }
  }

  void _prepararRenovacion(String rut) {
    final contratoBase = ContratosData.obtenerContratoBasePreferido(rut);
    if (contratoBase == null) {
      return;
    }

    final tipoAnterior = (contratoBase['tipo'] ?? '').toString();
    if (tipoAnterior.isNotEmpty && tipoAnterior != 'Anexo') {
      tipoContrato = tipoAnterior;
    }

    final hitoAnterior = (contratoBase['hito'] ?? '').toString().trim();
    obraSeleccionada = hitoAnterior.isEmpty ? obraSeleccionada : hitoAnterior;

    fechaInicio = null;
    fechaTermino = null;
    archivoContractualPath = null;
    setState(() {});
  }

  bool camposValidos() {
    return _camposFaltantes().isEmpty;
  }

  List<String> _camposFaltantes() {
    final faltantes = <String>[];
    final rut = documentoController.text.trim();

    if (rut.isEmpty) {
      faltantes.add('Numero de documento / RUT');
    }

    if (!rutExiste) {
      if (nombresController.text.trim().isEmpty) faltantes.add('Nombres');
      if (apellidosController.text.trim().isEmpty) faltantes.add('Apellidos');
      if (nacionalidadController.text.trim().isEmpty) {
        faltantes.add('Nacionalidad');
      }
      if (empresaController.text.trim().isEmpty) faltantes.add('Empresa');
      if (emailController.text.trim().isEmpty) faltantes.add('Correo');
    }

    if ((obraSeleccionada ?? '').trim().isEmpty) {
      faltantes.add('Obra asignada');
    }

    if (fechaInicio == null) {
      faltantes.add('Fecha de inicio');
    }

    if (!esIndefinido && fechaTermino == null) {
      faltantes
          .add(esAnexo ? 'Fecha de termino del anexo' : 'Fecha de termino');
    }

    if (esAnexo && rut.isNotEmpty && !ContratosData.tieneContratoBase(rut)) {
      faltantes.add('Contrato base del trabajador');
    }
    if (esRenovacion && rut.isNotEmpty && !rutExiste) {
      faltantes.add('Trabajador existente para renovar');
    }

    return faltantes;
  }

  Future<void> seleccionarFecha(BuildContext context, bool inicio) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (picked == null) return;

    setState(() {
      if (inicio) {
        fechaInicio = picked;
      } else {
        fechaTermino = picked;
      }
    });
  }

  Future<void> guardarTrabajador() async {
    final faltantes = _camposFaltantes();
    if (faltantes.isNotEmpty) {
      setState(() => _mostrarErrores = true);
      final mensaje = esAnexo &&
              !ContratosData.tieneContratoBase(documentoController.text.trim())
          ? 'El anexo requiere un contrato base'
          : esRenovacion && !rutExiste
              ? 'La renovacion requiere un trabajador ya registrado'
              : 'Faltan: ${faltantes.join(', ')}';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(mensaje),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _mostrarErrores = false);

    final rut = documentoController.text.trim();

    if (esAnexo) {
      ContratosData.agregarAnexo(
        rut: rut,
        fechaInicio: fechaInicio!,
        fechaTermino: fechaTermino!,
        archivoPath: archivoContractualPath,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Anexo registrado correctamente'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context);
      return;
    }

    final trabajador = {
      'rut': rut,
      'nombres': nombresController.text.trim(),
      'apellidos': apellidosController.text.trim(),
      'nacionalidad': nacionalidadController.text.trim(),
      'empresa': empresaController.text.trim(),
      'tipo_empresa': tipoEmpresa,
      'tipo_contrato': tipoContrato,
      'hito': obraSeleccionada?.trim(),
      'estado': 'Vigente',
      'fecha_inicio': fechaInicio!.toIso8601String(),
      'fecha_termino': esIndefinido ? null : fechaTermino?.toIso8601String(),
      'email': emailController.text.trim(),
      'direccion': direccionController.text.trim(),
      'comuna': comunaController.text.trim(),
      'region': regionController.text.trim(),
      'procedencia': procedenciaController.text.trim(),
      'afp': afpController.text.trim(),
      'salud': saludController.text.trim(),
      'cargo': cargoController.text.trim(),
      'fecha_nacimiento': fechaNacimiento?.toIso8601String(),
      'sexo': sexo,
      if (_cedula != null) ...{
        'cedula_numero': _cedula!.datos.numeroDocumento,
        'cedula_vencimiento': _cedula!.datos.vencimiento?.toIso8601String(),
        'origen_datos': 'cedula',
      },
    };

    if (rutExiste) {
      TrabajadoresData.actualizarTrabajador(rut, {
        ...TrabajadoresData.obtenerPorRut(rut)!,
        ...trabajador,
      });
    } else {
      TrabajadoresData.agregarTrabajador(trabajador);
    }

    _guardarFotosCedula(rut);

    ContratosData.agregarContrato(
      rut: rut,
      tipo: tipoContrato,
      empresa: empresaController.text.trim(),
      fechaInicio: fechaInicio,
      fechaTermino: esIndefinido ? null : fechaTermino,
      hito: obraSeleccionada?.trim(),
      archivoPath: archivoContractualPath,
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          esRenovacion
              ? 'Renovacion registrada correctamente'
              : rutExiste
                  ? 'Contrato registrado correctamente'
                  : 'Trabajador registrado correctamente',
        ),
        backgroundColor: Colors.green,
      ),
    );

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final camposFaltantes = _camposFaltantes().toSet();
    final tituloPantalla = esAnexo
        ? 'Subir anexo'
        : esRenovacion
            ? 'Renovar contrato'
            : 'Ingresar trabajador';
    final tituloContrato = esAnexo
        ? 'Datos del anexo'
        : esRenovacion
            ? 'Datos de la renovacion'
            : 'Vinculo laboral';
    final descripcionContrato = esAnexo
        ? 'Adjunta una modificacion al contrato vigente del trabajador.'
        : esRenovacion
            ? 'Registra un nuevo periodo contractual para un trabajador existente.'
            : 'Crea la ficha del trabajador y carga su primer contrato.';
    final etiquetaBoton = esAnexo
        ? 'Guardar anexo'
        : esRenovacion
            ? 'Guardar renovacion'
            : rutExiste
                ? 'Guardar contrato'
                : 'Guardar trabajador';

    return Scaffold(
      appBar: RrhhUi.appBar(tituloPantalla),
      backgroundColor: RrhhUi.background,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!esAnexo && (_cedula != null || escaneoDisponible)) ...[
              _tarjetaCedula(),
              const SizedBox(height: 20),
            ],
            _sectionTitle('Datos basicos'),
            _sectionCard(
              children: [
                _input(nombresController, 'Nombres', camposFaltantes),
                _input(apellidosController, 'Apellidos', camposFaltantes),
                _input(
                  documentoController,
                  'Numero de documento / RUT',
                  camposFaltantes,
                ),
                _input(
                  nacionalidadController,
                  'Nacionalidad',
                  camposFaltantes,
                ),
                _dateField(
                  label: 'Fecha de nacimiento',
                  value: fechaNacimiento,
                  camposFaltantes: camposFaltantes,
                  onTap: _elegirNacimiento,
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: DropdownButtonFormField<String>(
                    key: ValueKey('sexo-$sexo'),
                    initialValue: sexo.isEmpty ? null : sexo,
                    decoration: RrhhUi.inputDecoration(
                      'Sexo',
                      icon: Icons.wc_outlined,
                      helper: _desdeCedula.contains('Sexo')
                          ? 'Tomado de la cédula'
                          : null,
                    ),
                    items: const [
                      DropdownMenuItem(
                          value: 'Masculino', child: Text('Masculino')),
                      DropdownMenuItem(
                          value: 'Femenino', child: Text('Femenino')),
                    ],
                    onChanged: (v) => setState(() => sexo = v ?? ''),
                  ),
                ),
                _input(emailController, 'Correo', camposFaltantes),
                _input(direccionController, 'Direccion'),
                _input(comunaController, 'Comuna'),
                _input(regionController, 'Region'),
                _input(procedenciaController, 'Procedencia'),
              ],
            ),
            const SizedBox(height: 20),
            _sectionTitle(tituloContrato),
            _sectionCard(
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      descripcionContrato,
                      style: const TextStyle(
                        color: RrhhUi.textMuted,
                        height: 1.35,
                      ),
                    ),
                  ),
                ),
                _input(empresaController, 'Empresa', camposFaltantes),
                DropdownButtonFormField<String>(
                  initialValue: tipoEmpresa,
                  decoration: RrhhUi.inputDecoration(
                    'Tipo de empresa',
                    icon: Icons.apartment_outlined,
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'Empresa mandante',
                      child: Text('Empresa mandante'),
                    ),
                    DropdownMenuItem(
                      value: 'Contratista',
                      child: Text('Contratista'),
                    ),
                    DropdownMenuItem(
                      value: 'Otra',
                      child: Text('Otra'),
                    ),
                  ],
                  onChanged: (v) => setState(() => tipoEmpresa = v!),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: tipoContrato,
                  decoration: RrhhUi.inputDecoration(
                    'Tipo de contrato',
                    icon: Icons.badge_outlined,
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: 'Plazo fijo',
                      child: Text('Plazo fijo'),
                    ),
                    const DropdownMenuItem(
                      value: 'Plazo indefinido',
                      child: Text('Plazo indefinido'),
                    ),
                    const DropdownMenuItem(
                      value: 'Obra o faena',
                      child: Text('Obra o faena'),
                    ),
                    if (rutExiste)
                      const DropdownMenuItem(
                        value: 'Anexo',
                        child: Text('Anexo'),
                      ),
                  ],
                  onChanged: (v) => setState(() => tipoContrato = v!),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: rrhhObras.contains(obraSeleccionada)
                      ? obraSeleccionada
                      : null,
                  decoration: RrhhUi.inputDecoration(
                    'Obra asignada',
                    icon: Icons.location_city_outlined,
                  ).copyWith(
                    errorText: _errorText('Obra asignada', camposFaltantes),
                  ),
                  items: rrhhObras
                      .map(
                        (obra) => DropdownMenuItem(
                          value: obra,
                          child: Text(obra),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    setState(() {
                      obraSeleccionada = value;
                    });
                  },
                ),
                const SizedBox(height: 12),
                _input(cargoController, 'Cargo / oficio'),
                _input(afpController, 'AFP'),
                _input(saludController, 'Sistema de salud'),
                const SizedBox(height: 8),
                _dateField(
                  label: 'Fecha de inicio',
                  value: fechaInicio,
                  camposFaltantes: camposFaltantes,
                  onTap: () => seleccionarFecha(context, true),
                ),
                if (!esIndefinido)
                  _dateField(
                    label: esAnexo
                        ? 'Fecha de termino del anexo'
                        : 'Fecha de termino',
                    value: fechaTermino,
                    camposFaltantes: camposFaltantes,
                    onTap: () => seleccionarFecha(context, false),
                  ),
                const SizedBox(height: 8),
                _buildArchivoContractualCard(),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pushNamed(
                        context,
                        '/contratos_trabajador',
                        arguments: documentoController.text.trim(),
                      );
                    },
                    icon: const Icon(Icons.folder),
                    label: const Text('Contratos'),
                    style: RrhhUi.secondaryButtonStyle,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pushNamed(
                        context,
                        '/documentos_trabajador',
                        arguments: documentoController.text.trim(),
                      );
                    },
                    icon: const Icon(Icons.folder_open),
                    label: const Text('Documentos'),
                    style: RrhhUi.secondaryButtonStyle,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: guardarTrabajador,
                style: RrhhUi.primaryButtonStyle,
                child: Text(etiquetaBoton),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: RrhhUi.textPrimary,
        ),
      ),
    );
  }

  Widget _sectionCard({required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: RrhhUi.cardDecoration(),
      child: Column(children: children),
    );
  }

  Widget _input(
    TextEditingController controller,
    String label, [
    Set<String> camposFaltantes = const <String>{},
  ]) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        onChanged: (_) {
          if (_mostrarErrores) {
            setState(() {});
          }
        },
        decoration: RrhhUi.inputDecoration(
          label,
          icon: _iconForLabel(label),
          helper: _desdeCedula.contains(label) ? 'Tomado de la cédula' : null,
        ).copyWith(errorText: _errorText(label, camposFaltantes)),
      ),
    );
  }

  Future<void> _elegirNacimiento() async {
    final hoy = DateTime.now();
    final r = await showDatePicker(
      context: context,
      initialDate: fechaNacimiento ?? DateTime(hoy.year - 30),
      firstDate: DateTime(1920),
      lastDate: hoy,
    );
    if (r != null) setState(() => fechaNacimiento = r);
  }

  /// Arriba del formulario: invita a escanear o muestra lo que se tomó de la cédula.
  Widget _tarjetaCedula() {
    final c = _cedula;
    final leidos = c?.datos.cantidadDatos ?? 0;
    return Container(
      key: const ValueKey('tarjeta-cedula'),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: RrhhUi.cardDecoration(
        color: c == null ? RrhhUi.surface : const Color(0xFFF0FAF5),
        highlighted: c != null,
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color:
                  c == null ? const Color(0xFFFFF1E6) : const Color(0xFFDDF3E8),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              c == null
                  ? Icons.document_scanner_outlined
                  : Icons.verified_outlined,
              color:
                  c == null ? const Color(0xFFF07A1A) : const Color(0xFF1E9E63),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  c == null
                      ? 'Escanear cédula'
                      : '$leidos datos tomados de la cédula',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: RrhhUi.textPrimary),
                ),
                const SizedBox(height: 2),
                Text(
                  c == null
                      ? 'Llena nombre, RUT, nacionalidad, nacimiento y sexo con la cámara.'
                      : [
                          if (c.fotoFrentePath != null ||
                              c.fotoReversoPath != null)
                            'La foto queda en Documentos.',
                          'Revisa y completa el resto.',
                        ].join(' '),
                  style: const TextStyle(color: RrhhUi.textMuted, height: 1.3),
                ),
              ],
            ),
          ),
          if (escaneoDisponible)
            TextButton(
              key: const ValueKey('boton-escanear-cedula'),
              onPressed: _escanearCedula,
              style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFFF07A1A)),
              child: Text(c == null ? 'Escanear' : 'Repetir'),
            ),
        ],
      ),
    );
  }

  String? _errorText(String label, Set<String> camposFaltantes) {
    if (!_mostrarErrores || !camposFaltantes.contains(label)) {
      return null;
    }
    return 'Campo obligatorio';
  }

  Widget _dateField({
    required String label,
    required DateTime? value,
    required Set<String> camposFaltantes,
    required VoidCallback onTap,
  }) {
    final tieneError = _mostrarErrores && camposFaltantes.contains(label);
    final textoFecha = value == null
        ? label
        : label == 'Fecha de nacimiento'
            ? fechaCorta(value)
            : '${label.replaceFirst('Fecha de ', '')}: ${value.toLocal().toString().split(' ')[0]}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: InputDecorator(
          decoration: RrhhUi.inputDecoration(
            label,
            icon: Icons.calendar_today,
          ).copyWith(
            errorText: tieneError ? 'Campo obligatorio' : null,
          ),
          child: Text(
            textoFecha,
            style: TextStyle(
              color: value == null ? RrhhUi.textMuted : RrhhUi.textPrimary,
              fontSize: 16,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildArchivoContractualCard() {
    final label = esAnexo
        ? 'Archivo del anexo'
        : esRenovacion
            ? 'Archivo de la renovacion'
            : 'Archivo del contrato';
    final nombreArchivo = archivoContractualPath?.split(RegExp(r'[\\/]')).last;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: RrhhUi.surfaceSoft,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: RrhhUi.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: RrhhUi.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            nombreArchivo ?? 'Puedes adjuntar PDF, JPG o PNG del documento.',
            style: const TextStyle(
              color: RrhhUi.textMuted,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _seleccionarArchivoContractual,
                  icon: const Icon(Icons.upload_file_outlined),
                  label: Text(
                    nombreArchivo == null ? 'Subir archivo' : 'Cambiar archivo',
                  ),
                  style: RrhhUi.secondaryButtonStyle,
                ),
              ),
              if (archivoContractualPath != null) ...[
                const SizedBox(width: 10),
                IconButton(
                  onPressed: () {
                    setState(() {
                      archivoContractualPath = null;
                    });
                  },
                  icon: const Icon(
                    Icons.close_rounded,
                    color: RrhhUi.textMuted,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _seleccionarArchivoContractual() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
    );

    final file = result?.files.single;
    final path = kIsWeb ? file?.name : file?.path;
    if (path == null || path.trim().isEmpty) {
      return;
    }

    setState(() {
      archivoContractualPath = path;
    });
  }

  IconData _iconForLabel(String label) {
    final lower = label.toLowerCase();
    if (lower.contains('correo')) return Icons.alternate_email_rounded;
    if (lower.contains('rut') || lower.contains('documento')) {
      return Icons.badge_outlined;
    }
    if (lower.contains('empresa')) return Icons.business_outlined;
    if (lower.contains('direccion')) return Icons.home_outlined;
    if (lower.contains('comuna') || lower.contains('region')) {
      return Icons.place_outlined;
    }
    if (lower.contains('cargo')) return Icons.work_outline_rounded;
    if (lower.contains('salud')) return Icons.favorite_border_rounded;
    if (lower.contains('afp')) return Icons.account_balance_outlined;
    if (lower.contains('faena') || lower.contains('hito')) {
      return Icons.construction_outlined;
    }
    return Icons.edit_outlined;
  }

  @override
  void dispose() {
    nombresController.dispose();
    apellidosController.dispose();
    documentoController.dispose();
    nacionalidadController.dispose();
    empresaController.dispose();
    emailController.dispose();
    direccionController.dispose();
    comunaController.dispose();
    regionController.dispose();
    procedenciaController.dispose();
    afpController.dispose();
    saludController.dispose();
    cargoController.dispose();
    super.dispose();
  }
}
