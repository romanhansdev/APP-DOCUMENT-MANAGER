import '../../calidad/repositories/avances_repository.dart';
import '../../calidad/repositories/casas_repository.dart';
import '../../calidad/repositories/cuadrillas_repository.dart';
import '../../calidad/repositories/espacios_calidad_repository.dart';
import '../../calidad/repositories/equipos_produccion_repository.dart';
import '../../calidad/repositories/observaciones_repository.dart';
import '../../calidad/repositories/partidas_repository.dart';
import '../../calidad/repositories/plan_partidas_casa_repository.dart';
import '../../calidad/repositories/planilla_programacion_repository.dart';
import '../../calidad/repositories/produccion_repository.dart';
import '../../calidad/repositories/proyectos_calidad_repository.dart';
import '../../prevencion/data/charlas_seguridad_data.dart';
import '../../prevencion/data/metricas_seguridad_data.dart';
import '../../prevencion/data/prevencion_session.dart';
import '../../prevencion/data/riesgos_data.dart';
import 'sincronizador.dart';

/// Carga la cola guardada en el teléfono y registra todos los repositorios
/// antes de la primera descarga, para que ningún cambio del servidor se pierda.
Future<void> iniciarSincronizacion() async {
  await Sincronizador.instance.iniciar();
  for (final r in <Object>[
    PrevencionSession.instance,
    RiesgosRepository.instance,
    CharlasSeguridadRepository.instance,
    SeguridadMetricasRepository.instance,
    ProyectosCalidadRepository.instance,
    PartidasRepository.instance,
    CasasRepository.instance,
    EspaciosCalidadRepository.instance,
    EquiposProduccionRepository.instance,
    ObservacionesRepository.instance,
    AvancesRepository.instance,
    PlanPartidasCasaRepository.instance,
    PlanillaProgramacionRepository.instance,
    ProduccionRepository.instance,
    CuadrillasRepository.instance,
  ]) {
    r.hashCode; // Fuerza la creación del singleton (registra su adaptador).
  }
}
