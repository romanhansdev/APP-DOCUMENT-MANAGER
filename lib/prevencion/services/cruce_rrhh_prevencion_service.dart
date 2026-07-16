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
    final prestamosDestino = _planillaRepository.obtenerPrestamosMes(
      fecha,
      obraDestino: obraRrhh,
      dia: fecha.day,
    );

    return registros.where((registro) {
      final estado = registro.estadoDia(fecha.day);
      return estado == EstadoAsistenciaPlanilla.presente ||
          estado == EstadoAsistenciaPlanilla.medioDia ||
          estado == EstadoAsistenciaPlanilla.pendiente;
    }).map(
      (registro) {
        final prestamo = prestamosDestino
            .where(
              (item) =>
                  _normalizarRut(item.rut) == _normalizarRut(registro.rut),
            )
            .cast<PrestamoTrabajadorPlanilla?>()
            .firstWhere((item) => item != null, orElse: () => null);
        return AsistenteCharla(
          rut: registro.rut,
          nombre: registro.nombreCompleto,
          cargo: registro.cargo,
          obraOrigen: prestamo?.obraOrigen ?? registro.obra,
          tipo: prestamo == null
              ? TipoAsistenteCharla.trabajadorObra
              : TipoAsistenteCharla.prestamo,
          observacion: prestamo == null
              ? null
              : 'A prestamo desde ${prestamo.obraOrigen}',
        );
      },
    ).toList();
  }

  AsistenteCharla? resolverAsistentePorRut({
    required ObraPrevencion obra,
    required DateTime fecha,
    required String rut,
  }) {
    final rutNormalizado = _normalizarRut(rut);
    if (rutNormalizado.isEmpty) {
      return null;
    }

    final obraRrhh = obra.nombreRrhh;
    final prestamos = _planillaRepository.obtenerPrestamosMes(
      fecha,
      obraDestino: obraRrhh,
      dia: fecha.day,
    );
    PrestamoTrabajadorPlanilla? prestamo;
    for (final item in prestamos) {
      if (_normalizarRut(item.rut) == rutNormalizado) {
        prestamo = item;
        break;
      }
    }
    if (prestamo != null && prestamo.obraDestino == obraRrhh) {
      return AsistenteCharla(
        rut: prestamo.rut,
        nombre: prestamo.nombreTrabajador,
        cargo: prestamo.cargo,
        obraOrigen: prestamo.obraOrigen,
        tipo: TipoAsistenteCharla.prestamo,
        observacion: 'A prestamo desde ${prestamo.obraOrigen}',
      );
    }

    final registros = _planillaRepository.obtenerPlanillaMes(fecha);
    for (final registro in registros) {
      if (_normalizarRut(registro.rut) != rutNormalizado) {
        continue;
      }

      final esMismaObra = registro.obra == obraRrhh;
      return AsistenteCharla(
        rut: registro.rut,
        nombre: registro.nombreCompleto,
        cargo: registro.cargo,
        obraOrigen: registro.obra,
        tipo: esMismaObra
            ? TipoAsistenteCharla.trabajadorObra
            : TipoAsistenteCharla.prestamo,
        observacion: esMismaObra
            ? 'Reconocido desde RRHH'
            : 'Trabajador de ${registro.obra}; confirmar prestamo en RRHH',
      );
    }

    return null;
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
              asistente.tipo == TipoAsistenteCharla.visita ||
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

  String _normalizarRut(String rut) {
    return rut
        .toLowerCase()
        .replaceAll('.', '')
        .replaceAll('-', '')
        .replaceAll(' ', '')
        .trim();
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
