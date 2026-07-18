import 'trabajadores_data.dart';

class ContratosData {
  // =========================================================
  // DATA INTERNA DE CONTRATOS
  // =========================================================
  static final List<Map<String, dynamic>> _contratos = _crearContratosSemilla();

  static List<Map<String, dynamic>> _crearContratosSemilla() {
    return TrabajadoresData.obtenerTrabajadores().map((trabajador) {
      final estado = (trabajador['estado'] ?? 'Vigente').toString();
      final fechaInicio = _toDateTime(trabajador['fecha_inicio']);
      final fechaTermino = _toDateTime(trabajador['fecha_termino']);
      final estadoManual = switch (estado) {
        'Por finiquitar' => 'Por finiquitar',
        'Finiquitado' => 'Finiquitado',
        _ => null,
      };

      return {
        'rutTrabajador': trabajador['rut'],
        'tipo': trabajador['tipo_contrato'],
        'empresa': trabajador['empresa'],
        'fechaInicio': fechaInicio,
        'fechaTermino': fechaTermino,
        'hito': trabajador['hito'],
        'finiquitoMotivo': trabajador['finiquito_motivo'],
        'fechaFiniquitoProgramada': _toDateTime(
          trabajador['finiquito_fecha_programada'],
        ),
        'fechaSolicitudFiniquito': _toDateTime(
          trabajador['finiquito_fecha_solicitud'],
        ),
        'archivoPath': null,
        'esAnexo': false,
        'estadoManual': estadoManual,
        'estado': estadoManual ?? estado,
      };
    }).toList();
  }

  // =========================================================
  // OBTENER CONTRATOS POR RUT
  // =========================================================
  // Mantiene la compatibilidad con el resto del sistema y garantiza
  // que el campo "estado" esté actualizado al momento de leer.
  static List<Map<String, dynamic>> obtenerContratosPorRut(String rut) {
    final list = _contratos.where((c) => c['rutTrabajador'] == rut).toList();

    for (final c in list) {
      c['estado'] = _resolverEstadoContrato(c);
    }

    return list;
  }

  // =========================================================
  // GUARDAR CONTRATO BASE
  // =========================================================
  static void guardarContratoBase({
    required String rut,
    required String tipo,
    required DateTime fechaInicio,
    DateTime? fechaTermino,
    String? archivoPath,
    String? estadoManual,
  }) {
    _contratos.add({
      'rutTrabajador': rut,
      'tipo': tipo,
      'fechaInicio': fechaInicio,
      'fechaTermino': fechaTermino,
      'archivoPath': archivoPath,
      'esAnexo': false,
      'estadoManual': estadoManual,
      'estado':
          estadoManual ?? _calcularEstadoContrato(fechaInicio, fechaTermino),
    });
  }

  // =========================================================
  // AGREGAR CONTRATO MANUAL
  // =========================================================
  static void agregarContrato({
    required String rut,
    required String tipo,
    required String empresa,
    required DateTime? fechaInicio,
    DateTime? fechaTermino,
    String? hito,
    String? archivoPath,
    String? estadoManual,
  }) {
    _contratos.add({
      'rutTrabajador': rut,
      'tipo': tipo,
      'empresa': empresa,
      'fechaInicio': fechaInicio,
      'fechaTermino': fechaTermino,
      'hito': hito,
      'archivoPath': archivoPath,
      'esAnexo': false,
      'estadoManual': estadoManual,
      'estado':
          estadoManual ?? _calcularEstadoContrato(fechaInicio, fechaTermino),
    });
  }

  // =========================================================
  // AGREGAR ANEXO
  // =========================================================
  static void agregarAnexo({
    required String rut,
    required DateTime fechaInicio,
    required DateTime fechaTermino,
    String? archivoPath,
    String? estadoManual,
  }) {
    _contratos.add({
      'rutTrabajador': rut,
      'tipo': 'Anexo',
      'fechaInicio': fechaInicio,
      'fechaTermino': fechaTermino,
      'archivoPath': archivoPath,
      'esAnexo': true,
      'estadoManual': estadoManual,
      'estado':
          estadoManual ?? _calcularEstadoContrato(fechaInicio, fechaTermino),
    });
  }

  // =========================================================
  // OBTENER CONTRATO BASE VIGENTE
  // =========================================================
  // Devuelve el contrato base vigente si existe.
  static Map<String, dynamic>? obtenerContratoBaseActivo(String rut) {
    try {
      final list = obtenerContratosPorRut(rut)
          .where((c) => c['esAnexo'] == false)
          .toList();

      return list.firstWhere((c) => c['estado'] == 'Vigente');
    } catch (_) {
      return null;
    }
  }

  // =========================================================
  // OBTENER CONTRATO BASE "PREFERIDO"
  // =========================================================
  // Si hay vigente, devuelve ese.
  // Si no hay vigente, devuelve el contrato base más reciente (por fechaInicio).
  static Map<String, dynamic>? obtenerContratoBasePreferido(String rut) {
    final vigente = obtenerContratoBaseActivo(rut);
    if (vigente != null) return vigente;

    final bases = obtenerContratosPorRut(rut)
        .where((c) => c['esAnexo'] == false)
        .toList();

    if (bases.isEmpty) return null;

    bases.sort((a, b) {
      final fa = _toDateTime(a['fechaInicio']) ?? DateTime(1900);
      final fb = _toDateTime(b['fechaInicio']) ?? DateTime(1900);
      return fb.compareTo(fa);
    });

    return bases.first;
  }

  // =========================================================
  // ALIAS PARA COMPATIBILIDAD
  // =========================================================
  // Usado por pantallas existentes como TrabajadorDetallePage
  static Map<String, dynamic>? obtenerContratoBaseVigente(String rut) {
    return obtenerContratoBaseActivo(rut);
  }

  static String obtenerEstadoLaboral(
    String rut, {
    Map<String, dynamic>? trabajador,
  }) {
    final contrato = obtenerContratoBasePreferido(rut);
    final estadoContrato = contrato?['estado']?.toString().trim();
    if (estadoContrato != null && estadoContrato.isNotEmpty) {
      return estadoContrato;
    }

    final estadoTrabajador = trabajador?['estado']?.toString().trim();
    if (estadoTrabajador != null && estadoTrabajador.isNotEmpty) {
      return estadoTrabajador;
    }

    return 'Sin contrato';
  }

  static String obtenerEstadoOperacional(
    String rut, {
    Map<String, dynamic>? trabajador,
  }) {
    final contrato = obtenerContratoBasePreferido(rut);
    final estadoManual = contrato?['estadoManual']?.toString().trim();
    if (estadoManual == 'Por finiquitar') {
      return 'Por finiquitar';
    }

    final estadoTrabajador = trabajador?['estado']?.toString().trim();
    if (estadoTrabajador == 'Por finiquitar') {
      return 'Por finiquitar';
    }

    return obtenerEstadoLaboral(rut, trabajador: trabajador);
  }

  static String obtenerDecisionRrhh(
    String rut, {
    Map<String, dynamic>? trabajador,
  }) {
    final estado = obtenerEstadoOperacional(rut, trabajador: trabajador);
    if (estado == 'Vencido') {
      return 'Por renovar';
    }
    return estado;
  }

  static String obtenerMotivoFiniquito(String rut) {
    final contrato = obtenerContratoBasePreferido(rut);
    return (contrato?['finiquitoMotivo'] ?? '').toString().trim();
  }

  static DateTime? obtenerFechaFiniquitoProgramada(String rut) {
    final contrato = obtenerContratoBasePreferido(rut);
    return _toDateTime(contrato?['fechaFiniquitoProgramada']);
  }

  static DateTime? obtenerFechaSolicitudFiniquito(String rut) {
    final contrato = obtenerContratoBasePreferido(rut);
    return _toDateTime(contrato?['fechaSolicitudFiniquito']);
  }

  // =========================================================
  // VERIFICAR SI EXISTE CONTRATO BASE
  // =========================================================
  static bool tieneContratoBase(String rut) {
    return _contratos.any(
      (c) => c['rutTrabajador'] == rut && c['esAnexo'] == false,
    );
  }

  // =========================================================
  // ACTUALIZAR ARCHIVO ASOCIADO A UN CONTRATO
  // =========================================================
  // Persiste el archivoPath dentro del Map y queda disponible para abrir el PDF.
  // El "match" se hace por referencia si viene desde obtenerContratosPorRut,
  // pero igualmente dejamos la lógica defensiva por rut + tipo + fechas.
  static void actualizarArchivoContrato({
    required Map<String, dynamic> contrato,
    required String archivoPath,
  }) {
    contrato['archivoPath'] = archivoPath;
  }

  static void sincronizarContratoBaseTrabajador({
    required String rut,
    String? empresa,
    String? tipo,
    DateTime? fechaInicio,
    DateTime? fechaTermino,
    String? hito,
  }) {
    final contrato = obtenerContratoBasePreferido(rut);
    if (contrato == null) {
      return;
    }

    if (empresa != null) {
      contrato['empresa'] = empresa;
    }
    if (tipo != null) {
      contrato['tipo'] = tipo;
    }
    if (fechaInicio != null) {
      contrato['fechaInicio'] = fechaInicio;
    }
    contrato['fechaTermino'] = fechaTermino;
    if (hito != null) {
      contrato['hito'] = hito;
    }

    if (contrato['estadoManual'] == null ||
        contrato['estadoManual'].toString().trim().isEmpty) {
      contrato['estado'] = _calcularEstadoContrato(
        _toDateTime(contrato['fechaInicio']),
        _toDateTime(contrato['fechaTermino']),
      );
    } else {
      contrato['estado'] = contrato['estadoManual'];
    }
  }

  static bool marcarPorFiniquitar(String rut) {
    final contrato = obtenerContratoBasePreferido(rut);
    if (contrato == null) {
      return false;
    }
    contrato['estadoManual'] = 'Por finiquitar';
    contrato['estado'] = 'Por finiquitar';
    return true;
  }

  static bool solicitarFiniquito({
    required String rut,
    required String motivo,
    required DateTime fechaFiniquito,
  }) {
    final contrato = obtenerContratoBasePreferido(rut);
    if (contrato == null) {
      return false;
    }

    contrato['finiquitoMotivo'] = motivo.trim();
    contrato['fechaFiniquitoProgramada'] = DateTime(
      fechaFiniquito.year,
      fechaFiniquito.month,
      fechaFiniquito.day,
    );
    contrato['fechaSolicitudFiniquito'] = DateTime.now();
    contrato['estadoManual'] = 'Finiquito en proceso';
    contrato['estado'] = _resolverEstadoContrato(contrato);
    return true;
  }

  static bool marcarFiniquitado(String rut) {
    final contrato = obtenerContratoBasePreferido(rut);
    if (contrato == null) {
      return false;
    }

    contrato['estadoManual'] = 'Finiquitado';
    contrato['estado'] = 'Finiquitado';
    contrato['fechaFiniquitoProgramada'] ??= DateTime.now();
    return true;
  }

  // =========================================================
  // CALCULAR ESTADO DEL CONTRATO
  // =========================================================
  static String _calcularEstadoContrato(
    DateTime? inicio,
    DateTime? termino,
  ) {
    if (inicio == null) return 'Inactivo';
    if (termino == null) return 'Vigente';

    final hoy = DateTime.now();
    return termino.isBefore(hoy) ? 'Vencido' : 'Vigente';
  }

  static String _resolverEstadoContrato(Map<String, dynamic> contrato) {
    final fechaFiniquito = _toDateTime(contrato['fechaFiniquitoProgramada']);
    if (fechaFiniquito != null) {
      final hoy = _soloFecha(DateTime.now());
      final programada = _soloFecha(fechaFiniquito);
      return programada.isAfter(hoy) ? 'Finiquito en proceso' : 'Finiquitado';
    }

    final estadoManual = contrato['estadoManual']?.toString().trim();
    if (estadoManual != null && estadoManual.isNotEmpty) {
      if (estadoManual == 'Por finiquitar') {
        return 'Finiquito en proceso';
      }
      return estadoManual;
    }

    final inicio = _toDateTime(contrato['fechaInicio']);
    final termino = _toDateTime(contrato['fechaTermino']);
    return _calcularEstadoContrato(inicio, termino);
  }

  // =========================================================
  // UTILIDAD: CONVERTIR VALORES A DATETIME
  // =========================================================
  static DateTime? _toDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  static DateTime _soloFecha(DateTime fecha) {
    return DateTime(fecha.year, fecha.month, fecha.day);
  }

  // =========================================================
  // LIMPIAR DATA (TESTING)
  // =========================================================
  static void limpiarContratos() {
    _contratos.clear();
  }
}
