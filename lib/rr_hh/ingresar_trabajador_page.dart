import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../data/contratos_data.dart';
import '../data/rrhh_obras_data.dart';
import '../data/trabajadores_data.dart';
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
  String? archivoContractualPath;

  bool _argumentosAplicados = false;
  bool _esRenovacion = false;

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
    obraSeleccionada = (trabajador['hito'] ?? '').toString().trim().isEmpty
        ? null
        : (trabajador['hito'] ?? '').toString().trim();

    if ((trabajador['tipo_empresa'] ?? '').toString().isNotEmpty) {
      tipoEmpresa = trabajador['tipo_empresa'];
    }

    setState(() {});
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
    final rut = documentoController.text.trim();
    if (rut.isEmpty || fechaInicio == null) return false;

    if (!rutExiste) {
      if (nombresController.text.trim().isEmpty ||
          apellidosController.text.trim().isEmpty ||
          nacionalidadController.text.trim().isEmpty ||
          empresaController.text.trim().isEmpty ||
          emailController.text.trim().isEmpty) {
        return false;
      }
    }

    if (!esIndefinido && fechaTermino == null) return false;

    if ((obraSeleccionada ?? '').trim().isEmpty) return false;

    if (esAnexo && !ContratosData.tieneContratoBase(rut)) return false;
    if (esRenovacion && !rutExiste) return false;

    return true;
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
    if (!camposValidos()) {
      final mensaje = esAnexo &&
              !ContratosData.tieneContratoBase(documentoController.text.trim())
          ? 'El anexo requiere un contrato base'
          : esRenovacion && !rutExiste
              ? 'La renovacion requiere un trabajador ya registrado'
              : 'Debe completar los campos obligatorios';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(mensaje),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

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
    };

    if (rutExiste) {
      TrabajadoresData.actualizarTrabajador(rut, {
        ...TrabajadoresData.obtenerPorRut(rut)!,
        ...trabajador,
      });
    } else {
      TrabajadoresData.agregarTrabajador(trabajador);
    }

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
            _sectionTitle('Datos basicos'),
            _sectionCard(
              children: [
                _input(nombresController, 'Nombres'),
                _input(apellidosController, 'Apellidos'),
                _input(documentoController, 'Numero de documento / RUT'),
                _input(nacionalidadController, 'Nacionalidad'),
                _input(emailController, 'Correo'),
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
                _input(empresaController, 'Empresa'),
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
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    fechaInicio == null
                        ? 'Fecha de inicio'
                        : 'Inicio: ${fechaInicio!.toLocal().toString().split(' ')[0]}',
                  ),
                  trailing:
                      const Icon(Icons.calendar_today, color: RrhhUi.primary),
                  onTap: () => seleccionarFecha(context, true),
                ),
                if (!esIndefinido)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      fechaTermino == null
                          ? esAnexo
                              ? 'Fecha de termino del anexo'
                              : 'Fecha de termino'
                          : 'Termino: ${fechaTermino!.toLocal().toString().split(' ')[0]}',
                    ),
                    trailing:
                        const Icon(Icons.calendar_today, color: RrhhUi.primary),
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

  Widget _input(TextEditingController controller, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        decoration: RrhhUi.inputDecoration(
          label,
          icon: _iconForLabel(label),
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

    final path = result?.files.single.path;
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
