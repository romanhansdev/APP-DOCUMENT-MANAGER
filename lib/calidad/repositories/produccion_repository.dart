import 'package:flutter/foundation.dart';

import '../../core/remoto/id_unico.dart';
import '../../core/remoto/repositorio_sincronizado.dart';
import '../models/observacion_model.dart' show EventoObservacion;
import '../models/produccion_model.dart';
import '../sync/calidad_json.dart';

/// Resultado de una acción que el flujo no permite (por ejemplo, entregar sin foto).
class ReglaProduccion implements Exception {
  ReglaProduccion(this.mensaje);

  final String mensaje;

  @override
  String toString() => mensaje;
}

/// 02 · Avance y producción. Se sincroniza como `calidad/produccion`.
/// Nada se borra: un registro equivocado se anula con motivo.
class ProduccionRepository extends ChangeNotifier with RepositorioSincronizado {
  ProduccionRepository._() {
    _registros.addAll(_ejemplos());
    sincronizarColeccion(ColeccionSync<RegistroProduccion>(
      modulo: 'calidad',
      entidad: 'produccion',
      elementos: () => _registros,
      id: (e) => e.id,
      aJson: produccionAJson,
      desdeJson: produccionDesdeJson,
      poner: (id, e) => ponerEnLista(_registros, id, e, (e) => e.id),
      quitar: (id) => _registros.removeWhere((e) => e.id == id),
      vaciar: _registros.clear,
    ));
  }

  static final ProduccionRepository instance = ProduccionRepository._();

  final List<RegistroProduccion> _registros = [];

  @override
  String get motivoQuitar => 'Anulado desde la app';

  List<RegistroProduccion> get todos {
    final l = List<RegistroProduccion>.from(_registros)
      ..sort((a, b) => b.fechaRegistro.compareTo(a.fechaRegistro));
    return List.unmodifiable(l);
  }

  RegistroProduccion? porId(String id) {
    for (final r in _registros) {
      if (r.id == id) return r;
    }
    return null;
  }

  String nuevoId() {
    var max = 0;
    for (final r in _registros) {
      final n = correlativoDe(r.id) ?? 0;
      if (n > max) max = n;
    }
    return 'PR-${(max + 1).toString().padLeft(4, '0')}-${sufijoUnico()}';
  }

  List<EventoObservacion> _con(
          RegistroProduccion r, String texto, String? autor) =>
      [
        ...r.historial,
        EventoObservacion(fecha: DateTime.now(), texto: texto, autor: autor)
      ];

  void agregar(RegistroProduccion r) {
    if (r.montoClp < 0) {
      throw ReglaProduccion('El monto no puede ser negativo.');
    }
    if (r.unidad.trim().isEmpty) {
      throw ReglaProduccion('Indica el departamento, casa o recinto.');
    }
    if (r.partida.trim().isEmpty) throw ReglaProduccion('Indica la partida.');
    _registros.add(r.copyWith(
        historial: _con(r, r.esExtra ? 'Registrado como extra' : 'Registrado',
            r.registradoPor)));
    notifyListeners();
  }

  void _modificar(
      String id, RegistroProduccion Function(RegistroProduccion r) cambio) {
    final i = _registros.indexWhere((r) => r.id == id);
    if (i == -1) return;
    _registros[i] = cambio(_registros[i]);
    notifyListeners();
  }

  void _exigirEditable(RegistroProduccion r) {
    if (r.aprobacion == AprobacionProduccion.aprobado) {
      throw ReglaProduccion(
          'La partida ya está aprobada: no se puede modificar.');
    }
  }

  void actualizarDatos(
    String id, {
    String? trabajadorId,
    String? trabajadorNombre,
    int? montoClp,
    bool? esExtra,
    String? autor,
  }) {
    final r = porId(id);
    if (r == null) return;
    _exigirEditable(r);
    if (montoClp != null && montoClp < 0) {
      throw ReglaProduccion('El monto no puede ser negativo.');
    }
    final cambios = <String>[
      if (trabajadorNombre != null && trabajadorNombre != r.trabajadorNombre)
        'trabajador: $trabajadorNombre',
      if (montoClp != null && montoClp != r.montoClp) 'monto: \$$montoClp',
      if (esExtra != null && esExtra != r.esExtra)
        esExtra ? 'pasa a extra' : 'pasa a contrato',
    ];
    if (cambios.isEmpty) return;
    _modificar(
        id,
        (r) => r.copyWith(
              trabajadorId: trabajadorId,
              trabajadorNombre: trabajadorNombre,
              montoClp: montoClp,
              esExtra: esExtra,
              historial: _con(r, 'Cambio de ${cambios.join(', ')}', autor),
            ));
  }

  void actualizarDescripcion(String id, String texto, {String? autor}) {
    final r = porId(id);
    if (r == null || (r.descripcion ?? '') == texto.trim()) return;
    _exigirEditable(r);
    _modificar(
        id,
        (r) => r.copyWith(
            descripcion: texto.trim().isEmpty ? null : texto.trim(),
            historial: _con(r, 'Observaciones actualizadas', autor)));
  }

  /// Asigna la cuadrilla que ejecutó la partida (null la quita).
  void asignarCuadrilla(String id, String? cuadrillaId,
      {String? nombre, String? autor}) {
    final r = porId(id);
    if (r == null || r.cuadrillaId == cuadrillaId) return;
    _exigirEditable(r);
    _modificar(
        id,
        (r) => r.copyWith(
              cuadrillaId: cuadrillaId,
              historial: _con(
                  r,
                  cuadrillaId == null
                      ? 'Sin cuadrilla'
                      : 'Cuadrilla: ${nombre ?? cuadrillaId}',
                  autor),
            ));
  }

  /// Reparte el monto entre trabajadores. Los porcentajes deben sumar 100.
  /// Una lista vacía vuelve al 100% para el trabajador responsable.
  void repartir(String id, List<RepartoMonto> reparto, {String? autor}) {
    final r = porId(id);
    if (r == null) return;
    _exigirEditable(r);
    final ids = <String>{};
    for (final p in reparto) {
      if (p.porcentaje <= 0 || p.porcentaje > 100) {
        throw ReglaProduccion('Cada porcentaje debe estar entre 1 y 100.');
      }
      if (!ids.add(p.trabajadorId)) {
        throw ReglaProduccion(
            '${p.trabajadorNombre} aparece dos veces en el reparto.');
      }
    }
    final suma = reparto.fold<int>(0, (s, p) => s + p.porcentaje);
    if (reparto.isNotEmpty && suma != 100) {
      throw ReglaProduccion('El reparto suma $suma%. Debe sumar 100%.');
    }
    _modificar(
        id,
        (r) => r.copyWith(
              reparto: List.unmodifiable(reparto),
              historial: _con(
                r,
                reparto.isEmpty
                    ? 'Monto completo para ${r.trabajadorNombre}'
                    : 'Reparto: ${reparto.map((p) => '${p.trabajadorNombre} ${p.porcentaje}%').join(', ')}',
                autor,
              ),
            ));
  }

  /// Total por trabajador (con reparto) de los registros dados.
  static Map<String, ({String nombre, int monto})> totalPorTrabajador(
      Iterable<RegistroProduccion> l) {
    final out = <String, ({String nombre, int monto})>{};
    for (final r in l) {
      for (final m in r.montosPorTrabajador) {
        final a = out[m.trabajadorId];
        out[m.trabajadorId] =
            (nombre: m.nombre, monto: (a?.monto ?? 0) + m.monto);
      }
    }
    return out;
  }

  void adjuntarEvidenciaExtra(String id, AdjuntoProduccion a, {String? autor}) {
    final r = porId(id);
    if (r == null) return;
    _exigirEditable(r);
    if (!r.esExtra) {
      throw ReglaProduccion('La foto de respaldo es solo para trabajos extra.');
    }
    _modificar(
        id,
        (r) => r.copyWith(
            evidenciaExtra: a,
            historial: _con(r, 'Foto de respaldo del extra', autor)));
  }

  void adjuntarManifiesto(String id, AdjuntoProduccion a, {String? autor}) {
    final r = porId(id);
    if (r == null) return;
    _exigirEditable(r);
    _modificar(
        id,
        (r) => r.copyWith(
            manifiesto: a,
            historial: _con(r, 'Manifiesto firmado adjunto', autor)));
  }

  void marcarEnProceso(String id, {String? autor}) {
    final r = porId(id);
    if (r == null || r.estadoEntrega != EstadoEntregaProduccion.pendiente) {
      return;
    }
    _modificar(
        id,
        (r) => r.copyWith(
            estadoEntrega: EstadoEntregaProduccion.enProceso,
            historial: _con(r, 'En proceso', autor)));
  }

  /// Entregar exige la foto del trabajo terminado. Queda por aprobar.
  void entregar(String id, AdjuntoProduccion fotoTerminado,
      {AdjuntoProduccion? manifiesto, String? autor}) {
    final r = porId(id);
    if (r == null) return;
    _exigirEditable(r);
    if (fotoTerminado.vacio) {
      throw ReglaProduccion(
          'Para entregar, adjunta la foto del trabajo terminado.');
    }
    _modificar(
        id,
        (r) => r.copyWith(
              estadoEntrega: EstadoEntregaProduccion.entregado,
              fotoEntrega: fotoTerminado,
              manifiesto: manifiesto ?? r.manifiesto,
              fechaEntrega: DateTime.now(),
              aprobacion: AprobacionProduccion.sinRevisar,
              motivoRechazo: null,
              historial:
                  _con(r, 'Entregado con foto del trabajo terminado', autor),
            ));
  }

  void aprobar(String id, {String? autor}) {
    final r = porId(id);
    if (r == null) return;
    if (!r.entregado) {
      throw ReglaProduccion('Solo se aprueba una partida entregada.');
    }
    _modificar(
        id,
        (r) => r.copyWith(
              aprobacion: AprobacionProduccion.aprobado,
              fechaAprobacion: DateTime.now(),
              aprobadoPor: autor,
              historial: _con(r, 'Aprobado', autor),
            ));
  }

  /// Rechazar devuelve la partida a "en proceso" y deja el motivo. Las fotos se conservan.
  void rechazar(String id, {required String motivo, String? autor}) {
    final r = porId(id);
    if (r == null) return;
    if (motivo.trim().isEmpty) {
      throw ReglaProduccion('Escribe el motivo del rechazo.');
    }
    _modificar(
        id,
        (r) => r.copyWith(
              aprobacion: AprobacionProduccion.rechazado,
              estadoEntrega: EstadoEntregaProduccion.enProceso,
              motivoRechazo: motivo.trim(),
              fechaAprobacion: null,
              aprobadoPor: null,
              historial: _con(r, 'Rechazado: ${motivo.trim()}', autor),
            ));
  }

  /// Anula un registro equivocado (en el servidor queda anulado con motivo, no se borra).
  void anular(String id) {
    final r = porId(id);
    if (r == null) return;
    _exigirEditable(r);
    _registros.removeWhere((x) => x.id == id);
    notifyListeners();
  }

  /// Para tests.
  @visibleForTesting
  void reiniciarConEjemplos() {
    _registros
      ..clear()
      ..addAll(_ejemplos());
    notifyListeners();
  }

  /// Datos de ejemplo para probar sin servidor. Con sesión de empresa se reemplazan
  /// por los del servidor (como el resto de Calidad).
  static List<RegistroProduccion> _ejemplos() {
    final hoy = DateTime.now();
    RegistroProduccion r(int n, String torre, String piso, String unidad,
            String partida, String tId, String tNombre, int monto,
            {bool extra = false,
            bool comun = false,
            EstadoEntregaProduccion estado = EstadoEntregaProduccion.pendiente,
            int dias = 0}) =>
        RegistroProduccion(
          id: 'PR-${n.toString().padLeft(4, '0')}-ejem',
          proyectoId: 'proyecto-general',
          proyectoNombre: 'Obra de ejemplo',
          torre: torre,
          piso: piso,
          unidad: unidad,
          esRecintoComun: comun,
          partida: partida,
          trabajadorId: tId,
          trabajadorNombre: tNombre,
          montoClp: monto,
          esExtra: extra,
          estadoEntrega: estado,
          fechaRegistro: hoy.subtract(Duration(days: dias)),
          fechaEntrega: estado == EstadoEntregaProduccion.entregado
              ? hoy.subtract(Duration(days: dias))
              : null,
          registradoPor: 'Ejemplo',
          cuadrillaId: tId == 'ejemplo-3' ? 'CU-sur-ejem' : 'CU-norte-ejem',
        );
    return [
      r(1, 'C', 'P2', 'C-201', 'Pulido general', 'ejemplo-1', 'Juan Pérez',
          20000,
          dias: 3),
      r(2, 'C', 'P2', 'C-202', 'Terminación completa', 'ejemplo-2',
          'Pedro Soto', 120000,
          estado: EstadoEntregaProduccion.enProceso, dias: 2),
      r(3, 'D', 'P3', 'D-301', 'Tapado de agujas', 'ejemplo-3', 'Luis Díaz',
          40000,
          extra: true, dias: 1),
      r(4, 'C', 'P3', 'Hall P3', 'Reparación extra', 'ejemplo-1', 'Juan Pérez',
          15000,
          extra: true, comun: true),
    ];
  }
}
