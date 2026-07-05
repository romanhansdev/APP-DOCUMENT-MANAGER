class HistorialBusquedasData {
  static final List<Map<String, dynamic>> _busquedas = [];

  static List<Map<String, dynamic>> obtenerBusquedas() {
    final copia = List<Map<String, dynamic>>.from(_busquedas);
    copia.sort((a, b) {
      final fechaA = a['fechaBusqueda'] as DateTime? ?? DateTime(1900);
      final fechaB = b['fechaBusqueda'] as DateTime? ?? DateTime(1900);
      return fechaB.compareTo(fechaA);
    });
    return copia;
  }

  static void registrarBusqueda({
    required String categoria,
    required String resumen,
    required int cantidadResultados,
    String? titulo,
    String? ruta,
    Object? argumentos,
    String? termino,
    String? rut,
    String? estado,
    DateTime? fechaDesde,
    DateTime? fechaHasta,
  }) {
    _busquedas.insert(0, {
      'categoria': categoria,
      'titulo': titulo?.trim(),
      'resumen': resumen,
      'cantidadResultados': cantidadResultados,
      'ruta': ruta,
      'argumentos': argumentos,
      'termino': termino?.trim(),
      'rut': rut?.trim(),
      'estado': estado?.trim(),
      'fechaDesde': fechaDesde,
      'fechaHasta': fechaHasta,
      'fechaBusqueda': DateTime.now(),
    });

    if (_busquedas.length > 30) {
      _busquedas.removeRange(30, _busquedas.length);
    }
  }

  static void registrarTrabajadorConsultado({
    required String rut,
    required String nombreCompleto,
    required String estado,
    String? obra,
    String? origen,
  }) {
    _busquedas.removeWhere(
      (item) => item['categoria'] == 'Ultimo trabajador' && item['rut'] == rut,
    );

    _busquedas.insert(0, {
      'categoria': 'Ultimo trabajador',
      'titulo': nombreCompleto.trim(),
      'resumen': [
        'RUT: ${rut.trim()}',
        if ((obra ?? '').trim().isNotEmpty) 'Obra: ${obra!.trim()}',
        if ((origen ?? '').trim().isNotEmpty) 'Origen: ${origen!.trim()}',
      ].join(' · '),
      'cantidadResultados': 1,
      'ruta': '/trabajador_detalle',
      'argumentos': rut.trim(),
      'rut': rut.trim(),
      'estado': estado.trim(),
      'fechaBusqueda': DateTime.now(),
    });

    if (_busquedas.length > 30) {
      _busquedas.removeRange(30, _busquedas.length);
    }
  }

  static void limpiar() {
    _busquedas.clear();
  }
}
