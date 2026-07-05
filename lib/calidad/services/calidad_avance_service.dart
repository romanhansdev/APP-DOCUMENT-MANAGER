import '../models/casa_model.dart';
import '../models/espacios_calidad_model.dart';
import '../models/partida_model.dart';
import '../models/proyecto_calidad_model.dart';
import '../repositories/casas_repository.dart';
import '../repositories/espacios_calidad_repository.dart';
import '../repositories/partidas_repository.dart';
import '../repositories/proyectos_calidad_repository.dart';
import '../pages/calidad_programacion_page.dart';

class ProgramacionPartidaCalidadItem {
  const ProgramacionPartidaCalidadItem({
    required this.casa,
    required this.espacio,
    required this.partida,
    required this.revision,
  });

  final CasaModel casa;
  final EspacioCalidadModel espacio;
  final PartidaCalidadModel partida;
  final RevisionPartidaEspacioCalidad revision;
}

class CalidadAvanceService {
  CalidadAvanceService._internal();

  static final CalidadAvanceService instance = CalidadAvanceService._internal();

  final CasasRepository _casasRepository = CasasRepository.instance;
  final PartidasRepository _partidasRepository = PartidasRepository.instance;
  final ProyectosCalidadRepository _proyectosRepository =
      ProyectosCalidadRepository.instance;
  final EspaciosCalidadRepository _espaciosRepository =
      EspaciosCalidadRepository.instance;

  double _porcentajeDesdeEstado(EstadoRevisionPartidaEspacio estado) {
    switch (estado) {
      case EstadoRevisionPartidaEspacio.pendiente:
        return 0;
      case EstadoRevisionPartidaEspacio.enProceso:
        return 50;
      case EstadoRevisionPartidaEspacio.observada:
        return 75;
      case EstadoRevisionPartidaEspacio.terminada:
        return 100;
    }
  }

  double porcentajeCasa(CasaModel casa) {
    final espacios = _espaciosRepository.obtenerEspaciosPorCasa(casa.id);
    if (espacios.isEmpty || casa.partidaIds.isEmpty) {
      return 0;
    }

    var acumulado = 0.0;
    var total = 0;

    for (final espacio in espacios) {
      for (final partidaId in casa.partidaIds) {
        final revision = _espaciosRepository.obtenerRevision(
          casaId: casa.id,
          espacioId: espacio.id,
          partidaId: partidaId,
        );
        acumulado += _porcentajeDesdeEstado(revision.estado);
        total++;
      }
    }

    if (total == 0) return 0;
    return acumulado / total;
  }

  double porcentajeCasaPorPartida({
    required CasaModel casa,
    required String partidaId,
  }) {
    final espacios = _espaciosRepository.obtenerEspaciosPorCasa(casa.id);
    if (espacios.isEmpty) {
      return 0;
    }

    var acumulado = 0.0;
    for (final espacio in espacios) {
      final revision = _espaciosRepository.obtenerRevision(
        casaId: casa.id,
        espacioId: espacio.id,
        partidaId: partidaId,
      );
      acumulado += _porcentajeDesdeEstado(revision.estado);
    }

    return acumulado / espacios.length;
  }

  double porcentajeGeneral() {
    final casas = _casasRepository.todas;
    if (casas.isEmpty) return 0;
    final total = casas
        .map(porcentajeCasa)
        .fold<double>(0, (acumulado, valor) => acumulado + valor);
    return total / casas.length;
  }

  double porcentajeProyecto(ProyectoCalidadModel proyecto) {
    final casas = _casasRepository.obtenerPorProyecto(proyecto.id);
    if (casas.isEmpty) return 0;
    final total = casas
        .map(porcentajeCasa)
        .fold<double>(0, (acumulado, valor) => acumulado + valor);
    return total / casas.length;
  }

  List<CasaModel> get casas => _casasRepository.todas;

  List<PartidaCalidadModel> get partidas => _partidasRepository.todas;

  List<ProyectoCalidadModel> get proyectos => _proyectosRepository.todos;

  Map<PartidaCalidadModel, double> avancePorPartidaCasa(CasaModel casa) {
    final resultado = <PartidaCalidadModel, double>{};
    for (final partidaId in casa.partidaIds) {
      final partida = _partidasRepository.obtenerPorId(partidaId);
      if (partida == null) continue;
      resultado[partida] = porcentajeCasaPorPartida(
        casa: casa,
        partidaId: partida.id,
      );
    }
    return resultado;
  }

  Map<CasaModel, double> avancePorPartidaGlobal(String partidaId) {
    final resultado = <CasaModel, double>{};
    for (final casa in _casasRepository.todas) {
      if (!casa.partidaIds.contains(partidaId)) continue;
      resultado[casa] = porcentajeCasaPorPartida(
        casa: casa,
        partidaId: partidaId,
      );
    }
    return resultado;
  }

  Map<ProyectoCalidadModel, double> avancePorProyecto() {
    final resultado = <ProyectoCalidadModel, double>{};
    for (final proyecto in _proyectosRepository.todos) {
      resultado[proyecto] = porcentajeProyecto(proyecto);
    }
    return resultado;
  }

  List<ProgramacionPartidaCalidadItem> obtenerProgramacion({
    required VistaProgramacionCalidad vista,
    String? casaId,
  }) {
    final ahora = DateTime.now();
    final inicioHoy = DateTime(ahora.year, ahora.month, ahora.day);
    final finHoy = inicioHoy.add(const Duration(days: 1));
    final inicioSemana =
        inicioHoy.subtract(Duration(days: inicioHoy.weekday - 1));
    final finSemana = inicioSemana.add(const Duration(days: 7));
    final inicioMes = DateTime(ahora.year, ahora.month, 1);
    final finMes = DateTime(ahora.year, ahora.month + 1, 1);

    bool caeEnVista(RevisionPartidaEspacioCalidad revision) {
      final inicio = revision.fechaInicio;
      final termino = revision.fechaTermino ?? revision.fechaInicio;
      if (inicio == null) return false;

      switch (vista) {
        case VistaProgramacionCalidad.hoy:
          return !inicio.isAfter(finHoy) &&
              !(termino?.isBefore(inicioHoy) ?? false);
        case VistaProgramacionCalidad.semana:
          return !inicio.isAfter(finSemana) &&
              !(termino?.isBefore(inicioSemana) ?? false);
        case VistaProgramacionCalidad.mes:
          return !inicio.isAfter(finMes) &&
              !(termino?.isBefore(inicioMes) ?? false);
      }
    }

    final items = <ProgramacionPartidaCalidadItem>[];
    final revisiones = _espaciosRepository.obtenerTodasLasRevisiones();

    for (final revision in revisiones) {
      if (casaId != null && revision.casaId != casaId) continue;
      if (!caeEnVista(revision)) continue;

      final casa = _casasRepository.obtenerPorId(revision.casaId);
      final espacio =
          _espaciosRepository.obtenerEspacioPorId(revision.espacioId);
      final partida = _partidasRepository.obtenerPorId(revision.partidaId);

      if (casa == null || espacio == null || partida == null) {
        continue;
      }

      items.add(
        ProgramacionPartidaCalidadItem(
          casa: casa,
          espacio: espacio,
          partida: partida,
          revision: revision,
        ),
      );
    }

    items.sort((a, b) {
      final inicioA = a.revision.fechaInicio ?? DateTime(9999);
      final inicioB = b.revision.fechaInicio ?? DateTime(9999);
      return inicioA.compareTo(inicioB);
    });
    return items;
  }
}
