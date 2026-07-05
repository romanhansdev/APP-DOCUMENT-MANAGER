import 'package:flutter/material.dart';
import '../data/contratos_data.dart';
import '../data/rrhh_fecha_ingreso_helper.dart';
import '../data/trabajadores_data.dart';
import 'rrhh_ui.dart';

class EditarTrabajadorPage extends StatefulWidget {
  final String rut;

  const EditarTrabajadorPage({
    super.key,
    required this.rut,
  });

  @override
  State<EditarTrabajadorPage> createState() => _EditarTrabajadorPageState();
}

class _EditarTrabajadorPageState extends State<EditarTrabajadorPage> {
  Map<String, dynamic>? trabajador;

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

  String tipoContrato = '';
  DateTime? fechaInicio;
  DateTime? fechaTermino;

  @override
  void initState() {
    super.initState();
    _cargarTrabajador();
  }

  void _cargarTrabajador() {
    trabajador = TrabajadoresData.obtenerPorRut(widget.rut);
    if (trabajador == null) return;

    nombresController.text = trabajador!['nombres'] ?? '';
    apellidosController.text = trabajador!['apellidos'] ?? '';
    documentoController.text = trabajador!['rut'] ?? '';
    nacionalidadController.text = trabajador!['nacionalidad'] ?? '';
    empresaController.text = trabajador!['empresa'] ?? '';
    emailController.text = trabajador!['email'] ?? '';
    direccionController.text = trabajador!['direccion'] ?? '';
    comunaController.text = trabajador!['comuna'] ?? '';
    regionController.text = trabajador!['region'] ?? '';
    procedenciaController.text = trabajador!['procedencia'] ?? '';
    afpController.text = trabajador!['afp'] ?? '';
    saludController.text = trabajador!['salud'] ?? '';
    cargoController.text = trabajador!['cargo'] ?? '';

    final contrato = trabajador!['contrato'] as Map<String, dynamic>?;

    tipoContrato = trabajador!['tipo_contrato'] ?? contrato?['tipo'] ?? '';

    final fi = trabajador!['fecha_inicio'] ?? contrato?['fechaInicio'];
    final ft = trabajador!['fecha_termino'] ?? contrato?['fechaTermino'];

    fechaInicio = parseFechaFlexible(fi);
    fechaTermino = parseFechaFlexible(ft);

    setState(() {});
  }

  // ===============================
  // GUARDAR CAMBIOS
  // ===============================
  void _guardarCambios() {
    if (trabajador == null) return;

    TrabajadoresData.actualizarTrabajador(
      widget.rut,
      {
        ...trabajador!,
        'nombres': nombresController.text.trim(),
        'apellidos': apellidosController.text.trim(),
        'nacionalidad': nacionalidadController.text.trim(),
        'empresa': empresaController.text.trim(),
        'email': emailController.text.trim(),
        'direccion': direccionController.text.trim(),
        'comuna': comunaController.text.trim(),
        'region': regionController.text.trim(),
        'procedencia': procedenciaController.text.trim(),
        'afp': afpController.text.trim(),
        'salud': saludController.text.trim(),
        'cargo': cargoController.text.trim(),
        'tipo_contrato': tipoContrato,
        'fecha_inicio': fechaInicio?.toIso8601String(),
        'fecha_termino': fechaTermino?.toIso8601String(),
        'contrato': {
          'tipo': tipoContrato,
          'fechaInicio': fechaInicio?.toIso8601String(),
          'fechaTermino': fechaTermino?.toIso8601String(),
        },
      },
    );

    ContratosData.sincronizarContratoBaseTrabajador(
      rut: widget.rut,
      empresa: empresaController.text.trim(),
      tipo: tipoContrato,
      fechaInicio: fechaInicio,
      fechaTermino: fechaTermino,
      hito: trabajador!['hito']?.toString(),
    );

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Trabajador actualizado correctamente'),
        backgroundColor: Colors.green,
      ),
    );

    Navigator.pop(context);
  }

  // ===============================
  // ELIMINAR
  // ===============================
  void _confirmarEliminar() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Eliminar trabajador'),
        content: const Text(
          '¿Estás seguro de eliminar este trabajador?\nEsta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              TrabajadoresData.eliminarTrabajador(widget.rut);
              Navigator.pop(context);
              Navigator.pop(context);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }

  // ===============================
  // UI
  // ===============================
  @override
  Widget build(BuildContext context) {
    if (trabajador == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Editar trabajador'),
        backgroundColor: RrhhUi.surface,
        foregroundColor: RrhhUi.textPrimary,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline, color: RrhhUi.textPrimary),
            onPressed: _confirmarEliminar,
          ),
        ],
      ),
      backgroundColor: RrhhUi.background,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Datos base',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: RrhhUi.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: RrhhUi.cardDecoration(),
              child: Column(
                children: [
                  _campo('Nombres', nombresController),
                  _campo('Apellidos', apellidosController),
                  _campo('Documento', documentoController, readOnly: true),
                  _campo('Nacionalidad', nacionalidadController),
                  _campo('Empresa', empresaController),
                  _campo('Correo', emailController),
                  _campo('Direccion', direccionController),
                  _campo('Comuna', comunaController),
                  _campo('Region', regionController),
                  _campo('Procedencia', procedenciaController),
                  _campo('AFP', afpController),
                  _campo('Previsión de salud', saludController),
                  _campo('Cargo / oficio', cargoController),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Fechas del vinculo',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: RrhhUi.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: RrhhUi.cardDecoration(),
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      fechaInicio == null
                          ? 'Fecha inicio'
                          : 'Inicio: ${fechaInicio!.toIso8601String().substring(0, 10)}',
                    ),
                    trailing:
                        const Icon(Icons.calendar_today, color: RrhhUi.primary),
                    onTap: () async {
                      final d = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now(),
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2100),
                      );
                      if (d != null) setState(() => fechaInicio = d);
                    },
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      fechaTermino == null
                          ? 'Fecha término'
                          : 'Término: ${fechaTermino!.toIso8601String().substring(0, 10)}',
                    ),
                    trailing:
                        const Icon(Icons.calendar_today, color: RrhhUi.primary),
                    onTap: () async {
                      final d = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now(),
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2100),
                      );
                      if (d != null) setState(() => fechaTermino = d);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pushNamed(
                        context,
                        '/contratos_trabajador',
                        arguments: widget.rut,
                      );
                    },
                    style: RrhhUi.secondaryButtonStyle,
                    icon: const Icon(Icons.folder_outlined),
                    label: const Text('Contratos'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pushNamed(
                        context,
                        '/documentos_trabajador',
                        arguments: widget.rut,
                      );
                    },
                    style: RrhhUi.secondaryButtonStyle,
                    icon: const Icon(Icons.folder_open_outlined),
                    label: const Text('Documentos'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: _guardarCambios,
              style: RrhhUi.primaryButtonStyle,
              child: const Text(
                'Guardar cambios',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _campo(
    String label,
    TextEditingController controller, {
    bool readOnly = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        readOnly: readOnly,
        decoration: RrhhUi.inputDecoration(label),
      ),
    );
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
