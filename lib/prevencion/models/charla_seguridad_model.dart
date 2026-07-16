import 'asistente_charla_model.dart';

enum EstadoCharla {
  pendiente,
  realizada,
  cerrada,
}

extension EstadoCharlaX on EstadoCharla {
  String get etiqueta {
    switch (this) {
      case EstadoCharla.pendiente:
        return 'Pendiente';
      case EstadoCharla.realizada:
        return 'Realizada';
      case EstadoCharla.cerrada:
        return 'Cerrada';
    }
  }
}

class CharlaSeguridad {
  final String id;
  final String obraId;
  final String obraNombre;
  final String registradoPor;
  final String? supervisorId;
  final String? plantillaId;
  final String? categoria;
  final String supervisor;
  final String sector;
  final String tema;
  final String objetivo;
  final String acuerdos;
  final List<String> asistentes;
  final List<AsistenteCharla> asistentesDetalle;
  final List<String> riesgosClaves;
  final List<String> referenciasNormativas;
  final List<String> fuentesApoyo;
  final String? evidenciaPath;
  final DateTime fecha;
  final bool? generadaDesdePrograma;
  final String? programaMensualId;
  final String? programaMensualNombre;
  EstadoCharla estado;

  CharlaSeguridad({
    required this.id,
    required this.obraId,
    required this.obraNombre,
    required this.registradoPor,
    this.supervisorId,
    this.plantillaId,
    this.categoria,
    required this.supervisor,
    required this.sector,
    required this.tema,
    required this.objetivo,
    required this.acuerdos,
    required this.asistentes,
    this.asistentesDetalle = const [],
    this.riesgosClaves = const [],
    this.referenciasNormativas = const [],
    this.fuentesApoyo = const [],
    required this.evidenciaPath,
    required this.fecha,
    this.generadaDesdePrograma,
    this.programaMensualId,
    this.programaMensualNombre,
    this.estado = EstadoCharla.pendiente,
  });

  /// Compatibilidad con registros viejos que no tenían esta bandera.
  bool get generadaDesdeProgramaSegura {
    return generadaDesdePrograma ?? false;
  }

  List<String> get asistentesParaMostrar {
    if (asistentesDetalle.isNotEmpty) {
      return asistentesDetalle.map((asistente) => asistente.nombre).toList();
    }
    return asistentes;
  }

  int get totalAsistentes => asistentesDetalle.isNotEmpty
      ? asistentesDetalle.length
      : asistentes.length;

  int get totalFirmasDigitales => asistentesDetalle
      .where((asistente) => asistente.tieneFirmaDigital)
      .length;

  int get totalExtras => asistentesDetalle
      .where(
          (asistente) => asistente.tipo != TipoAsistenteCharla.trabajadorObra)
      .length;
}
