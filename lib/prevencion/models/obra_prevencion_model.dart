class ObraPrevencion {
  final String id;
  final String nombre;
  final String ubicacion;
  final String mandante;
  final String prevencionistaId;
  final List<String> supervisorIds;
  final String? rrhhObraNombre;

  ObraPrevencion({
    required this.id,
    required this.nombre,
    required this.ubicacion,
    required this.mandante,
    required this.prevencionistaId,
    required this.supervisorIds,
    this.rrhhObraNombre,
  });

  String get nombreRrhh => rrhhObraNombre ?? nombre;

  ObraPrevencion copyWith({
    String? id,
    String? nombre,
    String? ubicacion,
    String? mandante,
    String? prevencionistaId,
    List<String>? supervisorIds,
    String? rrhhObraNombre,
  }) {
    return ObraPrevencion(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      ubicacion: ubicacion ?? this.ubicacion,
      mandante: mandante ?? this.mandante,
      prevencionistaId: prevencionistaId ?? this.prevencionistaId,
      supervisorIds: supervisorIds ?? this.supervisorIds,
      rrhhObraNombre: rrhhObraNombre ?? this.rrhhObraNombre,
    );
  }
}
