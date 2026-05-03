enum TipoRestriccion {
  accesoTotal,
  accesoParcial,
  accesoControlado,
}

extension TipoRestriccionX on TipoRestriccion {
  String get etiqueta {
    switch (this) {
      case TipoRestriccion.accesoTotal:
        return 'Acceso total';
      case TipoRestriccion.accesoParcial:
        return 'Acceso parcial';
      case TipoRestriccion.accesoControlado:
        return 'Acceso controlado';
    }
  }
}

enum EstadoZona {
  activa,
  enMonitoreo,
  liberada,
}

extension EstadoZonaX on EstadoZona {
  String get etiqueta {
    switch (this) {
      case EstadoZona.activa:
        return 'Activa';
      case EstadoZona.enMonitoreo:
        return 'En monitoreo';
      case EstadoZona.liberada:
        return 'Liberada';
    }
  }
}

class ZonaRestringida {
  final String id;
  final String obraId;
  final String obraNombre;
  final String registradoPor;
  final String nombre;
  final String ubicacion;
  final String motivo;
  final TipoRestriccion tipoRestriccion;
  final String responsable;
  final String medidasControl;
  final String comentario;
  final DateTime fechaRegistro;
  final DateTime? vigenteHasta;
  EstadoZona estado;

  ZonaRestringida({
    required this.id,
    required this.obraId,
    required this.obraNombre,
    required this.registradoPor,
    required this.nombre,
    required this.ubicacion,
    required this.motivo,
    required this.tipoRestriccion,
    required this.responsable,
    required this.medidasControl,
    this.comentario = '',
    required this.fechaRegistro,
    this.vigenteHasta,
    this.estado = EstadoZona.activa,
  });
}
