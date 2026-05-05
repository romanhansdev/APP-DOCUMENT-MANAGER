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
    String? termino,
    String? rut,
    String? estado,
    DateTime? fechaDesde,
    DateTime? fechaHasta,
  }) {
    _busquedas.insert(0, {
      'categoria': categoria,
      'resumen': resumen,
      'cantidadResultados': cantidadResultados,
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

  static void limpiar() {
    _busquedas.clear();
  }
}
