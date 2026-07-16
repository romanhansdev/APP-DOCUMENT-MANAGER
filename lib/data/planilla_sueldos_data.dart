import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'rrhh_obras_data.dart';
import 'trabajadores_data.dart';

enum FrecuenciaTarifaPlanilla {
  diaria,
  semanal,
}

extension FrecuenciaTarifaPlanillaX on FrecuenciaTarifaPlanilla {
  String get etiqueta {
    switch (this) {
      case FrecuenciaTarifaPlanilla.diaria:
        return 'Diaria';
      case FrecuenciaTarifaPlanilla.semanal:
        return 'Semanal';
    }
  }
}

enum OrigenTarifaPlanilla {
  fisica,
  digital,
}

extension OrigenTarifaPlanillaX on OrigenTarifaPlanilla {
  String get etiqueta {
    switch (this) {
      case OrigenTarifaPlanilla.fisica:
        return 'Fisica';
      case OrigenTarifaPlanilla.digital:
        return 'Digital';
    }
  }
}

enum EstadoAsistenciaPlanilla {
  pendiente,
  presente,
  medioDia,
  ausente,
  aPrestamo,
}

extension EstadoAsistenciaPlanillaX on EstadoAsistenciaPlanilla {
  String get etiqueta {
    switch (this) {
      case EstadoAsistenciaPlanilla.pendiente:
        return 'Pendiente';
      case EstadoAsistenciaPlanilla.presente:
        return 'Presente';
      case EstadoAsistenciaPlanilla.medioDia:
        return 'Medio dia';
      case EstadoAsistenciaPlanilla.ausente:
        return 'Ausente';
      case EstadoAsistenciaPlanilla.aPrestamo:
        return 'A prestamo';
    }
  }
}

class PrestamoTrabajadorPlanilla {
  const PrestamoTrabajadorPlanilla({
    required this.id,
    required this.rut,
    required this.nombreTrabajador,
    required this.cargo,
    required this.obraOrigen,
    required this.obraDestino,
    required this.fecha,
    required this.estadoDestino,
    required this.autorizadoPor,
    required this.fechaRegistro,
    this.observacion,
  });

  final String id;
  final String rut;
  final String nombreTrabajador;
  final String cargo;
  final String obraOrigen;
  final String obraDestino;
  final DateTime fecha;
  final EstadoAsistenciaPlanilla estadoDestino;
  final String autorizadoPor;
  final DateTime fechaRegistro;
  final String? observacion;

  int get dia => fecha.day;
}

enum EstadoSolicitudAsistenciaPlanilla {
  enAprobacion,
  aprobada,
  rechazada,
}

extension EstadoSolicitudAsistenciaPlanillaX
    on EstadoSolicitudAsistenciaPlanilla {
  String get etiqueta {
    switch (this) {
      case EstadoSolicitudAsistenciaPlanilla.enAprobacion:
        return 'En aprobacion';
      case EstadoSolicitudAsistenciaPlanilla.aprobada:
        return 'Aprobada';
      case EstadoSolicitudAsistenciaPlanilla.rechazada:
        return 'Rechazada';
    }
  }
}

class TarifaRespaldoPlanilla {
  const TarifaRespaldoPlanilla({
    required this.id,
    required this.referencia,
    required this.frecuencia,
    required this.origen,
    required this.fechaRegistro,
    this.monto,
    this.fotoBytes,
    this.fotoNombre,
  });

  final String id;
  final String referencia;
  final FrecuenciaTarifaPlanilla frecuencia;
  final OrigenTarifaPlanilla origen;
  final DateTime fechaRegistro;
  final double? monto;
  final Uint8List? fotoBytes;
  final String? fotoNombre;
}

class TarjaAsistenciaDiaria {
  const TarjaAsistenciaDiaria({
    required this.id,
    required this.obra,
    required this.fechaAsistencia,
    required this.fechaRegistro,
    this.observacion,
    this.fotoBytes,
    this.fotoNombre,
  });

  final String id;
  final String obra;
  final DateTime fechaAsistencia;
  final DateTime fechaRegistro;
  final String? observacion;
  final Uint8List? fotoBytes;
  final String? fotoNombre;
}

class FotoPersonalGrupal {
  const FotoPersonalGrupal({
    required this.id,
    required this.obra,
    required this.fechaAsistencia,
    required this.fechaRegistro,
    this.observacion,
    this.fotoBytes,
    this.fotoNombre,
  });

  final String id;
  final String obra;
  final DateTime fechaAsistencia;
  final DateTime fechaRegistro;
  final String? observacion;
  final Uint8List? fotoBytes;
  final String? fotoNombre;
}

class DetalleJornadaPlanilla {
  const DetalleJornadaPlanilla({
    this.horario = '',
    this.horasExtras = 0,
  });

  final String horario;
  final double horasExtras;

  DetalleJornadaPlanilla copyWith({
    String? horario,
    double? horasExtras,
  }) {
    return DetalleJornadaPlanilla(
      horario: horario ?? this.horario,
      horasExtras: horasExtras ?? this.horasExtras,
    );
  }
}

class SolicitudCambioAsistenciaPlanilla {
  const SolicitudCambioAsistenciaPlanilla({
    required this.id,
    required this.rut,
    required this.nombreTrabajador,
    required this.obra,
    required this.dia,
    required this.estadoActual,
    required this.estadoSolicitado,
    required this.justificacion,
    required this.fechaSolicitud,
    required this.estadoSolicitud,
  });

  final String id;
  final String rut;
  final String nombreTrabajador;
  final String obra;
  final int dia;
  final EstadoAsistenciaPlanilla estadoActual;
  final EstadoAsistenciaPlanilla estadoSolicitado;
  final String justificacion;
  final DateTime fechaSolicitud;
  final EstadoSolicitudAsistenciaPlanilla estadoSolicitud;

  SolicitudCambioAsistenciaPlanilla copyWith({
    EstadoSolicitudAsistenciaPlanilla? estadoSolicitud,
  }) {
    return SolicitudCambioAsistenciaPlanilla(
      id: id,
      rut: rut,
      nombreTrabajador: nombreTrabajador,
      obra: obra,
      dia: dia,
      estadoActual: estadoActual,
      estadoSolicitado: estadoSolicitado,
      justificacion: justificacion,
      fechaSolicitud: fechaSolicitud,
      estadoSolicitud: estadoSolicitud ?? this.estadoSolicitud,
    );
  }
}

class RegistroPlanillaTrabajador {
  const RegistroPlanillaTrabajador({
    required this.anio,
    required this.mes,
    required this.rut,
    required this.nombreCompleto,
    required this.cargo,
    required this.obra,
    required this.valorHora,
    required this.valorDia,
    required this.anticipo,
    this.asistenciaPorDia = const <int, EstadoAsistenciaPlanilla>{},
    this.marcacionPorDia = const <int, DateTime>{},
    this.detallePorDia = const <int, DetalleJornadaPlanilla>{},
  });

  final int anio;
  final int mes;
  final String rut;
  final String nombreCompleto;
  final String cargo;
  final String obra;
  final double valorHora;
  final double valorDia;
  final double anticipo;
  final Map<int, EstadoAsistenciaPlanilla> asistenciaPorDia;
  final Map<int, DateTime> marcacionPorDia;
  final Map<int, DetalleJornadaPlanilla> detallePorDia;

  RegistroPlanillaTrabajador copyWith({
    int? anio,
    int? mes,
    String? rut,
    String? nombreCompleto,
    String? cargo,
    String? obra,
    double? valorHora,
    double? valorDia,
    double? anticipo,
    Map<int, EstadoAsistenciaPlanilla>? asistenciaPorDia,
    Map<int, DateTime>? marcacionPorDia,
    Map<int, DetalleJornadaPlanilla>? detallePorDia,
  }) {
    return RegistroPlanillaTrabajador(
      anio: anio ?? this.anio,
      mes: mes ?? this.mes,
      rut: rut ?? this.rut,
      nombreCompleto: nombreCompleto ?? this.nombreCompleto,
      cargo: cargo ?? this.cargo,
      obra: obra ?? this.obra,
      valorHora: valorHora ?? this.valorHora,
      valorDia: valorDia ?? this.valorDia,
      anticipo: anticipo ?? this.anticipo,
      asistenciaPorDia: asistenciaPorDia ?? this.asistenciaPorDia,
      marcacionPorDia: marcacionPorDia ?? this.marcacionPorDia,
      detallePorDia: detallePorDia ?? this.detallePorDia,
    );
  }

  EstadoAsistenciaPlanilla estadoDia(int dia) {
    return asistenciaPorDia[dia] ?? EstadoAsistenciaPlanilla.pendiente;
  }

  bool estaPresente(int dia) {
    return estadoDia(dia) == EstadoAsistenciaPlanilla.presente;
  }

  bool esMedioDia(int dia) {
    return estadoDia(dia) == EstadoAsistenciaPlanilla.medioDia;
  }

  DateTime? fechaMarcacionDia(int dia) {
    return marcacionPorDia[dia];
  }

  DetalleJornadaPlanilla detalleDia(int dia) {
    return detallePorDia[dia] ?? const DetalleJornadaPlanilla();
  }

  bool esDiaExtraordinario(int dia) {
    final jornada = _valorJornada(estadoDia(dia));
    if (jornada == 0) {
      return false;
    }
    final weekday = DateTime(anio, mes, dia).weekday;
    return weekday == DateTime.saturday || weekday == DateTime.sunday;
  }

  double get totalDias => asistenciaPorDia.values.fold<double>(
        0,
        (total, estado) => total + _valorJornada(estado),
      );

  double get totalHorasExtras => detallePorDia.values.fold<double>(
        0,
        (total, item) => total + item.horasExtras,
      );

  int get totalDiasExtraordinarios =>
      asistenciaPorDia.keys.where((dia) => esDiaExtraordinario(dia)).length;

  double get totalBruto {
    final dias = {
      ...asistenciaPorDia.keys,
      ...detallePorDia.keys,
    }.toList()
      ..sort();

    return dias.fold<double>(
      0,
      (total, dia) => total + pagoBaseDia(dia) + pagoHorasExtrasDia(dia),
    );
  }

  double _valorJornada(EstadoAsistenciaPlanilla estado) {
    switch (estado) {
      case EstadoAsistenciaPlanilla.presente:
        return 1;
      case EstadoAsistenciaPlanilla.medioDia:
        return 0.5;
      case EstadoAsistenciaPlanilla.ausente:
      case EstadoAsistenciaPlanilla.pendiente:
      case EstadoAsistenciaPlanilla.aPrestamo:
        return 0;
    }
  }

  double pagoBaseDia(int dia) {
    final base = _valorJornada(estadoDia(dia)) * valorDia;
    if (base == 0) {
      return 0;
    }
    return esDiaExtraordinario(dia) ? base * 1.5 : base;
  }

  double pagoHorasExtrasDia(int dia) {
    final horasExtras = detalleDia(dia).horasExtras;
    if (horasExtras <= 0) {
      return 0;
    }
    return horasExtras * valorHora * 1.5;
  }

  double get descuentoAplicado => math.min(totalBruto, anticipo);

  double get saldoAnticipoPendiente => math.max(0, anticipo - totalBruto);

  double get totalPagar => math.max(0, totalBruto - anticipo);
}

class PlanillaSueldosRepository extends ChangeNotifier {
  PlanillaSueldosRepository._internal();

  static final PlanillaSueldosRepository instance =
      PlanillaSueldosRepository._internal();

  final Map<String, List<RegistroPlanillaTrabajador>> _planillasPorMes = {};
  final Map<String, List<TarifaRespaldoPlanilla>> _respaldosPorMes = {};
  final Map<String, List<TarjaAsistenciaDiaria>> _tarjasPorMes = {};
  final Map<String, List<FotoPersonalGrupal>> _fotosPersonalPorMes = {};
  final Map<String, List<PrestamoTrabajadorPlanilla>> _prestamosPorMes = {};
  final Map<String, List<SolicitudCambioAsistenciaPlanilla>>
      _solicitudesPorMes = {};
  String claveMes(DateTime fecha) {
    final mes = fecha.month.toString().padLeft(2, '0');
    return '${fecha.year}-$mes';
  }

  List<RegistroPlanillaTrabajador> obtenerPlanillaMes(DateTime fecha) {
    final key = claveMes(fecha);
    final registros =
        _planillasPorMes.putIfAbsent(key, () => _crearBaseMes(fecha));
    _sincronizarPlanillaMes(fecha, registros);
    return List.unmodifiable([
      ..._planillasPorMes[key]!,
      ..._crearRegistrosPrestamosMes(fecha),
    ]);
  }

  List<String> obtenerObrasDisponibles(DateTime fecha) {
    return List.unmodifiable(rrhhObras);
  }

  List<RegistroPlanillaTrabajador> obtenerPlanillaMesPorObra(
    DateTime fecha, {
    String? obra,
  }) {
    final planilla = obtenerPlanillaMes(fecha);
    if (obra == null || obra.trim().isEmpty) {
      return planilla;
    }
    return List.unmodifiable(
      planilla.where((item) => item.obra == obra).toList(),
    );
  }

  List<PrestamoTrabajadorPlanilla> obtenerPrestamosMes(
    DateTime fecha, {
    String? obraOrigen,
    String? obraDestino,
    int? dia,
  }) {
    final prestamos = _prestamosPorMes[claveMes(fecha)] ?? const [];
    final filtrados = prestamos.where((item) {
      final coincideOrigen = obraOrigen == null || obraOrigen.trim().isEmpty
          ? true
          : item.obraOrigen == obraOrigen;
      final coincideDestino = obraDestino == null || obraDestino.trim().isEmpty
          ? true
          : item.obraDestino == obraDestino;
      final coincideDia = dia == null ? true : item.dia == dia;
      return coincideOrigen && coincideDestino && coincideDia;
    }).toList()
      ..sort((a, b) => b.fechaRegistro.compareTo(a.fechaRegistro));
    return List.unmodifiable(filtrados);
  }

  PrestamoTrabajadorPlanilla? obtenerPrestamoTrabajador({
    required DateTime fecha,
    required String rut,
    int? dia,
  }) {
    final prestamos = _prestamosPorMes[claveMes(fecha)] ?? const [];
    for (final item in prestamos) {
      if (item.rut == rut && (dia == null || item.dia == dia)) {
        return item;
      }
    }
    return null;
  }

  List<TarifaRespaldoPlanilla> obtenerRespaldosMes(DateTime fecha) {
    final key = claveMes(fecha);
    return List.unmodifiable(_respaldosPorMes[key] ?? const []);
  }

  List<TarjaAsistenciaDiaria> obtenerTarjasAsistenciaDiaria(
    DateTime fecha, {
    String? obra,
    int? dia,
  }) {
    final key = claveMes(fecha);
    final tarjas = _tarjasPorMes[key] ?? const [];
    final filtradas = tarjas.where((item) {
      final coincideObra =
          obra == null || obra.trim().isEmpty ? true : item.obra == obra;
      final coincideDia = dia == null ? true : item.fechaAsistencia.day == dia;
      return coincideObra && coincideDia;
    }).toList()
      ..sort((a, b) {
        final fechaComparada = b.fechaAsistencia.compareTo(a.fechaAsistencia);
        if (fechaComparada != 0) {
          return fechaComparada;
        }
        return b.fechaRegistro.compareTo(a.fechaRegistro);
      });
    return List.unmodifiable(filtradas);
  }

  List<TarjaAsistenciaDiaria> obtenerTodasLasTarjas({
    String? obra,
  }) {
    final tarjas = _tarjasPorMes.values.expand((items) => items).where((item) {
      return obra == null || obra.trim().isEmpty ? true : item.obra == obra;
    }).toList()
      ..sort((a, b) {
        final fechaComparada = b.fechaAsistencia.compareTo(a.fechaAsistencia);
        if (fechaComparada != 0) {
          return fechaComparada;
        }
        return b.fechaRegistro.compareTo(a.fechaRegistro);
      });
    return List.unmodifiable(tarjas);
  }

  List<FotoPersonalGrupal> obtenerFotosPersonalGrupal(
    DateTime fecha, {
    String? obra,
    int? dia,
  }) {
    final key = claveMes(fecha);
    final fotos = _fotosPersonalPorMes[key] ?? const [];
    final filtradas = fotos.where((item) {
      final coincideObra =
          obra == null || obra.trim().isEmpty ? true : item.obra == obra;
      final coincideDia = dia == null ? true : item.fechaAsistencia.day == dia;
      return coincideObra && coincideDia;
    }).toList()
      ..sort((a, b) {
        final fechaComparada = b.fechaAsistencia.compareTo(a.fechaAsistencia);
        if (fechaComparada != 0) {
          return fechaComparada;
        }
        return b.fechaRegistro.compareTo(a.fechaRegistro);
      });
    return List.unmodifiable(filtradas);
  }

  List<SolicitudCambioAsistenciaPlanilla> obtenerSolicitudesTrabajador(
    DateTime fecha, {
    required String rut,
    bool soloPendientes = false,
  }) {
    final key = claveMes(fecha);
    final solicitudes = _solicitudesPorMes[key] ?? const [];
    return List.unmodifiable(
      solicitudes.where((item) {
        if (item.rut != rut) {
          return false;
        }
        if (!soloPendientes) {
          return true;
        }
        return item.estadoSolicitud ==
            EstadoSolicitudAsistenciaPlanilla.enAprobacion;
      }).toList(),
    );
  }

  SolicitudCambioAsistenciaPlanilla? obtenerSolicitudPendiente(
    DateTime fecha, {
    required String rut,
    required int dia,
  }) {
    final key = claveMes(fecha);
    final solicitudes = _solicitudesPorMes[key] ?? const [];
    for (final item in solicitudes) {
      if (item.rut == rut &&
          item.dia == dia &&
          item.estadoSolicitud ==
              EstadoSolicitudAsistenciaPlanilla.enAprobacion) {
        return item;
      }
    }
    return null;
  }

  void actualizarValoresTrabajador({
    required DateTime fecha,
    required String rut,
    required double valorHora,
    required double valorDia,
    required double anticipo,
  }) {
    final key = claveMes(fecha);
    final registros =
        _planillasPorMes.putIfAbsent(key, () => _crearBaseMes(fecha));

    for (var i = 0; i < registros.length; i++) {
      final item = registros[i];
      if (item.rut != rut) {
        continue;
      }
      registros[i] = item.copyWith(
        valorHora: valorHora,
        valorDia: valorDia,
        anticipo: anticipo,
      );
      notifyListeners();
      return;
    }
  }

  void toggleDiaTrabajado({
    required DateTime fecha,
    required String rut,
    required int dia,
  }) {
    final item = obtenerRegistroTrabajador(fecha: fecha, rut: rut);
    if (item == null) {
      return;
    }
    final proximoEstado = item.estaPresente(dia)
        ? EstadoAsistenciaPlanilla.pendiente
        : EstadoAsistenciaPlanilla.presente;
    definirAsistenciaDia(
      fecha: fecha,
      rut: rut,
      dia: dia,
      estado: proximoEstado,
    );
  }

  void definirAsistenciaDia({
    required DateTime fecha,
    required String rut,
    required int dia,
    required EstadoAsistenciaPlanilla estado,
  }) {
    final key = claveMes(fecha);
    final registros =
        _planillasPorMes.putIfAbsent(key, () => _crearBaseMes(fecha));

    for (var i = 0; i < registros.length; i++) {
      final item = registros[i];
      if (item.rut != rut) {
        continue;
      }

      final asistencia = Map<int, EstadoAsistenciaPlanilla>.from(
        item.asistenciaPorDia,
      );
      final marcaciones = Map<int, DateTime>.from(item.marcacionPorDia);
      if (estado == EstadoAsistenciaPlanilla.pendiente) {
        asistencia.remove(dia);
        marcaciones.remove(dia);
      } else {
        asistencia[dia] = estado;
        marcaciones[dia] = DateTime.now();
      }

      registros[i] = item.copyWith(
        asistenciaPorDia: asistencia,
        marcacionPorDia: marcaciones,
      );
      notifyListeners();
      return;
    }
  }

  int definirAsistenciaMasiva({
    required DateTime fecha,
    required List<String> ruts,
    required int dia,
    required EstadoAsistenciaPlanilla estado,
    bool soloPendientes = false,
  }) {
    final key = claveMes(fecha);
    final registros =
        _planillasPorMes.putIfAbsent(key, () => _crearBaseMes(fecha));
    final rutsSet = ruts.toSet();
    var actualizados = 0;

    for (var i = 0; i < registros.length; i++) {
      final item = registros[i];
      if (!rutsSet.contains(item.rut)) {
        continue;
      }
      if (soloPendientes &&
          item.estadoDia(dia) != EstadoAsistenciaPlanilla.pendiente) {
        continue;
      }

      final asistencia = Map<int, EstadoAsistenciaPlanilla>.from(
        item.asistenciaPorDia,
      );
      final marcaciones = Map<int, DateTime>.from(item.marcacionPorDia);
      if (estado == EstadoAsistenciaPlanilla.pendiente) {
        asistencia.remove(dia);
        marcaciones.remove(dia);
      } else {
        asistencia[dia] = estado;
        marcaciones[dia] = DateTime.now();
      }

      registros[i] = item.copyWith(
        asistenciaPorDia: asistencia,
        marcacionPorDia: marcaciones,
      );
      actualizados++;
    }

    if (actualizados > 0) {
      notifyListeners();
    }
    return actualizados;
  }

  bool registrarPrestamoTrabajador({
    required DateTime fecha,
    required String rut,
    required String obraDestino,
    required EstadoAsistenciaPlanilla estadoDestino,
    required String autorizadoPor,
    String? observacion,
  }) {
    if (estadoDestino != EstadoAsistenciaPlanilla.presente &&
        estadoDestino != EstadoAsistenciaPlanilla.medioDia) {
      return false;
    }

    final key = claveMes(fecha);
    final registros =
        _planillasPorMes.putIfAbsent(key, () => _crearBaseMes(fecha));
    final dia = fecha.day;

    for (var i = 0; i < registros.length; i++) {
      final item = registros[i];
      if (item.rut != rut) {
        continue;
      }
      if (item.obra == obraDestino) {
        return false;
      }

      final asistencia = Map<int, EstadoAsistenciaPlanilla>.from(
        item.asistenciaPorDia,
      );
      final marcaciones = Map<int, DateTime>.from(item.marcacionPorDia);
      asistencia[dia] = EstadoAsistenciaPlanilla.aPrestamo;
      marcaciones[dia] = DateTime.now();
      registros[i] = item.copyWith(
        asistenciaPorDia: asistencia,
        marcacionPorDia: marcaciones,
      );

      final prestamos = _prestamosPorMes.putIfAbsent(key, () => []);
      prestamos.removeWhere(
        (prestamo) => prestamo.rut == rut && prestamo.dia == dia,
      );
      prestamos.add(
        PrestamoTrabajadorPlanilla(
          id: 'prestamo-${DateTime.now().millisecondsSinceEpoch}',
          rut: item.rut,
          nombreTrabajador: item.nombreCompleto,
          cargo: item.cargo,
          obraOrigen: item.obra,
          obraDestino: obraDestino,
          fecha: DateTime(fecha.year, fecha.month, dia),
          estadoDestino: estadoDestino,
          autorizadoPor: autorizadoPor.trim(),
          fechaRegistro: DateTime.now(),
          observacion: observacion?.trim(),
        ),
      );

      notifyListeners();
      return true;
    }

    return false;
  }

  void actualizarDetalleJornada({
    required DateTime fecha,
    required String rut,
    required int dia,
    String? horario,
    double? horasExtras,
  }) {
    final key = claveMes(fecha);
    final registros =
        _planillasPorMes.putIfAbsent(key, () => _crearBaseMes(fecha));

    for (var i = 0; i < registros.length; i++) {
      final item = registros[i];
      if (item.rut != rut) {
        continue;
      }

      final detalles =
          Map<int, DetalleJornadaPlanilla>.from(item.detallePorDia);
      final actual = detalles[dia] ?? const DetalleJornadaPlanilla();
      detalles[dia] = actual.copyWith(
        horario: horario,
        horasExtras: horasExtras,
      );
      registros[i] = item.copyWith(detallePorDia: detalles);
      notifyListeners();
      return;
    }
  }

  RegistroPlanillaTrabajador? obtenerRegistroTrabajador({
    required DateTime fecha,
    required String rut,
  }) {
    final key = claveMes(fecha);
    final registros =
        _planillasPorMes.putIfAbsent(key, () => _crearBaseMes(fecha));
    for (final item in registros) {
      if (item.rut == rut) {
        return item;
      }
    }
    return null;
  }

  void agregarRespaldoTarifa({
    required DateTime fecha,
    required String referencia,
    required FrecuenciaTarifaPlanilla frecuencia,
    required OrigenTarifaPlanilla origen,
    double? monto,
    Uint8List? fotoBytes,
    String? fotoNombre,
  }) {
    final key = claveMes(fecha);
    final respaldo = TarifaRespaldoPlanilla(
      id: 'tarifa-${DateTime.now().millisecondsSinceEpoch}',
      referencia: referencia.trim(),
      frecuencia: frecuencia,
      origen: origen,
      fechaRegistro: DateTime.now(),
      monto: monto,
      fotoBytes: fotoBytes,
      fotoNombre: fotoNombre,
    );
    _respaldosPorMes.putIfAbsent(key, () => []);
    _respaldosPorMes[key]!.insert(0, respaldo);
    notifyListeners();
  }

  void agregarTarjaAsistenciaDiaria({
    required DateTime fecha,
    required String obra,
    String? observacion,
    Uint8List? fotoBytes,
    String? fotoNombre,
  }) {
    final key = claveMes(fecha);
    final tarja = TarjaAsistenciaDiaria(
      id: 'tarja-${DateTime.now().millisecondsSinceEpoch}',
      obra: obra.trim(),
      fechaAsistencia: fecha,
      fechaRegistro: DateTime.now(),
      observacion: observacion?.trim(),
      fotoBytes: fotoBytes,
      fotoNombre: fotoNombre,
    );
    _tarjasPorMes.putIfAbsent(key, () => []);
    _tarjasPorMes[key]!.insert(0, tarja);
    notifyListeners();
  }

  void agregarFotoPersonalGrupal({
    required DateTime fecha,
    required String obra,
    String? observacion,
    Uint8List? fotoBytes,
    String? fotoNombre,
  }) {
    final key = claveMes(fecha);
    final foto = FotoPersonalGrupal(
      id: 'foto-personal-${DateTime.now().millisecondsSinceEpoch}',
      obra: obra.trim(),
      fechaAsistencia: fecha,
      fechaRegistro: DateTime.now(),
      observacion: observacion?.trim(),
      fotoBytes: fotoBytes,
      fotoNombre: fotoNombre,
    );
    _fotosPersonalPorMes.putIfAbsent(key, () => []);
    _fotosPersonalPorMes[key]!.insert(0, foto);
    notifyListeners();
  }

  bool registrarSolicitudCambioAsistencia({
    required DateTime fecha,
    required String rut,
    required int dia,
    required EstadoAsistenciaPlanilla estadoSolicitado,
    required String justificacion,
  }) {
    final registro = obtenerRegistroTrabajador(fecha: fecha, rut: rut);
    if (registro == null) {
      return false;
    }
    final existente = obtenerSolicitudPendiente(
      fecha,
      rut: rut,
      dia: dia,
    );
    if (existente != null) {
      return false;
    }

    final key = claveMes(fecha);
    final solicitud = SolicitudCambioAsistenciaPlanilla(
      id: 'solicitud-${DateTime.now().millisecondsSinceEpoch}',
      rut: rut,
      nombreTrabajador: registro.nombreCompleto,
      obra: registro.obra,
      dia: dia,
      estadoActual: registro.estadoDia(dia),
      estadoSolicitado: estadoSolicitado,
      justificacion: justificacion.trim(),
      fechaSolicitud: DateTime.now(),
      estadoSolicitud: EstadoSolicitudAsistenciaPlanilla.enAprobacion,
    );
    _solicitudesPorMes.putIfAbsent(key, () => []);
    _solicitudesPorMes[key]!.insert(0, solicitud);
    notifyListeners();
    return true;
  }

  void aprobarSolicitudCambioAsistencia({
    required DateTime fecha,
    required String solicitudId,
  }) {
    final key = claveMes(fecha);
    final solicitudes = _solicitudesPorMes[key] ?? [];

    for (var i = 0; i < solicitudes.length; i++) {
      final item = solicitudes[i];
      if (item.id != solicitudId) {
        continue;
      }
      definirAsistenciaDia(
        fecha: fecha,
        rut: item.rut,
        dia: item.dia,
        estado: item.estadoSolicitado,
      );
      solicitudes[i] = item.copyWith(
        estadoSolicitud: EstadoSolicitudAsistenciaPlanilla.aprobada,
      );
      notifyListeners();
      return;
    }
  }

  void rechazarSolicitudCambioAsistencia({
    required DateTime fecha,
    required String solicitudId,
  }) {
    final key = claveMes(fecha);
    final solicitudes = _solicitudesPorMes[key] ?? [];

    for (var i = 0; i < solicitudes.length; i++) {
      final item = solicitudes[i];
      if (item.id != solicitudId) {
        continue;
      }
      solicitudes[i] = item.copyWith(
        estadoSolicitud: EstadoSolicitudAsistenciaPlanilla.rechazada,
      );
      notifyListeners();
      return;
    }
  }

  double totalPagarMes(DateTime fecha) {
    return obtenerPlanillaMes(fecha).fold<double>(
      0,
      (total, item) => total + item.totalPagar,
    );
  }

  double totalBrutoMes(DateTime fecha) {
    return obtenerPlanillaMes(fecha).fold<double>(
      0,
      (total, item) => total + item.totalBruto,
    );
  }

  double totalDescuentosMes(DateTime fecha) {
    return obtenerPlanillaMes(fecha).fold<double>(
      0,
      (total, item) => total + item.descuentoAplicado,
    );
  }

  double totalSaldoAnticipoMes(DateTime fecha) {
    return obtenerPlanillaMes(fecha).fold<double>(
      0,
      (total, item) => total + item.saldoAnticipoPendiente,
    );
  }

  double totalDiasTrabajadosMes(DateTime fecha) {
    return obtenerPlanillaMes(fecha).fold<double>(
      0,
      (total, item) => total + item.totalDias,
    );
  }

  List<RegistroPlanillaTrabajador> _crearBaseMes(DateTime fecha) {
    final trabajadores = TrabajadoresData.obtenerTrabajadores();

    return trabajadores.asMap().entries.map((entry) {
      final index = entry.key;
      final trabajador = entry.value;
      return _crearRegistroBase(fecha, trabajador, index);
    }).toList();
  }

  List<RegistroPlanillaTrabajador> _crearRegistrosPrestamosMes(
    DateTime fecha,
  ) {
    final prestamos = _prestamosPorMes[claveMes(fecha)] ?? const [];
    return prestamos.map((prestamo) {
      final dia = prestamo.dia;
      return RegistroPlanillaTrabajador(
        anio: fecha.year,
        mes: fecha.month,
        rut: prestamo.rut,
        nombreCompleto: prestamo.nombreTrabajador,
        cargo: prestamo.cargo,
        obra: prestamo.obraDestino,
        valorHora: _valorDiaSugerido(prestamo.cargo) / 8,
        valorDia: _valorDiaSugerido(prestamo.cargo),
        anticipo: 0,
        asistenciaPorDia: {
          dia: prestamo.estadoDestino,
        },
        marcacionPorDia: {
          dia: prestamo.fechaRegistro,
        },
        detallePorDia: {
          dia: DetalleJornadaPlanilla(
            horario: 'Prestamo desde ${prestamo.obraOrigen}',
          ),
        },
      );
    }).toList();
  }

  void _sincronizarPlanillaMes(
    DateTime fecha,
    List<RegistroPlanillaTrabajador> registros,
  ) {
    final trabajadores = TrabajadoresData.obtenerTrabajadores();
    final porRut = {
      for (final item in registros) item.rut: item,
    };
    final actualizados = <RegistroPlanillaTrabajador>[];
    var huboCambios = false;

    for (final entry in trabajadores.asMap().entries) {
      final base = _crearRegistroBase(fecha, entry.value, entry.key);
      final existente = porRut.remove(base.rut);

      if (existente == null) {
        actualizados.add(base);
        huboCambios = true;
        continue;
      }

      final necesitaActualizar =
          existente.nombreCompleto != base.nombreCompleto ||
              existente.cargo != base.cargo ||
              existente.obra != base.obra;

      actualizados.add(
        necesitaActualizar
            ? existente.copyWith(
                nombreCompleto: base.nombreCompleto,
                cargo: base.cargo,
                obra: base.obra,
              )
            : existente,
      );

      if (necesitaActualizar) {
        huboCambios = true;
      }
    }

    if (porRut.isNotEmpty) {
      huboCambios = true;
    }

    if (huboCambios) {
      _planillasPorMes[claveMes(fecha)] = actualizados;
    }
  }

  RegistroPlanillaTrabajador _crearRegistroBase(
    DateTime fecha,
    Map<String, dynamic> trabajador,
    int index,
  ) {
    final nombres = (trabajador['nombres'] ?? '').toString().trim();
    final apellidos = (trabajador['apellidos'] ?? '').toString().trim();
    final cargo = (trabajador['cargo'] ?? 'Sin cargo').toString();
    final obraAsignada = (trabajador['hito'] ?? '').toString().trim();
    final obra = obraAsignada.isNotEmpty
        ? obraAsignada
        : rrhhObras[index % rrhhObras.length];
    final valorDia = _valorDiaSugerido(cargo);

    return RegistroPlanillaTrabajador(
      anio: fecha.year,
      mes: fecha.month,
      rut: (trabajador['rut'] ?? '').toString(),
      nombreCompleto: '$nombres $apellidos'.trim(),
      cargo: cargo,
      obra: obra,
      valorHora: valorDia / 8,
      valorDia: valorDia,
      anticipo: 0,
    );
  }

  double _valorDiaSugerido(String cargo) {
    final cargoNormalizado = cargo.toLowerCase();
    if (cargoNormalizado.contains('capataz')) return 65000;
    if (cargoNormalizado.contains('prevencion')) return 70000;
    if (cargoNormalizado.contains('operador')) return 72000;
    if (cargoNormalizado.contains('maestro')) return 60000;
    if (cargoNormalizado.contains('soldador')) return 68000;
    if (cargoNormalizado.contains('gasfiter')) return 62000;
    if (cargoNormalizado.contains('bodeg')) return 50000;
    if (cargoNormalizado.contains('asistente')) return 48000;
    return 55000;
  }
}
