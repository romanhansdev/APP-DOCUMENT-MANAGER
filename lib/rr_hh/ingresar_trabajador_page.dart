import 'package:flutter/material.dart';

import '../data/contratos_data.dart';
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
  final hitoController = TextEditingController();

  String tipoEmpresa = 'Empresa mandante';
  String tipoContrato = 'Plazo fijo';

  DateTime? fechaInicio;
  DateTime? fechaTermino;

  bool _argumentosAplicados = false;

  bool get esObraFaena => tipoContrato == 'Obra o faena';
  bool get esIndefinido => tipoContrato == 'Plazo indefinido';
  bool get esAnexo => tipoContrato == 'Anexo';
  bool get rutExiste =>
      TrabajadoresData.existeTrabajador(documentoController.text.trim());

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_argumentosAplicados) return;
    _argumentosAplicados = true;

    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is! Map) return;

    final rut = args['rut'];
    final modo = args['modo'];

    if (rut is String && rut.trim().isNotEmpty) {
      documentoController.text = rut.trim();
      _cargarDatosExistentes(rut.trim());
    }

    if (modo == 'anexo') {
      tipoContrato = 'Anexo';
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

    if ((trabajador['tipo_empresa'] ?? '').toString().isNotEmpty) {
      tipoEmpresa = trabajador['tipo_empresa'];
    }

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

    if (esObraFaena && hitoController.text.trim().isEmpty) return false;

    if (esAnexo && !ContratosData.tieneContratoBase(rut)) return false;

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
      final mensaje = esAnexo && !ContratosData.tieneContratoBase(documentoController.text.trim())
          ? 'El anexo requiere un contrato base'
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
      'hito': esObraFaena ? hitoController.text.trim() : null,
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
      hito: esObraFaena ? hitoController.text.trim() : null,
    );

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Trabajador registrado correctamente'),
        backgroundColor: Colors.green,
      ),
    );

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final tituloContrato = esAnexo ? 'Datos del anexo' : 'Vinculo laboral';

    return Scaffold(
      appBar: RrhhUi.appBar('Ingresar trabajador'),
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
                _input(cargoController, 'Cargo / oficio'),
                _input(afpController, 'AFP'),
                _input(saludController, 'Sistema de salud'),
                if (esObraFaena) ...[
                  const SizedBox(height: 12),
                  _input(hitoController, 'Faena / ITO / Hito asociado'),
                ],
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    fechaInicio == null
                        ? 'Fecha de inicio'
                        : 'Inicio: ${fechaInicio!.toLocal().toString().split(' ')[0]}',
                  ),
                  trailing: const Icon(Icons.calendar_today, color: RrhhUi.primary),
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
                    trailing: const Icon(Icons.calendar_today, color: RrhhUi.primary),
                    onTap: () => seleccionarFecha(context, false),
                  ),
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
                child: Text(esAnexo ? 'Guardar anexo' : 'Guardar trabajador'),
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
    hitoController.dispose();
    super.dispose();
  }
}
