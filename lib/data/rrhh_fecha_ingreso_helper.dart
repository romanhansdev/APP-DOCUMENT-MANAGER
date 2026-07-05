DateTime? resolverFechaIngresoTrabajador(
  Map<String, dynamic> trabajador, {
  Map<String, dynamic>? contratoBase,
}) {
  return _parseFechaFlexible(
        trabajador['fecha_inicio'],
      ) ??
      _parseFechaFlexible(
        contratoBase?['fechaInicio'],
      ) ??
      _parseFechaFlexible(
        trabajador['contrato']?['fechaInicio'],
      );
}

String formatearFechaIngresoTrabajador(
  Map<String, dynamic> trabajador, {
  Map<String, dynamic>? contratoBase,
}) {
  final fecha = resolverFechaIngresoTrabajador(
    trabajador,
    contratoBase: contratoBase,
  );
  if (fecha == null) {
    return '-';
  }
  return fecha.toIso8601String().substring(0, 10);
}

DateTime? parseFechaFlexible(dynamic value) {
  return _parseFechaFlexible(value);
}

DateTime? _parseFechaFlexible(dynamic value) {
  if (value == null) {
    return null;
  }
  if (value is DateTime) {
    return value;
  }
  if (value is String) {
    return DateTime.tryParse(value);
  }
  return null;
}
