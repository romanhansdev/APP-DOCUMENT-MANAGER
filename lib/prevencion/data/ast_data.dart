import 'package:flutter/foundation.dart';

import '../models/ast_model.dart';

/// Repositorio en memoria para mantener los AST del módulo.
class AstRepository extends ChangeNotifier {
  AstRepository._internal();

  static final AstRepository instance = AstRepository._internal();

  final List<AstRegistro> _astRegistros = [
    AstRegistro(
      id: 'AST-001',
      obraId: 'obra-001',
      obraNombre: 'Edificio Vista Norte',
      nombreTarea: 'Montaje de andamio perimetral',
      descripcion:
          'Armado y revisión inicial de andamio para trabajo en fachada.',
      riesgosIdentificados:
          'Caída de altura, golpe por herramientas y tránsito bajo el frente de trabajo.',
      medidasControl:
          'Uso de línea de vida, delimitación del área, revisión de estructura y charla previa.',
      responsable: 'Patricio Salinas',
      responsableMedidasSeguridad: 'Daniela Flores',
      fecha: DateTime.now().subtract(const Duration(hours: 6)),
      estado: EstadoAst.enProceso,
      registradoPor: 'Patricio Salinas',
    ),
    AstRegistro(
      id: 'AST-002',
      obraId: 'obra-002',
      obraNombre: 'Condominio Parque Sur',
      nombreTarea: 'Hormigonado de losa',
      descripcion:
          'Preparación de área, recepción de bomba y coordinación del vaciado.',
      riesgosIdentificados:
          'Sobreesfuerzo, atrapamiento con mangueras y proyección de material.',
      medidasControl:
          'Orden del frente, EPP completo, roles definidos y zona de exclusión para la bomba.',
      responsable: 'Andrea Pizarro',
      responsableMedidasSeguridad: 'Mauricio Rojas',
      fecha: DateTime.now().subtract(const Duration(days: 1)),
      estado: EstadoAst.pendiente,
      registradoPor: 'Andrea Pizarro',
    ),
  ];

  List<AstRegistro> get todos {
    final copia = List<AstRegistro>.from(_astRegistros);
    copia.sort((a, b) => b.fecha.compareTo(a.fecha));
    return List.unmodifiable(copia);
  }

  List<AstRegistro> obtenerPorObra(String obraId) {
    return todos.where((item) => item.obraId == obraId).toList();
  }

  AstRegistro? obtenerPorId(String astId) {
    for (final ast in _astRegistros) {
      if (ast.id == astId) {
        return ast;
      }
    }
    return null;
  }

  void agregarAst(AstRegistro ast) {
    _astRegistros.add(ast);
    notifyListeners();
  }

  void actualizarAst(AstRegistro registroActualizado) {
    final index =
        _astRegistros.indexWhere((item) => item.id == registroActualizado.id);
    if (index == -1) {
      return;
    }

    _astRegistros[index] = registroActualizado;
    notifyListeners();
  }

  void cerrarAst({
    required String astId,
    required String observacionCierre,
    required String cerradoPor,
  }) {
    final registro = obtenerPorId(astId);
    if (registro == null) {
      return;
    }

    actualizarAst(
      registro.copyWith(
        estado: EstadoAst.cerrado,
        observacionCierre: observacionCierre.trim(),
        fechaCierre: DateTime.now(),
        cerradoPor: cerradoPor.trim(),
      ),
    );
  }

  String generarNuevoId() {
    var correlativoMayor = 0;

    for (final ast in _astRegistros) {
      final match = RegExp(r'(\d+)$').firstMatch(ast.id);
      if (match == null) {
        continue;
      }

      final numero = int.tryParse(match.group(1)!);
      if (numero != null && numero > correlativoMayor) {
        correlativoMayor = numero;
      }
    }

    final siguiente = correlativoMayor + 1;
    return 'AST-${siguiente.toString().padLeft(3, '0')}';
  }
}
