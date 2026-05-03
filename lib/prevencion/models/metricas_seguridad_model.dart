enum SeveridadEventoSeguridad {
  leve,
  conTiempoPerdido,
  grave,
}

class EventoSeguridad {
  const EventoSeguridad({
    required this.id,
    required this.obraId,
    required this.fecha,
    required this.categoria,
    required this.sector,
    required this.descripcion,
    required this.severidad,
    this.diasPerdidos = 0,
  });

  final String id;
  final String obraId;
  final DateTime fecha;
  final String categoria;
  final String sector;
  final String descripcion;
  final SeveridadEventoSeguridad severidad;
  final int diasPerdidos;
}

class PuntoTendenciaSeguridad {
  const PuntoTendenciaSeguridad({
    required this.etiqueta,
    required this.accidentes,
    required this.tasa,
  });

  final String etiqueta;
  final int accidentes;
  final double tasa;
}

class CategoriaAccidenteResumen {
  const CategoriaAccidenteResumen({
    required this.categoria,
    required this.total,
    required this.participacion,
  });

  final String categoria;
  final int total;
  final double participacion;
}

class ObraMetricasSeguridad {
  const ObraMetricasSeguridad({
    required this.obraId,
    required this.accidentes,
    required this.conTiempoPerdido,
    required this.diasSinAccidentes,
    required this.diasPerdidos,
    required this.tasaAccidentabilidad,
    required this.fechaUltimoAccidente,
  });

  final String obraId;
  final int accidentes;
  final int conTiempoPerdido;
  final int diasSinAccidentes;
  final int diasPerdidos;
  final double tasaAccidentabilidad;
  final DateTime? fechaUltimoAccidente;
}

class SeguridadDashboardResumen {
  const SeguridadDashboardResumen({
    required this.diasSinAccidentes,
    required this.accidentesRegistrados,
    required this.accidentesConTiempoPerdido,
    required this.accidentesGraves,
    required this.diasPerdidos,
    required this.dotacionTotal,
    required this.tasaAccidentabilidad,
    required this.fechaUltimoAccidente,
    required this.categoriaMasRecurrente,
    required this.repeticionesCategoria,
    required this.tendenciaMensual,
    required this.categoriasRecurrentes,
    required this.resumenPorObra,
  });

  final int diasSinAccidentes;
  final int accidentesRegistrados;
  final int accidentesConTiempoPerdido;
  final int accidentesGraves;
  final int diasPerdidos;
  final int dotacionTotal;
  final double tasaAccidentabilidad;
  final DateTime? fechaUltimoAccidente;
  final String categoriaMasRecurrente;
  final int repeticionesCategoria;
  final List<PuntoTendenciaSeguridad> tendenciaMensual;
  final List<CategoriaAccidenteResumen> categoriasRecurrentes;
  final List<ObraMetricasSeguridad> resumenPorObra;
}
