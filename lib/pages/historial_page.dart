import 'package:flutter/material.dart';

class HistorialPage extends StatelessWidget {
  const HistorialPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historial de cargas'),
        backgroundColor: Colors.deepPurple,
      ),
      body: const Center(
        child: Text('Aquí podrás ver el historial de cargas.'),
      ),
    );
  }
}
