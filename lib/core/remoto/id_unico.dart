import 'dart:math';

final _azar = Random.secure();
const _letras = 'abcdefghijkmnpqrstuvwxyz';

/// Sufijo corto al azar (solo letras) para que dos teléfonos que trabajan sin señal
/// no generen el mismo id. Ej: `R-004-kxqa`.
String sufijoUnico([int largo = 4]) =>
    List.generate(largo, (_) => _letras[_azar.nextInt(_letras.length)]).join();

/// Correlativo visible de un id con formato `PREFIJO-NNN[-sufijo]`.
int? correlativoDe(String id) {
  final m = RegExp(r'^[A-Za-z]+-(\d+)').firstMatch(id);
  return m == null ? null : int.tryParse(m.group(1)!);
}

DateTime? fechaDe(Object? v) => v == null ? null : DateTime.tryParse(v.toString())?.toLocal();

List<String> textos(Object? v) => v is List ? v.map((e) => e.toString()).toList() : <String>[];

T enumPorNombre<T extends Enum>(List<T> valores, Object? nombre, T porDefecto) {
  for (final v in valores) {
    if (v.name == nombre) return v;
  }
  return porDefecto;
}
