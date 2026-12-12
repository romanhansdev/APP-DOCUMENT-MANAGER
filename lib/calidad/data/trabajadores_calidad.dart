import '../../data/trabajadores_data.dart';

/// Trabajador de RR.HH. que Calidad puede asignar como responsable.
/// Calidad no guarda su propia lista: usa la de RR.HH. (el RUT es el id).
class TrabajadorAsignable {
  const TrabajadorAsignable(
      {required this.id, required this.nombre, this.cargo, this.obra});

  final String id;
  final String nombre;
  final String? cargo;
  final String? obra;
}

List<TrabajadorAsignable> trabajadoresAsignables({String? obra}) {
  final lista = <TrabajadorAsignable>[];
  for (final t in TrabajadoresData.obtenerTrabajadores()) {
    final estado = (t['estado'] ?? '').toString().toLowerCase();
    if (estado.contains('finiquit')) continue;
    final o = t['hito']?.toString();
    if (obra != null && obra.isNotEmpty && o != null && o != obra) continue;
    final nombre = '${t['nombres'] ?? ''} ${t['apellidos'] ?? ''}'.trim();
    if (nombre.isEmpty) continue;
    lista.add(TrabajadorAsignable(
        id: (t['rut'] ?? nombre).toString(),
        nombre: nombre,
        cargo: t['cargo']?.toString(),
        obra: o));
  }
  lista.sort((a, b) => a.nombre.compareTo(b.nombre));
  return lista;
}
