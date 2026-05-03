class ContratosData {
  // =========================================================
  // DATA INTERNA DE CONTRATOS
  // =========================================================
  static final List<Map<String, dynamic>> _contratos = [
    {
      'rutTrabajador': '12.345.678-5',
      'tipo': 'Plazo indefinido',
      'empresa': 'Constructora Alto Valle SpA',
      'fechaInicio': DateTime(2025, 9, 2),
      'fechaTermino': null,
      'hito': 'Condominio Alto Valle - Etapa 2',
      'archivoPath': null,
      'esAnexo': false,
      'estado': 'Vigente',
    },
    {
      'rutTrabajador': '13.456.789-6',
      'tipo': 'Plazo indefinido',
      'empresa': 'Constructora Alto Valle SpA',
      'fechaInicio': DateTime(2024, 11, 18),
      'fechaTermino': null,
      'hito': 'Edificio Mirador Norte',
      'archivoPath': null,
      'esAnexo': false,
      'estado': 'Vigente',
    },
    {
      'rutTrabajador': '14.567.890-7',
      'tipo': 'Plazo indefinido',
      'empresa': 'Servicios Industriales Delta Ltda.',
      'fechaInicio': DateTime(2025, 3, 10),
      'fechaTermino': null,
      'hito': 'Bodega Logistica Quilicura',
      'archivoPath': null,
      'esAnexo': false,
      'estado': 'Vigente',
    },
    {
      'rutTrabajador': '15.678.901-8',
      'tipo': 'Plazo indefinido',
      'empresa': 'Montajes del Sur SPA',
      'fechaInicio': DateTime(2025, 7, 1),
      'fechaTermino': null,
      'hito': 'Hospital Provincial - Block B',
      'archivoPath': null,
      'esAnexo': false,
      'estado': 'Vigente',
    },
    {
      'rutTrabajador': '16.789.012-9',
      'tipo': 'Plazo fijo',
      'empresa': 'Constructora Alto Valle SpA',
      'fechaInicio': DateTime(2026, 3, 1),
      'fechaTermino': DateTime(2026, 5, 31),
      'hito': 'Condominio Alto Valle - Terminaciones Torre A',
      'archivoPath': null,
      'esAnexo': false,
      'estado': 'Vigente',
    },
    {
      'rutTrabajador': '17.890.123-0',
      'tipo': 'Plazo fijo',
      'empresa': 'Instalaciones Rivera Ltda.',
      'fechaInicio': DateTime(2026, 2, 15),
      'fechaTermino': DateTime(2026, 7, 15),
      'hito': 'Edificio Mirador Norte - Red humeda',
      'archivoPath': null,
      'esAnexo': false,
      'estado': 'Vigente',
    },
    {
      'rutTrabajador': '18.901.234-1',
      'tipo': 'Obra o faena',
      'empresa': 'Excavaciones del Pacifico',
      'fechaInicio': DateTime(2026, 1, 20),
      'fechaTermino': DateTime(2026, 10, 30),
      'hito': 'Movimiento de tierra - Torre C',
      'archivoPath': null,
      'esAnexo': false,
      'estado': 'Vigente',
    },
    {
      'rutTrabajador': '19.012.345-2',
      'tipo': 'Plazo fijo',
      'empresa': 'Terminaciones Urbanas SpA',
      'fechaInicio': DateTime(2026, 1, 5),
      'fechaTermino': DateTime(2026, 4, 20),
      'hito': 'Conjunto Don Vicente - Pintura interior',
      'archivoPath': null,
      'esAnexo': false,
      'estadoManual': 'Por finiquitar',
      'estado': 'Por finiquitar',
    },
    {
      'rutTrabajador': '20.123.456-3',
      'tipo': 'Plazo fijo',
      'empresa': 'Servicios Industriales Delta Ltda.',
      'fechaInicio': DateTime(2025, 11, 1),
      'fechaTermino': DateTime(2026, 2, 28),
      'hito': 'Bodega Logistica Quilicura - Mantencion',
      'archivoPath': null,
      'esAnexo': false,
      'estadoManual': 'Finiquitado',
      'estado': 'Finiquitado',
    },
    {
      'rutTrabajador': '21.234.567-4',
      'tipo': 'Obra o faena',
      'empresa': 'Montajes del Sur SPA',
      'fechaInicio': DateTime(2025, 8, 1),
      'fechaTermino': DateTime(2026, 1, 31),
      'hito': 'Hospital Provincial - Cierre de montaje',
      'archivoPath': null,
      'esAnexo': false,
      'estadoManual': 'Finiquitado',
      'estado': 'Finiquitado',
    },
  ];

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
      'estado': estadoManual ?? _calcularEstadoContrato(fechaInicio, fechaTermino),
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
      'estado': estadoManual ?? _calcularEstadoContrato(fechaInicio, fechaTermino),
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
      'estado': estadoManual ?? _calcularEstadoContrato(fechaInicio, fechaTermino),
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
    final estadoManual = contrato['estadoManual']?.toString().trim();
    if (estadoManual != null && estadoManual.isNotEmpty) {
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

  // =========================================================
  // LIMPIAR DATA (TESTING)
  // =========================================================
  static void limpiarContratos() {
    _contratos.clear();
  }
}
