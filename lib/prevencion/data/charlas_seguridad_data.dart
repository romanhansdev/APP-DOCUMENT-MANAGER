import 'package:flutter/foundation.dart';

import '../../core/remoto/id_unico.dart';
import '../../core/remoto/sincronizador.dart';
import '../models/charla_seguridad_model.dart';
import '../sync/prevencion_json.dart';

class CharlasSeguridadRepository extends ChangeNotifier {
  void _registrarSincronizacion() {
    Sincronizador.instance.registrar(AdaptadorEntidad(
      modulo: 'prevencion',
      entidad: 'charlas',
      limpiarLocal: () {
        _charlas.clear();
        notifyListeners();
      },
      aplicar: (id, datos, anulacion) {
        final c = charlaDesdeJson(datos);
        if (anulacion != null) {
          c
            ..anuladaEn = anulacion.en
            ..motivoAnulacion = anulacion.motivo;
        }
        final i = _charlas.indexWhere((x) => x.id == id);
        if (i == -1) {
          _charlas.add(c);
        } else {
          _charlas[i] = c;
        }
        notifyListeners();
      },
    ));
  }

  void _publicar(CharlaSeguridad c) =>
      Sincronizador.instance.guardar('prevencion', 'charlas', c.id, charlaAJson(c));

  CharlasSeguridadRepository._internal() {
    _registrarSincronizacion();
  }

  static final CharlasSeguridadRepository instance =
      CharlasSeguridadRepository._internal();

  final List<CharlaSeguridad> _charlas = [
    CharlaSeguridad(
      id: 'CS-001',
      obraId: 'obra-001',
      obraNombre: 'Pullmahue',
      registradoPor: 'Patricio Salinas',
      plantillaId: 'plantilla-excavaciones',
      categoria: 'Movimiento de tierra',
      supervisor: 'Patricio Salinas',
      sector: 'Excavaciones - frente norte',
      tema: 'Trabajo seguro en borde de excavación',
      objetivo:
          'Reforzar distancias de seguridad, uso de barreras y control de tránsito peatonal.',
      acuerdos:
          'Instalar señalética antes del turno de tarde y prohibir ingreso sin autorización.',
      asistentes: [
        'José Pérez',
        'Luis Torres',
        'Matías Rojas',
        'Camila Soto',
      ],
      riesgosClaves: [
        'Caída a excavación',
        'Derrumbe de terreno',
        'Tránsito cercano de maquinaria',
      ],
      referenciasNormativas: [
        'Ley 16.744',
        'DS 40, art. 21',
        'DS 594',
      ],
      fuentesApoyo: [
        'ACHS: Excavaciones',
      ],
      evidenciaPath: null,
      fotoPersonalPath: null,
      fotoRegistroFirmadoPath: null,
      fecha: DateTime.now().subtract(const Duration(hours: 2)),
      estado: EstadoCharla.realizada,
    ),
    CharlaSeguridad(
      id: 'CS-002',
      obraId: 'obra-001',
      obraNombre: 'Pullmahue',
      registradoPor: 'Patricio Salinas',
      supervisorId: 'usr-sup-001',
      plantillaId: 'plantilla-orden-limpieza',
      categoria: 'Condiciones de la faena',
      supervisor: 'Daniela Flores',
      sector: 'Bodega central',
      tema: 'Orden, limpieza y control de extensiones',
      objetivo:
          'Reducir riesgos de tropiezo y prevenir uso de herramientas eléctricas defectuosas.',
      acuerdos:
          'Separar residuos por cuadrilla y revisar extensiones antes de iniciar faena.',
      asistentes: const [],
      riesgosClaves: [
        'Caídas al mismo nivel',
        'Golpes contra materiales mal almacenados',
        'Incendio por residuos o cables en mal estado',
      ],
      referenciasNormativas: [
        'Ley 16.744',
        'DS 594',
      ],
      fuentesApoyo: [
        'ACHS: Procedimiento programa orden y limpieza',
      ],
      evidenciaPath: null,
      fotoPersonalPath: null,
      fotoRegistroFirmadoPath: null,
      fecha: DateTime.now(),
      generadaDesdePrograma: true,
      programaMensualId:
          'PM-${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-obra-001-a',
      programaMensualNombre:
          'Programa mensual ${DateTime.now().month.toString().padLeft(2, '0')} - Pullmahue',
      estado: EstadoCharla.pendiente,
    ),
    CharlaSeguridad(
      id: 'CS-003',
      obraId: 'obra-002',
      obraNombre: 'Condominio Parque Sur',
      registradoPor: 'Andrea Pizarro',
      plantillaId: 'plantilla-senalizacion',
      categoria: 'Emergencia y circulación',
      supervisor: 'Andrea Pizarro',
      sector: 'Acceso subterráneo',
      tema: 'Ingreso controlado a zona técnica',
      objetivo:
          'Alinear al equipo sobre rutas autorizadas, bloqueo de accesos y puntos ciegos de maniobra.',
      acuerdos:
          'Realizar la charla al inicio del turno y dejar evidencia fotográfica del registro.',
      asistentes: [
        'Sebastián Morales',
        'Kevin Gutiérrez',
      ],
      riesgosClaves: [
        'Ingreso no autorizado',
        'Puntos ciegos en maniobra',
        'Confusión de rutas seguras',
      ],
      referenciasNormativas: [
        'Ley 16.744',
        'DS 594',
      ],
      fuentesApoyo: [
        'ACHS: Señales de seguridad',
      ],
      evidenciaPath: null,
      fotoPersonalPath: null,
      fotoRegistroFirmadoPath: null,
      fecha: DateTime.now().subtract(const Duration(minutes: 30)),
      estado: EstadoCharla.pendiente,
    ),
  ];

  List<CharlaSeguridad> get todas {
    final copia = List<CharlaSeguridad>.from(_charlas);
    copia.sort((a, b) => b.fecha.compareTo(a.fecha));
    return List.unmodifiable(copia);
  }

  List<CharlaSeguridad> obtenerPorObra(String obraId) {
    return todas.where((charla) => charla.obraId == obraId).toList();
  }

  List<CharlaSeguridad> obtenerPorObraYFecha(String obraId, DateTime fecha) {
    return obtenerPorObra(obraId).where((charla) {
      return charla.fecha.year == fecha.year &&
          charla.fecha.month == fecha.month &&
          charla.fecha.day == fecha.day;
    }).toList();
  }

  CharlaSeguridad? obtenerPrimeraPorObraYFecha(
    String obraId,
    DateTime fecha,
  ) {
    final charlas = obtenerPorObraYFecha(obraId, fecha);
    return charlas.isEmpty ? null : charlas.first;
  }

  int contarCharlasDelMes({
    required String obraId,
    required int mes,
    required int anio,
  }) {
    return _charlas.where((charla) {
      return charla.obraId == obraId &&
          charla.fecha.month == mes &&
          charla.fecha.year == anio;
    }).length;
  }

  bool cumpleMinimoMensual({
    required String obraId,
    required int mes,
    required int anio,
    int minimo = 20,
  }) {
    return contarCharlasDelMes(obraId: obraId, mes: mes, anio: anio) >= minimo;
  }

  int get total => _charlas.length;

  int get pendientes => _charlas
      .where((charla) => charla.estado == EstadoCharla.pendiente)
      .length;

  int get realizadas => _charlas
      .where((charla) => charla.estado == EstadoCharla.realizada)
      .length;

  int get conEvidencia =>
      _charlas.where((charla) => charla.tieneEvidenciaTerrenoCompleta).length;

  int get hoy {
    final ahora = DateTime.now();

    return _charlas.where((charla) {
      final fecha = charla.fecha;
      return fecha.year == ahora.year &&
          fecha.month == ahora.month &&
          fecha.day == ahora.day;
    }).length;
  }

  String generarNuevoId() {
    final siguiente = _obtenerCorrelativoMayor() + 1;
    return 'CS-${siguiente.toString().padLeft(3, '0')}-${sufijoUnico()}';
  }

  List<String> generarNuevosIds(int cantidad) {
    if (cantidad <= 0) {
      return const [];
    }

    var correlativo = _obtenerCorrelativoMayor();
    final ids = <String>[];
    for (var index = 0; index < cantidad; index++) {
      correlativo += 1;
      ids.add('CS-${correlativo.toString().padLeft(3, '0')}-${sufijoUnico()}');
    }
    return ids;
  }

  void agregarCharla(CharlaSeguridad charla) {
    _charlas.add(charla);
    notifyListeners();
    _publicar(charla);
  }

  void actualizarCharla(CharlaSeguridad charlaActualizada) {
    final index =
        _charlas.indexWhere((charla) => charla.id == charlaActualizada.id);
    if (index == -1) {
      return;
    }

    _charlas[index] = charlaActualizada;
    notifyListeners();
    _publicar(charlaActualizada);
  }

  void agregarCharlas(List<CharlaSeguridad> charlas) {
    if (charlas.isEmpty) {
      return;
    }

    _charlas.addAll(charlas);
    notifyListeners();
    charlas.forEach(_publicar);
  }

  void avanzarEstado(String charlaId) {
    for (final charla in _charlas) {
      if (charla.id == charlaId) {
        switch (charla.estado) {
          case EstadoCharla.pendiente:
            charla.estado = EstadoCharla.realizada;
            break;
          case EstadoCharla.realizada:
            charla.estado = EstadoCharla.cerrada;
            break;
          case EstadoCharla.cerrada:
            return;
        }

        notifyListeners();
        _publicar(charla);
        return;
      }
    }
  }

  /// Las charlas no se eliminan: se anulan con motivo y quedan en el historial.
  void anularCharla(
    String charlaId, {
    required String motivo,
    required String usuario,
  }) {
    for (final charla in _charlas) {
      if (charla.id == charlaId && !charla.anulada) {
        charla
          ..anuladaEn = DateTime.now()
          ..motivoAnulacion = motivo
          ..anuladaPor = usuario;
        notifyListeners();
        Sincronizador.instance.anular('prevencion', 'charlas', charla.id, motivo);
        return;
      }
    }
  }

  int _obtenerCorrelativoMayor() {
    var correlativoMayor = 0;

    for (final charla in _charlas) {
      final numero = correlativoDe(charla.id);
      if (numero != null && numero > correlativoMayor) {
        correlativoMayor = numero;
      }
    }

    return correlativoMayor;
  }
}
