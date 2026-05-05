enum NivelCalidadEspacio {
  primerNivel,
  segundoNivel,
  tercerNivel,
  cuartoNivel,
  quintoNivel,
  sextoNivel,
}

extension NivelCalidadEspacioX on NivelCalidadEspacio {
  int get numero {
    switch (this) {
      case NivelCalidadEspacio.primerNivel:
        return 1;
      case NivelCalidadEspacio.segundoNivel:
        return 2;
      case NivelCalidadEspacio.tercerNivel:
        return 3;
      case NivelCalidadEspacio.cuartoNivel:
        return 4;
      case NivelCalidadEspacio.quintoNivel:
        return 5;
      case NivelCalidadEspacio.sextoNivel:
        return 6;
    }
  }

  String get etiqueta {
    switch (this) {
      case NivelCalidadEspacio.primerNivel:
        return 'Primer nivel';
      case NivelCalidadEspacio.segundoNivel:
        return 'Segundo nivel';
      case NivelCalidadEspacio.tercerNivel:
        return 'Tercer nivel';
      case NivelCalidadEspacio.cuartoNivel:
        return 'Cuarto nivel';
      case NivelCalidadEspacio.quintoNivel:
        return 'Quinto nivel';
      case NivelCalidadEspacio.sextoNivel:
        return 'Sexto nivel';
    }
  }

  List<String> get sugerenciasBase {
    switch (this) {
      case NivelCalidadEspacio.primerNivel:
        return const [
          'Acceso',
          'Living comedor',
          'Comedor',
          'Cocina',
          'Baño',
          'Dormitorio principal',
        ];
      case NivelCalidadEspacio.segundoNivel:
        return const [
          'Dormitorio 1',
          'Dormitorio 2',
          'Sala de estar',
          'Baño',
          'Closet',
          'Dormitorio principal',
        ];
      case NivelCalidadEspacio.tercerNivel:
        return const [
          'Sala multiuso',
          'Dormitorio 3',
          'Baño',
          'Terraza',
          'Lavadero',
        ];
      case NivelCalidadEspacio.cuartoNivel:
        return const [
          'Terraza',
          'Quincho',
          'Bodega',
          'Sala de máquinas',
          'Baño',
        ];
      case NivelCalidadEspacio.quintoNivel:
        return const [
          'Terraza técnica',
          'Bodega',
          'Sala de equipos',
          'Pasillo',
        ];
      case NivelCalidadEspacio.sextoNivel:
        return const [
          'Azotea',
          'Sala técnica',
          'Bodega',
          'Pasillo',
        ];
    }
  }
}

enum EstadoRevisionPartidaEspacio {
  pendiente,
  enProceso,
  terminada,
  observada,
}

extension EstadoRevisionPartidaEspacioX on EstadoRevisionPartidaEspacio {
  String get etiqueta {
    switch (this) {
      case EstadoRevisionPartidaEspacio.pendiente:
        return 'Pendiente';
      case EstadoRevisionPartidaEspacio.enProceso:
        return 'En proceso';
      case EstadoRevisionPartidaEspacio.terminada:
        return 'Terminada';
      case EstadoRevisionPartidaEspacio.observada:
        return 'Observada';
    }
  }
}

enum FrecuenciaPlanificacionCalidad {
  diaria,
  semanal,
  mensual,
}

extension FrecuenciaPlanificacionCalidadX on FrecuenciaPlanificacionCalidad {
  String get etiqueta {
    switch (this) {
      case FrecuenciaPlanificacionCalidad.diaria:
        return 'Diaria';
      case FrecuenciaPlanificacionCalidad.semanal:
        return 'Semanal';
      case FrecuenciaPlanificacionCalidad.mensual:
        return 'Mensual';
    }
  }
}

class EspacioCalidadModel {
  const EspacioCalidadModel({
    required this.id,
    required this.casaId,
    required this.nombre,
    required this.nivel,
    required this.fechaCreacion,
  });

  final String id;
  final String casaId;
  final String nombre;
  final NivelCalidadEspacio nivel;
  final DateTime fechaCreacion;
}

class RevisionPartidaEspacioCalidad {
  const RevisionPartidaEspacioCalidad({
    required this.casaId,
    required this.espacioId,
    required this.partidaId,
    required this.estado,
    required this.fechaActualizacion,
    this.actualizadoPor,
    this.frecuencia = FrecuenciaPlanificacionCalidad.semanal,
    this.fechaInicio,
    this.fechaTermino,
  });

  final String casaId;
  final String espacioId;
  final String partidaId;
  final EstadoRevisionPartidaEspacio estado;
  final DateTime fechaActualizacion;
  final String? actualizadoPor;
  final FrecuenciaPlanificacionCalidad frecuencia;
  final DateTime? fechaInicio;
  final DateTime? fechaTermino;
}

class EspacioDetalleArgs {
  const EspacioDetalleArgs({
    required this.casaId,
    required this.espacioId,
    this.partidaIdPreferida,
  });

  final String casaId;
  final String espacioId;
  final String? partidaIdPreferida;
}
