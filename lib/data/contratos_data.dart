class ContratosData {
  // =========================================================
  // DATA INTERNA DE CONTRATOS
  // =========================================================
  static final List<Map<String, dynamic>> _contratos = [];

  // =========================================================
  // OBTENER CONTRATOS POR RUT
  // =========================================================
  static List<Map<String, dynamic>> obtenerContratosPorRut(String rut) {
    return _contratos
        .where((c) => c['rutTrabajador'] == rut)
        .toList();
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
  }) {
    _contratos.add({
      'rutTrabajador': rut,
      'tipo': tipo,
      'fechaInicio': fechaInicio,
      'fechaTermino': fechaTermino,
      'archivoPath': archivoPath,
      'esAnexo': false,
      'estado': _calcularEstadoContrato(fechaInicio, fechaTermino),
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
  }) {
    _contratos.add({
      'rutTrabajador': rut,
      'tipo': tipo,
      'empresa': empresa,
      'fechaInicio': fechaInicio,
      'fechaTermino': fechaTermino,
      'hito': hito,
      'archivoPath': null,
      'esAnexo': false,
      'estado': _calcularEstadoContrato(fechaInicio, fechaTermino),
    });
  }

  // =========================================================
  // AGREGAR ANEXO
  // =========================================================
  static void agregarAnexo({
    required String rut,
    required DateTime fechaInicio,
    required DateTime fechaTermino,
  }) {
    _contratos.add({
      'rutTrabajador': rut,
      'tipo': 'Anexo',
      'fechaInicio': fechaInicio,
      'fechaTermino': fechaTermino,
      'archivoPath': null,
      'esAnexo': true,
      'estado': _calcularEstadoContrato(fechaInicio, fechaTermino),
    });
  }

  // =========================================================
  // OBTENER CONTRATO BASE ACTIVO
  // =========================================================
  static Map<String, dynamic>? obtenerContratoBaseActivo(String rut) {
    try {
      return _contratos.firstWhere(
        (c) =>
            c['rutTrabajador'] == rut &&
            c['esAnexo'] == false &&
            c['estado'] == 'Vigente',
      );
    } catch (_) {
      return null;
    }
  }

  // =========================================================
  // ALIAS PARA COMPATIBILIDAD
  // =========================================================
  // Usado por pantallas existentes como TrabajadorDetallePage
  static Map<String, dynamic>? obtenerContratoBaseVigente(String rut) {
    return obtenerContratoBaseActivo(rut);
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

  // =========================================================
  // LIMPIAR DATA (TESTING)
  // =========================================================
  static void limpiarContratos() {
    _contratos.clear();
  }
}
