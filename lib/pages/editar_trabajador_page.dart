import 'package:flutter/material.dart';
import '../data/trabajadores_data.dart';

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
  final afpController = TextEditingController();
  final saludController = TextEditingController();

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
    afpController.text = trabajador!['afp'] ?? '';
    saludController.text = trabajador!['salud'] ?? '';

    final contrato = trabajador!['contrato'] as Map<String, dynamic>?;

    tipoContrato = contrato?['tipo'] ?? '';

    final fi = contrato?['fechaInicio'];
    final ft = contrato?['fechaTermino'];

    fechaInicio = fi != null ? DateTime.tryParse(fi) : null;
    fechaTermino = ft != null ? DateTime.tryParse(ft) : null;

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
        'afp': afpController.text.trim(),
        'salud': saludController.text.trim(),
        'contrato': {
          'tipo': tipoContrato,
          'fechaInicio': fechaInicio?.toIso8601String(),
          'fechaTermino': fechaTermino?.toIso8601String(),
        },
      },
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
        backgroundColor: Colors.deepPurple,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.white),
            onPressed: _confirmarEliminar,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _campo('Nombres', nombresController),
            _campo('Apellidos', apellidosController),
            _campo('Documento', documentoController, readOnly: true),
            _campo('Nacionalidad', nacionalidadController),
            _campo('Empresa', empresaController),
            _campo('AFP', afpController),
            _campo('Previsión de salud', saludController),

            const SizedBox(height: 20),

            ListTile(
              title: Text(
                fechaInicio == null
                    ? 'Fecha inicio'
                    : 'Inicio: ${fechaInicio!.toIso8601String().substring(0, 10)}',
              ),
              trailing: const Icon(Icons.calendar_today),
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
              title: Text(
                fechaTermino == null
                    ? 'Fecha término'
                    : 'Término: ${fechaTermino!.toIso8601String().substring(0, 10)}',
              ),
              trailing: const Icon(Icons.calendar_today),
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

            const SizedBox(height: 24),

            ElevatedButton.icon(
              onPressed: () {
                Navigator.pushNamed(
                  context,
                  '/contratos_trabajador',
                  arguments: widget.rut,
                );
              },
              icon: const Icon(Icons.folder),
              label: const Text('Contratos'),
            ),

            const SizedBox(height: 12),

            ElevatedButton.icon(
              onPressed: () {
                Navigator.pushNamed(context, '/documentos');
              },
              icon: const Icon(Icons.folder_open),
              label: const Text('Documentos del trabajador'),
            ),

            const SizedBox(height: 30),

            ElevatedButton(
              onPressed: _guardarCambios,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                minimumSize: const Size(double.infinity, 52),
              ),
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
        decoration: InputDecoration(labelText: label),
      ),
    );
  }
}
