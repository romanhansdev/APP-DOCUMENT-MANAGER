import 'package:flutter/material.dart';

class FiltrarDocumentosPage extends StatelessWidget {
  const FiltrarDocumentosPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Document Manager'),
        backgroundColor: Colors.indigo.shade900,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Filtrar documentos',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                ),
              ),

              const SizedBox(height: 16),

              const TextField(
                decoration: InputDecoration(
                  labelText: 'Nombre',
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 12),

              const TextField(
                decoration: InputDecoration(
                  labelText: 'RUT',
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 12),

              const TextField(
                decoration: InputDecoration(
                  labelText: 'Tipo de documento',
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Filtro aplicado (demo)'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.search),
                  label: const Text('Aplicar filtro'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
