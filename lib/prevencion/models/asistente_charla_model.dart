enum TipoAsistenteCharla {
  trabajadorObra,
  visita,
  prestamo,
}

extension TipoAsistenteCharlaX on TipoAsistenteCharla {
  String get etiqueta {
    switch (this) {
      case TipoAsistenteCharla.trabajadorObra:
        return 'Trabajador obra';
      case TipoAsistenteCharla.visita:
        return 'Visita';
      case TipoAsistenteCharla.prestamo:
        return 'Prestamo';
    }
  }
}

class AsistenteCharla {
  const AsistenteCharla({
    required this.nombre,
    this.rut,
    this.cargo,
    this.empresa,
    this.obraOrigen,
    this.tipo = TipoAsistenteCharla.trabajadorObra,
    this.firmaPath,
    this.observacion,
  });

  final String nombre;
  final String? rut;
  final String? cargo;
  final String? empresa;
  final String? obraOrigen;
  final TipoAsistenteCharla tipo;
  final String? firmaPath;
  final String? observacion;

  bool get tieneFirmaDigital => firmaPath != null && firmaPath!.isNotEmpty;

  AsistenteCharla copyWith({
    String? nombre,
    String? rut,
    String? cargo,
    String? empresa,
    String? obraOrigen,
    TipoAsistenteCharla? tipo,
    String? firmaPath,
    String? observacion,
  }) {
    return AsistenteCharla(
      nombre: nombre ?? this.nombre,
      rut: rut ?? this.rut,
      cargo: cargo ?? this.cargo,
      empresa: empresa ?? this.empresa,
      obraOrigen: obraOrigen ?? this.obraOrigen,
      tipo: tipo ?? this.tipo,
      firmaPath: firmaPath ?? this.firmaPath,
      observacion: observacion ?? this.observacion,
    );
  }
}
