import 'dart:io';

import 'package:document_manager/core/remoto/sincronizador.dart';
import 'package:flutter_test/flutter_test.dart';

/// Lo que ya se descargó o se hizo en el teléfono tiene que seguir ahí
/// al abrir la app de nuevo, aunque no haya señal.
void main() {
  late Directory carpeta;
  final s = Sincronizador.instance;

  setUp(() async {
    carpeta = await Directory.systemTemp.createTemp('dm_persistencia');
    s.simularCierre();
    s.persistir = true;
    s.carpetaPrueba = carpeta;
  });

  tearDown(() async {
    s.simularCierre();
    s.carpetaPrueba = null;
    await carpeta.delete(recursive: true);
  });

  AdaptadorEntidad adaptador(
          Map<String, Map<String, dynamic>> lista, List<String> anulados) =>
      AdaptadorEntidad(
        modulo: 'prevencion',
        entidad: 'charla',
        aplicar: (id, datos, anulacion) {
          if (anulacion != null) {
            lista.remove(id);
            anulados.add(id);
          } else {
            lista[id] = datos;
          }
        },
        limpiarLocal: lista.clear,
      );

  test('los registros del servidor y los locales vuelven al reabrir sin señal',
      () async {
    await s.vincularParaPrueba();
    final antes = <String, Map<String, dynamic>>{};
    s.registrar(adaptador(antes, []));

    await s.aplicarRemotoParaPrueba({
      'modulo': 'prevencion',
      'entidad': 'charla',
      'id': 'c1',
      'version': 3,
      'datos': {'tema': 'Trabajo en altura'},
    });
    await s.guardar('prevencion', 'charla', 'c2', {'tema': 'Uso de EPP'});
    expect(antes.keys,
        ['c1']); // c2 lo pone el propio repositorio, no el sincronizador.

    // La app se cierra y se vuelve a abrir.
    s.simularCierre();
    await s.iniciar();
    final despues = <String, Map<String, dynamic>>{
      'ejemplo': {'tema': 'dato de ejemplo'},
    };
    s.registrar(adaptador(despues, []));

    expect(despues.keys, unorderedEquals(['c1', 'c2']));
    expect(despues['c1']!['tema'], 'Trabajo en altura');
    expect(despues['c2']!['tema'], 'Uso de EPP');
    expect(s.estado.pendientes, 1,
        reason: 'el cambio hecho sin señal sigue en la cola');
  });

  test('una anulación hecha sin señal se mantiene al reabrir', () async {
    await s.vincularParaPrueba();
    s.registrar(adaptador({}, []));
    await s.aplicarRemotoParaPrueba({
      'modulo': 'prevencion',
      'entidad': 'charla',
      'id': 'c1',
      'version': 1,
      'datos': {'tema': 'Orden y aseo'},
    });
    await s.anular('prevencion', 'charla', 'c1', 'Duplicada');

    s.simularCierre();
    await s.iniciar();
    final lista = <String, Map<String, dynamic>>{};
    final anulados = <String>[];
    s.registrar(adaptador(lista, anulados));

    expect(lista, isEmpty);
    expect(anulados, ['c1']);
  });

  test(
      'sin empresa vinculada no se guarda nada ni se reemplazan los datos de ejemplo',
      () async {
    final lista = <String, Map<String, dynamic>>{
      'ejemplo': {'tema': 'dato de ejemplo'},
    };
    s.registrar(adaptador(lista, []));
    await s.guardar('prevencion', 'charla', 'c9', {'tema': 'x'});

    s.simularCierre();
    await s.iniciar();
    s.registrar(adaptador(lista, []));
    expect(lista.keys, ['ejemplo']);
    expect(s.registrosLocales, 0);
  });
}
