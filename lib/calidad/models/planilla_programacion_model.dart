enum EstadoCeldaProgramacion {
  programada,
  enProceso,
  completada,
  observada,
}

extension EstadoCeldaProgramacionX on EstadoCeldaProgramacion {
  String get etiqueta {
    switch (this) {
      case EstadoCeldaProgramacion.programada:
        return 'Programada';
      case EstadoCeldaProgramacion.enProceso:
        return 'En proceso';
      case EstadoCeldaProgramacion.completada:
        return 'Completada';
      case EstadoCeldaProgramacion.observada:
        return 'Observada';
    }
  }
}

class CeldaPlanillaProgramacionModel {
  const CeldaPlanillaProgramacionModel({
    required this.fecha,
    this.valor = '',
    this.estado = EstadoCeldaProgramacion.programada,
  });

  final DateTime fecha;
  final String valor;
  final EstadoCeldaProgramacion estado;

  CeldaPlanillaProgramacionModel copyWith({
    DateTime? fecha,
    String? valor,
    EstadoCeldaProgramacion? estado,
  }) {
    return CeldaPlanillaProgramacionModel(
      fecha: fecha ?? this.fecha,
      valor: valor ?? this.valor,
      estado: estado ?? this.estado,
    );
  }
}

enum EstadoFilaProgramacion {
  pendiente,
  enCurso,
  porVencer,
  atrasada,
  cumplida,
}

extension EstadoFilaProgramacionX on EstadoFilaProgramacion {
  String get etiqueta {
    switch (this) {
      case EstadoFilaProgramacion.pendiente:
        return 'Pendiente';
      case EstadoFilaProgramacion.enCurso:
        return 'En curso';
      case EstadoFilaProgramacion.porVencer:
        return 'Por vencer';
      case EstadoFilaProgramacion.atrasada:
        return 'Atrasada';
      case EstadoFilaProgramacion.cumplida:
        return 'Cumplida';
    }
  }
}

class FilaPlanillaProgramacionModel {
  const FilaPlanillaProgramacionModel({
    required this.id,
    required this.proyectoId,
    required this.casaId,
    required this.partidaId,
    required this.fechaInicio,
    required this.fechaTermino,
    this.etapaId,
    this.responsable,
    this.responsableUsuarioId,
    this.campoExtraNombre,
    this.campoExtraValor,
    this.meta = '',
    this.estado = EstadoFilaProgramacion.pendiente,
    this.celdas = const [],
  });

  final String id;
  final String proyectoId;
  final String casaId;
  final String partidaId;
  final String? etapaId;
  final String? responsable;
  final String? responsableUsuarioId;
  final DateTime fechaInicio;
  final DateTime fechaTermino;
  final String? campoExtraNombre;
  final String? campoExtraValor;
  final String meta;
  final EstadoFilaProgramacion estado;
  final List<CeldaPlanillaProgramacionModel> celdas;

  double get porcentajeCumplimiento {
    if (estado == EstadoFilaProgramacion.cumplida) {
      return 100;
    }
    if (celdas.isEmpty) {
      return 0;
    }
    final completadas = celdas
        .where((celda) => celda.estado == EstadoCeldaProgramacion.completada)
        .length;
    return (completadas / celdas.length) * 100;
  }

  FilaPlanillaProgramacionModel copyWith({
    String? id,
    String? proyectoId,
    String? casaId,
    String? partidaId,
    Object? etapaId = _valorNoDefinidoProgramacion,
    Object? responsable = _valorNoDefinidoProgramacion,
    Object? responsableUsuarioId = _valorNoDefinidoProgramacion,
    DateTime? fechaInicio,
    DateTime? fechaTermino,
    Object? campoExtraNombre = _valorNoDefinidoProgramacion,
    Object? campoExtraValor = _valorNoDefinidoProgramacion,
    String? meta,
    EstadoFilaProgramacion? estado,
    List<CeldaPlanillaProgramacionModel>? celdas,
  }) {
    return FilaPlanillaProgramacionModel(
      id: id ?? this.id,
      proyectoId: proyectoId ?? this.proyectoId,
      casaId: casaId ?? this.casaId,
      partidaId: partidaId ?? this.partidaId,
      etapaId: etapaId == _valorNoDefinidoProgramacion
          ? this.etapaId
          : etapaId as String?,
      responsable: responsable == _valorNoDefinidoProgramacion
          ? this.responsable
          : responsable as String?,
      responsableUsuarioId: responsableUsuarioId == _valorNoDefinidoProgramacion
          ? this.responsableUsuarioId
          : responsableUsuarioId as String?,
      fechaInicio: fechaInicio ?? this.fechaInicio,
      fechaTermino: fechaTermino ?? this.fechaTermino,
      campoExtraNombre: campoExtraNombre == _valorNoDefinidoProgramacion
          ? this.campoExtraNombre
          : campoExtraNombre as String?,
      campoExtraValor: campoExtraValor == _valorNoDefinidoProgramacion
          ? this.campoExtraValor
          : campoExtraValor as String?,
      meta: meta ?? this.meta,
      estado: estado ?? this.estado,
      celdas: celdas ?? this.celdas,
    );
  }
}

const Object _valorNoDefinidoProgramacion = Object();
