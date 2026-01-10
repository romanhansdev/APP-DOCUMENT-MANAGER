import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../data/contratos_data.dart';

class ContratosTrabajadorPage extends StatefulWidget {
  final String rutTrabajador;

  const ContratosTrabajadorPage({
    super.key,
    required this.rutTrabajador,
  });

  @override
  State<ContratosTrabajadorPage> createState() =>
      _ContratosTrabajadorPageState();
}

class _ContratosTrabajadorPageState
    extends State<ContratosTrabajadorPage> {

  @override
  Widget build(BuildContext context) {
    final contratos =
        ContratosData.obtenerContratosPorRut(widget.rutTrabajador);

    final contratoBase =
        contratos.where((c) => c['esAnexo'] == false).toList();

    final anexos =
        contratos.where((c) => c['esAnexo'] == true).toList();

    final bool tieneContratoBase = contratoBase.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Contratos y anexos'),
        backgroundColor: Colors.deepPurple,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            const Text(
              'Contrato base',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),

            if (!tieneContratoBase)
              const Text(
                'No existe contrato base registrado.',
                style: TextStyle(color: Colors.grey),
              ),

            if (tieneContratoBase)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.description),
                  title: Text(contratoBase.first['tipo'] ?? 'Contrato'),
                  subtitle: Text(
                    'Inicio: ${_formatFecha(
                      contratoBase.first['fechaInicio'],
                    )}',
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.attach_file),
                    onPressed: () =>
                        _adjuntarDocumento(contratoBase.first),
                  ),
                ),
              ),

            const SizedBox(height: 24),

            const Text(
              'Anexos',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),

            if (anexos.isEmpty)
              const Text(
                'No hay anexos registrados.',
                style: TextStyle(color: Colors.grey),
              ),

            if (anexos.isNotEmpty)
              ...anexos.map(
                (anexo) => Card(
                  child: ListTile(
                    leading: const Icon(Icons.attach_file),
                    title: const Text('Anexo contractual'),
                    subtitle: Text(
                      'Desde ${_formatFecha(anexo['fechaInicio'])} '
                      'hasta ${_formatFecha(anexo['fechaTermino'])}',
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.attach_file),
                      onPressed: () =>
                          _adjuntarDocumento(anexo),
                    ),
                  ),
                ),
              ),

            const Spacer(),

            ElevatedButton.icon(
              onPressed: tieneContratoBase
                  ? () {
                      Navigator.pushNamed(
                        context,
                        '/ingresar', // ✅ RUTA CORRECTA
                        arguments: {
                          'rut': widget.rutTrabajador,
                          'modo': 'anexo',
                        },
                      );
                    }
                  : null,
              icon: const Icon(Icons.add),
              label: const Text('Agregar anexo'),
            ),
          ],
        ),
      ),
    );
  }

  String _formatFecha(dynamic fecha) {
    if (fecha == null) return '-';
    if (fecha is DateTime) {
      return fecha.toLocal().toString().split(' ')[0];
    }
    return fecha.toString().split('T')[0];
  }

  Future<void> _adjuntarDocumento(
    Map<String, dynamic> contrato,
  ) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'png'],
    );

    if (result == null) return;

    setState(() {
      contrato['archivo'] = result.files.first.name;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Documento adjuntado'),
      ),
    );
  }
}
