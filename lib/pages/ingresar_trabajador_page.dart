import 'package:flutter/material.dart';

class IngresarTrabajadorPage extends StatefulWidget {
  const IngresarTrabajadorPage({super.key});

  @override
  State<IngresarTrabajadorPage> createState() => _IngresarTrabajadorPageState();
}

class _IngresarTrabajadorPageState extends State<IngresarTrabajadorPage> {
  final TextEditingController nombreController = TextEditingController();
  final TextEditingController rutController = TextEditingController();
  final TextEditingController empresaController = TextEditingController();
  final TextEditingController ingresoController = TextEditingController();
  final TextEditingController salidaController = TextEditingController();
  final TextEditingController nuevaCarpetaController = TextEditingController();

  String tipoDocumento = 'Vigente';
  List<String> carpetasExtras = [];

  void agregarCarpeta() {
    final nuevaCarpeta = nuevaCarpetaController.text.trim();
    if (nuevaCarpeta.isNotEmpty && !carpetasExtras.contains(nuevaCarpeta)) {
      setState(() {
        carpetasExtras.add(nuevaCarpeta);
        nuevaCarpetaController.clear();
      });
    }
  }

  void eliminarCarpeta(String nombre) {
    setState(() {
      carpetasExtras.remove(nombre);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ingresar Trabajador'),
        backgroundColor: Colors.deepPurple,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios),
          onPressed: () =>
              Navigator.pop(context), // ← Esta línea permite volver
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: nombreController,
              decoration: const InputDecoration(labelText: 'Nombre completo'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: rutController,
              decoration:
                  const InputDecoration(labelText: 'RUT (ej: 12345678-9)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: empresaController,
              decoration: const InputDecoration(labelText: 'Empresa'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: ingresoController,
              decoration: const InputDecoration(labelText: 'Fecha de ingreso'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: salidaController,
              decoration: const InputDecoration(labelText: 'Fecha de salida'),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: tipoDocumento,
              decoration: const InputDecoration(labelText: 'Tipo de documento'),
              items: const [
                DropdownMenuItem(value: 'Vigente', child: Text('Vigente')),
                DropdownMenuItem(
                    value: 'Finiquitado', child: Text('Finiquitado')),
              ],
              onChanged: (value) {
                setState(() {
                  tipoDocumento = value!;
                });
              },
            ),
            const SizedBox(height: 20),
            const Text(
              'Carpetas del trabajador:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            ListTile(
              leading: const Icon(Icons.folder_open_rounded,
                  color: Colors.grey, size: 28),
              title: const Text('Contrato'),
              onTap: () => Navigator.pushNamed(context, '/contrato'),
            ),
            ListTile(
              leading: const Icon(Icons.folder_open_rounded,
                  color: Colors.grey, size: 28),
              title: const Text('Documentos del trabajador'),
              onTap: () => Navigator.pushNamed(context, '/documentos'),
            ),
            for (final carpeta in carpetasExtras)
              ListTile(
                leading: const Icon(Icons.folder_copy_rounded,
                    color: Colors.indigoAccent, size: 28),
                title: Text(carpeta),
                trailing: PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'rename') {
                      showDialog(
                        context: context,
                        builder: (_) {
                          final renameController =
                              TextEditingController(text: carpeta);
                          return AlertDialog(
                            title: const Text('Renombrar carpeta'),
                            content: TextField(
                              controller: renameController,
                              decoration: const InputDecoration(
                                  labelText: 'Nuevo nombre'),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('Cancelar'),
                              ),
                              TextButton(
                                onPressed: () {
                                  setState(() {
                                    final nuevoNombre =
                                        renameController.text.trim();
                                    if (nuevoNombre.isNotEmpty &&
                                        !carpetasExtras.contains(nuevoNombre)) {
                                      final index =
                                          carpetasExtras.indexOf(carpeta);
                                      carpetasExtras[index] = nuevoNombre;
                                    }
                                  });
                                  Navigator.pop(context);
                                },
                                child: const Text('Guardar'),
                              ),
                            ],
                          );
                        },
                      );
                    } else if (value == 'delete') {
                      eliminarCarpeta(carpeta);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'rename', child: Text('Renombrar')),
                    PopupMenuItem(value: 'delete', child: Text('Eliminar')),
                  ],
                ),
                onTap: () {
                  Navigator.pushNamed(
                    context,
                    '/carpeta_personalizada',
                    arguments: carpeta,
                  );
                },
              ),
            const SizedBox(height: 10),
            TextField(
              controller: nuevaCarpetaController,
              decoration: const InputDecoration(
                labelText: 'Nueva carpeta',
                suffixIcon: Icon(Icons.add),
              ),
              onSubmitted: (_) => agregarCarpeta(),
            ),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: () {
                // Acción de guardar trabajador
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple.shade100,
                minimumSize: const Size(double.infinity, 50),
              ),
              child: const Text('Guardar trabajador'),
            ),
          ],
        ),
      ),
    );
  }
}
