import 'package:flutter/foundation.dart';

import '../../core/remoto/id_unico.dart';
import '../../core/remoto/sincronizador.dart';
import '../models/riesgo_model.dart';
import '../sync/prevencion_json.dart';

class RiesgosRepository extends ChangeNotifier {
  RiesgosRepository._internal() {
    Sincronizador.instance.registrar(AdaptadorEntidad(
      modulo: 'prevencion',
      entidad: 'riesgos',
      limpiarLocal: () {
        _riesgos.clear();
        notifyListeners();
      },
      aplicar: (id, datos, anulacion) {
        final r = riesgoDesdeJson(datos);
        if (anulacion != null) {
          r
            ..anuladoEn = anulacion.en
            ..motivoAnulacion = anulacion.motivo;
        }
        final i = _riesgos.indexWhere((x) => x.id == id);
        if (i == -1) {
          _riesgos.add(r);
        } else {
          _riesgos[i] = r;
        }
        notifyListeners();
      },
    ));
  }

  void _publicar(Riesgo r) =>
      Sincronizador.instance.guardar('prevencion', 'riesgos', r.id, riesgoAJson(r));

  static final RiesgosRepository instance = RiesgosRepository._internal();

  final List<Riesgo> _riesgos = [
    Riesgo(
      id: 'R-001',
      obraId: 'obra-001',
      obraNombre: 'Edificio Vista Norte',
      registradoPor: 'Patricio Salinas',
      area: 'Excavaciones',
      ubicacion: 'Acceso norte - nivel 1',
      descripcion:
          'Se detecta borde de excavación sin barrera perimetral ni señalización visible.',
      comentario:
          'Se informa al capataz y se solicita cierre inmediato del sector.',
      nivel: NivelRiesgo.critico,
      responsable: 'Carlos Muñoz',
      accionInmediata: 'Instalar barandas temporales y cinta de seguridad.',
      fecha: DateTime.now().subtract(const Duration(hours: 2)),
      estado: EstadoRiesgo.pendiente,
    ),
    Riesgo(
      id: 'R-002',
      obraId: 'obra-001',
      obraNombre: 'Edificio Vista Norte',
      registradoPor: 'Daniela Flores',
      area: 'Bodega',
      ubicacion: 'Contenedor de herramientas',
      descripcion:
          'Extensión eléctrica con aislación dañada en zona de tránsito de personal.',
      comentario:
          'Pendiente verificar reposición y retiro definitivo del elemento.',
      nivel: NivelRiesgo.alto,
      responsable: 'Andrea Pizarro',
      accionInmediata:
          'Retirar la extensión y reemplazarla por una certificada.',
      fecha: DateTime.now().subtract(const Duration(days: 1, hours: 3)),
      planAccion: '1. Retirar la extensión dañada del área.\n'
          '2. Instalar una extensión certificada.\n'
          '3. Señalizar temporalmente el sector hasta validar el cambio.',
      comentarioAccion:
          'Se notificó a supervisión para ejecutar el recambio y verificar bloqueo del equipo.',
      accionDefinidaPor: 'Andrea Pizarro',
      usuarioComunicadoId: 'usr-sup-001',
      usuarioComunicadoNombre: 'Daniela Flores',
      usuarioComunicadoRol: 'Supervisor',
      fechaAccionTomada:
          DateTime.now().subtract(const Duration(days: 1, hours: 1)),
      responsableLevantamientoId: 'usr-sup-001',
      responsableLevantamientoNombre: 'Daniela Flores',
      responsableLevantamientoRol: 'Supervisor',
      fechaAsignacionLevantamiento:
          DateTime.now().subtract(const Duration(days: 1, hours: 1)),
      estado: EstadoRiesgo.enRevision,
    ),
    Riesgo(
      id: 'R-003',
      obraId: 'obra-002',
      obraNombre: 'Condominio Parque Sur',
      registradoPor: 'Andrea Pizarro',
      area: 'Circulación',
      ubicacion: 'Escalera de acceso a segundo nivel',
      descripcion:
          'Peldaños con residuos de yeso que aumentan el riesgo de resbalón.',
      comentario: 'Riesgo levantado después de limpieza y charla de refuerzo.',
      nivel: NivelRiesgo.medio,
      responsable: 'Luis Herrera',
      accionInmediata: 'Coordinar limpieza inmediata y señalizar superficie.',
      fecha: DateTime.now().subtract(const Duration(days: 2)),
      planAccion: '1. Ejecutar limpieza completa del tramo.\n'
          '2. Reforzar orden y aseo con la cuadrilla del turno.\n'
          '3. Verificar condición segura antes de liberar tránsito.',
      comentarioAccion:
          'El prevencionista dejó la instrucción y acompañó la verificación final.',
      accionDefinidaPor: 'Andrea Pizarro',
      usuarioComunicadoNombre: 'Luis Herrera',
      usuarioComunicadoRol: 'Supervisor',
      fechaAccionTomada:
          DateTime.now().subtract(const Duration(days: 1, hours: 12)),
      responsableLevantamientoNombre: 'Andrea Pizarro',
      responsableLevantamientoRol: 'Prevencionista',
      fechaAsignacionLevantamiento:
          DateTime.now().subtract(const Duration(days: 1, hours: 12)),
      comentarioLevantamiento:
          'Se dejó la escalera limpia, seca y habilitada nuevamente para tránsito.',
      fechaLevantamiento:
          DateTime.now().subtract(const Duration(days: 1, hours: 5)),
      estado: EstadoRiesgo.controlado,
    ),
  ];

  List<Riesgo> get todos {
    final copia = List<Riesgo>.from(_riesgos);
    copia.sort((a, b) => b.fecha.compareTo(a.fecha));
    return List.unmodifiable(copia);
  }

  List<Riesgo> obtenerPorObra(String obraId) {
    return todos.where((riesgo) => riesgo.obraId == obraId).toList();
  }

  Riesgo? obtenerPorId(String riesgoId) {
    for (final riesgo in _riesgos) {
      if (riesgo.id == riesgoId) {
        return riesgo;
      }
    }
    return null;
  }

  int get total => _riesgos.length;

  int get pendientes => _riesgos
      .where((riesgo) => riesgo.estado != EstadoRiesgo.controlado)
      .length;

  int get altosOCriticos => _riesgos
      .where(
        (riesgo) =>
            riesgo.nivel == NivelRiesgo.alto ||
            riesgo.nivel == NivelRiesgo.critico,
      )
      .length;

  int get controlados => _riesgos
      .where((riesgo) => riesgo.estado == EstadoRiesgo.controlado)
      .length;

  String generarNuevoId() {
    var correlativoMayor = 0;

    for (final riesgo in _riesgos) {
      final numero = correlativoDe(riesgo.id);
      if (numero != null && numero > correlativoMayor) {
        correlativoMayor = numero;
      }
    }

    final siguiente = correlativoMayor + 1;
    // El sufijo evita choques entre teléfonos que registran sin señal.
    return 'R-${siguiente.toString().padLeft(3, '0')}-${sufijoUnico()}';
  }

  void agregarRiesgo(Riesgo riesgo) {
    _riesgos.add(riesgo);
    notifyListeners();
    _publicar(riesgo);
  }

  bool avanzarEstado(
    String riesgoId, {
    String planAccion = '',
    String comentarioAccion = '',
    String accionDefinidaPor = '',
    String? usuarioComunicadoId,
    String usuarioComunicadoNombre = '',
    String usuarioComunicadoRol = '',
    DateTime? fechaAccionTomada,
    String? responsableLevantamientoId,
    String responsableLevantamientoNombre = '',
    String responsableLevantamientoRol = '',
    DateTime? fechaAsignacionLevantamiento,
    List<String> evidenciaLevantamientoPaths = const [],
    String comentarioLevantamiento = '',
    DateTime? fechaLevantamiento,
  }) {
    for (final riesgo in _riesgos) {
      if (riesgo.id == riesgoId) {
        switch (riesgo.estado) {
          case EstadoRiesgo.pendiente:
            riesgo.estado = EstadoRiesgo.enRevision;
            riesgo.planAccion = planAccion;
            riesgo.comentarioAccion = comentarioAccion;
            riesgo.accionDefinidaPor = accionDefinidaPor;
            riesgo.usuarioComunicadoId = usuarioComunicadoId;
            riesgo.usuarioComunicadoNombre = usuarioComunicadoNombre;
            riesgo.usuarioComunicadoRol = usuarioComunicadoRol;
            riesgo.fechaAccionTomada = fechaAccionTomada ?? DateTime.now();
            riesgo.responsableLevantamientoId = responsableLevantamientoId;
            riesgo.responsableLevantamientoNombre =
                responsableLevantamientoNombre;
            riesgo.responsableLevantamientoRol = responsableLevantamientoRol;
            riesgo.fechaAsignacionLevantamiento =
                fechaAsignacionLevantamiento ?? DateTime.now();
            break;
          case EstadoRiesgo.enRevision:
            if (evidenciaLevantamientoPaths.isEmpty) {
              return false;
            }
            riesgo.estado = EstadoRiesgo.controlado;
            riesgo.evidenciaLevantamientoPaths =
                List<String>.from(evidenciaLevantamientoPaths);
            riesgo.comentarioLevantamiento = comentarioLevantamiento;
            riesgo.fechaLevantamiento = fechaLevantamiento ?? DateTime.now();
            break;
          case EstadoRiesgo.controlado:
            return false;
        }

        notifyListeners();
        _publicar(riesgo);
        return true;
      }
    }

    return false;
  }

  /// Los riesgos no se eliminan: se anulan con motivo y quedan en el historial.
  void anularRiesgo(
    String riesgoId, {
    required String motivo,
    required String usuario,
  }) {
    for (final riesgo in _riesgos) {
      if (riesgo.id == riesgoId && !riesgo.anulado) {
        riesgo
          ..anuladoEn = DateTime.now()
          ..motivoAnulacion = motivo
          ..anuladoPor = usuario;
        notifyListeners();
        Sincronizador.instance.anular('prevencion', 'riesgos', riesgo.id, motivo);
        return;
      }
    }
  }
}
