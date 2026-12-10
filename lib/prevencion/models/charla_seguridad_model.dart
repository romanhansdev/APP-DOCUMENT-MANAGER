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
  final List<String> trabajosOperacion;
  final List<String> recursosUtilizados;
  final List<String> riesgosClaves;
  final List<String> medidasPrevencion;
  final List<String> referenciasNormativas;
  final List<String> fuentesApoyo;
  final String observaciones;
  final String? evidenciaPath;
  final String? fotoPersonalPath;
  final String? fotoRegistroFirmadoPath;
  final DateTime fecha;
  final bool? generadaDesdePrograma;
  final String? programaMensualId;
  final String? programaMensualNombre;
  EstadoCharla estado;

  /// Un registro firmado no se borra: se anula con motivo y queda visible.
  DateTime? anuladaEn;
  String? motivoAnulacion;
  String? anuladaPor;

  /// Id de la charla en el servidor de cumplimiento, si ya se sincronizó.
  String? servidorId;

  bool get anulada => anuladaEn != null;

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
    this.trabajosOperacion = const [],
    this.recursosUtilizados = const [],
    this.riesgosClaves = const [],
    this.medidasPrevencion = const [],
    this.referenciasNormativas = const [],
    this.fuentesApoyo = const [],
    this.observaciones = '',
    required this.evidenciaPath,
    this.fotoPersonalPath,
    this.fotoRegistroFirmadoPath,
    required this.fecha,
    this.generadaDesdePrograma,
    this.programaMensualId,
    this.programaMensualNombre,
    this.estado = EstadoCharla.pendiente,
    this.anuladaEn,
    this.motivoAnulacion,
    this.anuladaPor,
    this.servidorId,
  });

  /// Compatibilidad con registros viejos que no tenían esta bandera.
  bool get generadaDesdeProgramaSegura {
    return generadaDesdePrograma ?? false;
  }

  CharlaSeguridad copyWith({
    String? id,
    String? obraId,
    String? obraNombre,
    String? registradoPor,
    String? supervisorId,
    String? plantillaId,
    String? categoria,
    String? supervisor,
    String? sector,
    String? tema,
    String? objetivo,
    String? acuerdos,
    List<String>? asistentes,
    List<AsistenteCharla>? asistentesDetalle,
    List<String>? trabajosOperacion,
    List<String>? recursosUtilizados,
    List<String>? riesgosClaves,
    List<String>? medidasPrevencion,
    List<String>? referenciasNormativas,
    List<String>? fuentesApoyo,
    String? observaciones,
    String? evidenciaPath,
    String? fotoPersonalPath,
    String? fotoRegistroFirmadoPath,
    DateTime? fecha,
    bool? generadaDesdePrograma,
    String? programaMensualId,
    String? programaMensualNombre,
    EstadoCharla? estado,
  }) {
    return CharlaSeguridad(
      id: id ?? this.id,
      obraId: obraId ?? this.obraId,
      obraNombre: obraNombre ?? this.obraNombre,
      registradoPor: registradoPor ?? this.registradoPor,
      supervisorId: supervisorId ?? this.supervisorId,
      plantillaId: plantillaId ?? this.plantillaId,
      categoria: categoria ?? this.categoria,
      supervisor: supervisor ?? this.supervisor,
      sector: sector ?? this.sector,
      tema: tema ?? this.tema,
      objetivo: objetivo ?? this.objetivo,
      acuerdos: acuerdos ?? this.acuerdos,
      asistentes: asistentes ?? this.asistentes,
      asistentesDetalle: asistentesDetalle ?? this.asistentesDetalle,
      trabajosOperacion: trabajosOperacion ?? this.trabajosOperacion,
      recursosUtilizados: recursosUtilizados ?? this.recursosUtilizados,
      riesgosClaves: riesgosClaves ?? this.riesgosClaves,
      medidasPrevencion: medidasPrevencion ?? this.medidasPrevencion,
      referenciasNormativas:
          referenciasNormativas ?? this.referenciasNormativas,
      fuentesApoyo: fuentesApoyo ?? this.fuentesApoyo,
      observaciones: observaciones ?? this.observaciones,
      evidenciaPath: evidenciaPath ?? this.evidenciaPath,
      fotoPersonalPath: fotoPersonalPath ?? this.fotoPersonalPath,
      fotoRegistroFirmadoPath:
          fotoRegistroFirmadoPath ?? this.fotoRegistroFirmadoPath,
      fecha: fecha ?? this.fecha,
      generadaDesdePrograma:
          generadaDesdePrograma ?? this.generadaDesdePrograma,
      programaMensualId: programaMensualId ?? this.programaMensualId,
      programaMensualNombre:
          programaMensualNombre ?? this.programaMensualNombre,
      estado: estado ?? this.estado,
      anuladaEn: anuladaEn,
      motivoAnulacion: motivoAnulacion,
      anuladaPor: anuladaPor,
      servidorId: servidorId,
    );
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

  String? get fotoRegistroFirmadoSegura {
    return fotoRegistroFirmadoPath ?? evidenciaPath;
  }

  bool get tieneEvidenciaTerrenoCompleta {
    return fotoPersonalPath != null && fotoRegistroFirmadoSegura != null;
  }
}
