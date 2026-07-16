import '../../data/planilla_sueldos_data.dart';
import '../models/asistente_charla_model.dart';
import '../models/obra_prevencion_model.dart';

class CruceRrhhPrevencionService {
  CruceRrhhPrevencionService({
    PlanillaSueldosRepository? planillaRepository,
  }) : _planillaRepository =
            planillaRepository ?? PlanillaSueldosRepository.instance;

  final PlanillaSueldosRepository _planillaRepository;

  List<AsistenteCharla> asistentesEsperados({
    required ObraPrevencion obra,
    required DateTime fecha,
  }) {
    final obraRrhh = obra.nombreRrhh;
    final registros = _planillaRepository.obtenerPlanillaMesPorObra(
      fecha,
      obra: obraRrhh,
    );

    return registros
        .where((registro) {
          final estado = registro.estadoDia(fecha.day);
          return estado == EstadoAsistenciaPlanilla.presente ||
              estado == EstadoAsistenciaPlanilla.medioDia ||
              estado == EstadoAsistenciaPlanilla.pendiente;
        })
        .map(
          (registro) => AsistenteCharla(
            rut: registro.rut,
            nombre: registro.nombreCompleto,
            cargo: registro.cargo,
            obraOrigen: registro.obra,
            tipo: TipoAsistenteCharla.trabajadorObra,
          ),
        )
        .toList();
  }

  CruceCharlaRrhh construirCruce({
    required ObraPrevencion obra,
    required DateTime fecha,
    required List<AsistenteCharla> asistentesCharla,
  }) {
    final esperados = asistentesEsperados(obra: obra, fecha: fecha);
    final rutsCharla = asistentesCharla
        .map((asistente) => asistente.rut)
        .whereType<String>()
        .toSet();
    final rutsEsperados =
        esperados.map((asistente) => asistente.rut).whereType<String>().toSet();

    final faltantes = esperados
        .where((asistente) => !rutsCharla.contains(asistente.rut))
        .toList();
    final extras = asistentesCharla
        .where(
          (asistente) =>
              asistente.tipo != TipoAsistenteCharla.trabajadorObra ||
              asistente.rut == null ||
              !rutsEsperados.contains(asistente.rut),
        )
        .toList();

    return CruceCharlaRrhh(
      obraNombre: obra.nombre,
      fecha: fecha,
      esperados: esperados,
      asistentesCharla: asistentesCharla,
      faltantes: faltantes,
      extras: extras,
    );
  }
}

class CruceCharlaRrhh {
  const CruceCharlaRrhh({
    required this.obraNombre,
    required this.fecha,
    required this.esperados,
    required this.asistentesCharla,
    required this.faltantes,
    required this.extras,
  });

  final String obraNombre;
  final DateTime fecha;
  final List<AsistenteCharla> esperados;
  final List<AsistenteCharla> asistentesCharla;
  final List<AsistenteCharla> faltantes;
  final List<AsistenteCharla> extras;

  int get totalEsperados => esperados.length;
  int get totalCharla => asistentesCharla.length;
  int get totalFaltantes => faltantes.length;
  int get totalExtras => extras.length;
  int get totalFirmas =>
      asistentesCharla.where((asistente) => asistente.tieneFirmaDigital).length;

  bool get estaCuadrado => totalFaltantes == 0 && totalExtras == 0;
}
