import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'sincronizador.dart';

/// Una lista de un repositorio que se refleja en una entidad del servidor.
class ColeccionSync<T> {
  ColeccionSync({
    required this.modulo,
    required this.entidad,
    required this.elementos,
    required this.id,
    required this.aJson,
    required this.desdeJson,
    required this.poner,
    required this.quitar,
    required this.vaciar,
  });

  final String modulo;
  final String entidad;
  final Iterable<T> Function() elementos;
  final String Function(T) id;
  final Map<String, dynamic> Function(T) aJson;
  final T Function(Map<String, dynamic>) desdeJson;

  /// Inserta o reemplaza el elemento con ese id.
  final void Function(String id, T elemento) poner;
  final void Function(String id) quitar;
  final void Function() vaciar;

  Map<String, String> foto() => {for (final e in elementos()) id(e): jsonEncode(aJson(e))};
}

/// Para repositorios en memoria: cada `notifyListeners()` compara el estado con
/// el último publicado y envía al servidor solo lo que cambió. Lo que desaparece
/// de la lista se anula en el servidor (no se borra). Así las pantallas siguen
/// usando los mismos métodos de siempre.
mixin RepositorioSincronizado on ChangeNotifier {
  final List<_Seguimiento<dynamic>> _colecciones = [];
  bool _aplicando = false;

  /// Motivo con el que se anula en el servidor lo que la app quita de una lista.
  String get motivoQuitar => 'Eliminado desde la app';

  void sincronizarColeccion<T>(ColeccionSync<T> c) {
    final s = _Seguimiento<T>(c);
    _colecciones.add(s);
    Sincronizador.instance.registrar(AdaptadorEntidad(
      modulo: c.modulo,
      entidad: c.entidad,
      limpiarLocal: () => _sinPublicar(() {
        c.vaciar();
        s.ultima = {};
      }),
      aplicar: (id, datos, anulacion) => _sinPublicar(() {
        if (anulacion != null) {
          c.quitar(id);
          s.ultima.remove(id);
        } else {
          final e = c.desdeJson(datos);
          c.poner(id, e);
          s.ultima[id] = jsonEncode(c.aJson(e));
        }
      }),
    ));
    s.ultima = c.foto();
  }

  void _sinPublicar(void Function() f) {
    _aplicando = true;
    try {
      f();
    } finally {
      _aplicando = false;
    }
    super.notifyListeners();
  }

  @override
  void notifyListeners() {
    super.notifyListeners();
    if (_aplicando) return;
    for (final s in _colecciones) {
      s.publicar(motivoQuitar);
    }
  }
}

class _Seguimiento<T> {
  _Seguimiento(this.c);

  final ColeccionSync<T> c;
  Map<String, String> ultima = {};

  void publicar(String motivoQuitar) {
    final nueva = c.foto();
    nueva.forEach((id, json) {
      if (ultima[id] != json) {
        Sincronizador.instance.guardar(c.modulo, c.entidad, id, jsonDecode(json) as Map<String, dynamic>);
      }
    });
    for (final id in ultima.keys) {
      if (!nueva.containsKey(id)) {
        Sincronizador.instance.anular(c.modulo, c.entidad, id, motivoQuitar);
      }
    }
    ultima = nueva;
  }
}

/// Inserta o reemplaza por id en una lista.
void ponerEnLista<T>(List<T> lista, String id, T elemento, String Function(T) idDe) {
  final i = lista.indexWhere((x) => idDe(x) == id);
  if (i == -1) {
    lista.add(elemento);
  } else {
    lista[i] = elemento;
  }
}
