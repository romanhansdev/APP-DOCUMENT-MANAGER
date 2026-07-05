import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../core/config/app_environment.dart';
import '../models/avance_estado.dart';
import '../models/avance_partida_model.dart';
import '../models/departamento_model.dart';
import '../models/partida_model.dart';
import '../models/plano_model.dart';
import '../models/resumen_avance_model.dart';

class AvanceRepository {
  AvanceRepository({
    http.Client? client,
    String? baseUrl,
  })  : _client = client ?? http.Client(),
        _baseUrl = baseUrl ?? AppEnvironment.development.apiBaseUrl;

  final http.Client _client;
  final String _baseUrl;
  final List<Map<String, dynamic>> _demoDepartamentos = [];

  final List<Map<String, dynamic>> _demoAvances = [];
  final List<Map<String, dynamic>> _demoPartidasData = [
    {
      'id': 1,
      'nombre': 'Yeso',
      'fechaInicio': '2026-07-01',
      'fechaTermino': '2026-07-10',
      'proyectoId': 1,
    },
    {
      'id': 2,
      'nombre': 'Pasta',
      'fechaInicio': '2026-07-11',
      'fechaTermino': '2026-07-20',
      'proyectoId': 1,
    },
    {
      'id': 3,
      'nombre': 'Aparejo',
      'fechaInicio': '2026-07-21',
      'fechaTermino': '2026-07-30',
      'proyectoId': 1,
    },
  ];

  Uri _uri(String path) => Uri.parse('$_baseUrl$path');

  Future<List<dynamic>> _getList(String path) async {
    final response = await _client.get(_uri(path));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Error al cargar datos (${response.statusCode})');
    }
    final decoded = jsonDecode(response.body);
    if (decoded is List) {
      return decoded;
    }
    throw Exception('Respuesta inválida del servidor');
  }

  Future<Map<String, dynamic>> _sendJson(
    String method,
    String path,
    Map<String, dynamic> body,
  ) async {
    final request = http.Request(method, _uri(path))
      ..headers['content-type'] = 'application/json'
      ..body = jsonEncode(body);
    final streamed = await _client.send(request);
    final response = await http.Response.fromStream(streamed);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('No se pudo guardar (${response.statusCode})');
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<void> _delete(String path) async {
    final response = await _client.delete(_uri(path));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('No se pudo eliminar (${response.statusCode})');
    }
  }

  Future<List<PlanoModel>> listarPlanos(int proyectoId) async {
    final data = await _getListOrDemo(
      '/proyectos/$proyectoId/planos',
      _demoPlanos(proyectoId),
    );
    return data.cast<Map<String, dynamic>>().map(PlanoModel.fromJson).toList();
  }

  Future<List<DepartamentoModel>> listarDepartamentos(int planoId) async {
    final data = await _getListOrDemo(
      '/planos/$planoId/departamentos',
      _demoDepartamentosPorPlano(planoId),
    );
    return data
        .cast<Map<String, dynamic>>()
        .map(DepartamentoModel.fromJson)
        .toList();
  }

  Future<List<PartidaModel>> listarPartidas(int proyectoId) async {
    final data = await _getListOrDemo(
      '/proyectos/$proyectoId/partidas',
      _demoPartidas(proyectoId),
    );
    return data
        .cast<Map<String, dynamic>>()
        .map(PartidaModel.fromJson)
        .toList();
  }

  Future<List<AvancePartidaModel>> obtenerAvanceDepartamento(
    int departamentoId,
  ) async {
    final data = await _getListOrDemo(
      '/departamentos/$departamentoId/avance',
      _demoAvanceDepartamento(departamentoId),
    );
    return data
        .cast<Map<String, dynamic>>()
        .map(AvancePartidaModel.fromJson)
        .toList();
  }

  Future<AvancePartidaModel> actualizarEstado({
    required int departamentoId,
    required int partidaId,
    required AvanceEstado estado,
    String? observacion,
  }) async {
    late final Map<String, dynamic> data;
    try {
      data = await _sendJson(
        'PUT',
        '/avance/$departamentoId/$partidaId',
        {
          'estado': estado.value,
          'observacion': observacion,
        },
      );
    } catch (_) {
      data = _guardarDemoAvance(
        departamentoId: departamentoId,
        partidaId: partidaId,
        estado: estado,
        observacion: observacion,
      );
    }
    return AvancePartidaModel.fromJson(data);
  }

  Future<DepartamentoModel> guardarDepartamento({
    int? id,
    required String numero,
    required int piso,
    required int proyectoId,
    required List<Map<String, double>> poligono,
  }) async {
    final body = {
      if (id != null) 'id': id,
      'numero': numero,
      'piso': piso,
      'proyectoId': proyectoId,
      'poligono': poligono,
    };
    late final Map<String, dynamic> data;
    try {
      data = await _sendJson('POST', '/departamentos', body);
    } catch (_) {
      final existente = id == null
          ? null
          : _demoDepartamentos
              .where((departamento) => departamento['id'] == id)
              .firstOrNull;
      if (existente != null) {
        existente
          ..['numero'] = numero
          ..['piso'] = piso
          ..['proyectoId'] = proyectoId
          ..['poligono'] = poligono;
        data = existente;
      } else {
        data = {
          'id': id ?? _nextId(_demoDepartamentos),
          ...body,
        };
        _demoDepartamentos.add(data);
      }
    }
    return DepartamentoModel.fromJson(data);
  }

  Future<void> eliminarDepartamento(int departamentoId) async {
    try {
      await _delete('/departamentos/$departamentoId');
    } catch (_) {
      _demoDepartamentos.removeWhere(
        (departamento) => departamento['id'] == departamentoId,
      );
      _demoAvances.removeWhere(
        (avance) => avance['departamentoId'] == departamentoId,
      );
    }
  }

  Future<PartidaModel> guardarPartida({
    int? id,
    required String nombre,
    required DateTime fechaInicio,
    required DateTime fechaTermino,
    required int proyectoId,
  }) async {
    final body = {
      if (id != null) 'id': id,
      'nombre': nombre,
      'fechaInicio': _dateOnly(fechaInicio),
      'fechaTermino': _dateOnly(fechaTermino),
      'proyectoId': proyectoId,
    };
    late final Map<String, dynamic> data;
    try {
      data = await _sendJson('POST', '/partidas', body);
    } catch (_) {
      final existente = id == null
          ? null
          : _demoPartidasData.where((p) => p['id'] == id).firstOrNull;
      if (existente != null) {
        existente
          ..['nombre'] = nombre
          ..['fechaInicio'] = _dateOnly(fechaInicio)
          ..['fechaTermino'] = _dateOnly(fechaTermino)
          ..['proyectoId'] = proyectoId;
        data = existente;
      } else {
        data = {
          'id': id ?? _nextId(_demoPartidasData),
          ...body,
        };
        _demoPartidasData.add(data);
      }
    }
    return PartidaModel.fromJson(data);
  }

  Future<void> eliminarPartida(int partidaId) async {
    try {
      await _delete('/partidas/$partidaId');
    } catch (_) {
      _demoPartidasData.removeWhere((partida) => partida['id'] == partidaId);
      _demoAvances.removeWhere((avance) => avance['partidaId'] == partidaId);
    }
  }

  Future<List<ResumenAvanceModel>> obtenerResumen(int proyectoId) async {
    final data = await _getListOrDemo(
      '/proyectos/$proyectoId/avance/resumen',
      _demoResumen(proyectoId),
    );
    return data
        .cast<Map<String, dynamic>>()
        .map(ResumenAvanceModel.fromJson)
        .toList();
  }

  Future<List<dynamic>> _getListOrDemo(
    String path,
    List<Map<String, dynamic>> demoData,
  ) async {
    try {
      return await _getList(path);
    } catch (_) {
      return demoData;
    }
  }

  List<Map<String, dynamic>> _demoPlanos(int proyectoId) {
    return [
      {
        'id': 1,
        'proyectoId': proyectoId,
        'piso': 1,
        'nombre': 'Torre 2 Pocuro',
        'imageUrl': 'assets/torre_2_pocuro.png',
      },
    ];
  }

  List<Map<String, dynamic>> _demoPartidas(int proyectoId) {
    return _demoPartidasData
        .where((partida) => partida['proyectoId'] == proyectoId)
        .toList();
  }

  List<Map<String, dynamic>> _demoDepartamentosPorPlano(int planoId) {
    return _demoDepartamentos
        .where((departamento) => departamento['piso'] == planoId)
        .toList();
  }

  List<Map<String, dynamic>> _demoAvanceDepartamento(int departamentoId) {
    final departamento = _demoDepartamentos.firstWhere(
      (item) => item['id'] == departamentoId,
      orElse: () => {'proyectoId': 1},
    );
    final partidas = _demoPartidas(departamento['proyectoId'] as int);

    return partidas.map((partida) {
      return _demoAvances.firstWhere(
        (avance) =>
            avance['departamentoId'] == departamentoId &&
            avance['partidaId'] == partida['id'],
        orElse: () => {
          'id': 0,
          'departamentoId': departamentoId,
          'partidaId': partida['id'],
          'estado': AvanceEstado.sinDatos.value,
          'updatedAt': DateTime.now().toIso8601String(),
          'observacion': null,
        },
      );
    }).toList();
  }

  Map<String, dynamic> _guardarDemoAvance({
    required int departamentoId,
    required int partidaId,
    required AvanceEstado estado,
    String? observacion,
  }) {
    final existente = _demoAvances.where(
      (avance) =>
          avance['departamentoId'] == departamentoId &&
          avance['partidaId'] == partidaId,
    );
    final updatedAt = DateTime.now().toIso8601String();
    if (existente.isNotEmpty) {
      existente.first['estado'] = estado.value;
      existente.first['updatedAt'] = updatedAt;
      existente.first['observacion'] = observacion;
      return existente.first;
    }

    final nuevo = {
      'id': _demoAvances.length + 1,
      'departamentoId': departamentoId,
      'partidaId': partidaId,
      'estado': estado.value,
      'updatedAt': updatedAt,
      'observacion': observacion,
    };
    _demoAvances.add(nuevo);
    return nuevo;
  }

  List<Map<String, dynamic>> _demoResumen(int proyectoId) {
    final departamentos = _demoDepartamentos
        .where((departamento) => departamento['proyectoId'] == proyectoId)
        .toList();
    final total = departamentos.isEmpty ? 1 : departamentos.length;

    return _demoPartidas(proyectoId).map((partida) {
      final realizados = departamentos.where((departamento) {
        return _demoAvances.any(
          (avance) =>
              avance['departamentoId'] == departamento['id'] &&
              avance['partidaId'] == partida['id'] &&
              avance['estado'] == AvanceEstado.realizado.value,
        );
      }).length;

      return {
        'partidaId': partida['id'],
        'nombre': partida['nombre'],
        'fechaInicio': partida['fechaInicio'],
        'fechaTermino': partida['fechaTermino'],
        'porcentaje': ((realizados / total) * 100).round(),
      };
    }).toList();
  }

  int _nextId(List<Map<String, dynamic>> items) {
    if (items.isEmpty) {
      return 1;
    }
    return items
            .map((item) => (item['id'] as num).toInt())
            .reduce((a, b) => a > b ? a : b) +
        1;
  }

  String _dateOnly(DateTime date) {
    return date.toIso8601String().split('T').first;
  }
}
