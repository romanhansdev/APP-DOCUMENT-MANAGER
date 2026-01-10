// lib/data/trabajadores_data.dart

class TrabajadoresData {
  static final List<Map<String, dynamic>> _trabajadores = [];

  // =========================
  // EXISTE TRABAJADOR
  // =========================
  static bool existeTrabajador(String rut) {
    return _trabajadores.any((t) => t['rut'] == rut);
  }

  // =========================
  // AGREGAR
  // =========================
  static void agregarTrabajador(Map<String, dynamic> trabajador) {
    _trabajadores.add(trabajador);
  }

  // =========================
  // OBTENER TODOS
  // =========================
  static List<Map<String, dynamic>> obtenerTrabajadores() {
    return _trabajadores;
  }

  // =========================
  // OBTENER POR RUT
  // =========================
  static Map<String, dynamic>? obtenerPorRut(String rut) {
    try {
      return _trabajadores.firstWhere((t) => t['rut'] == rut);
    } catch (_) {
      return null;
    }
  }

  // =========================
  // ACTUALIZAR
  // =========================
  static void actualizarTrabajador(String rut, Map<String, dynamic> datos) {
    final index = _trabajadores.indexWhere((t) => t['rut'] == rut);
    if (index != -1) {
      _trabajadores[index] = datos;
    }
  }

  // =========================
  // ELIMINAR
  // =========================
  static void eliminarTrabajador(String rut) {
    _trabajadores.removeWhere((t) => t['rut'] == rut);
  }

  // =========================
  // LIMPIAR (DEV/TEST)
  // =========================
  static void limpiar() {
    _trabajadores.clear();
  }
}
