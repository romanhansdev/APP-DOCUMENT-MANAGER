/// Períodos de pago de la producción.
enum PeriodoProduccion { semana, quincena, mes, todo }

extension PeriodoProduccionX on PeriodoProduccion {
  String get etiqueta => switch (this) {
        PeriodoProduccion.semana => 'Semana',
        PeriodoProduccion.quincena => 'Quincena',
        PeriodoProduccion.mes => 'Mes',
        PeriodoProduccion.todo => 'Todo',
      };

  /// Rango [desde, hasta) del período que contiene [dia]. null = sin límite.
  ({DateTime desde, DateTime hasta})? rango(DateTime dia) {
    final d = DateTime(dia.year, dia.month, dia.day);
    return switch (this) {
      PeriodoProduccion.semana => (
          desde: d.subtract(Duration(days: d.weekday - 1)),
          hasta: d
              .subtract(Duration(days: d.weekday - 1))
              .add(const Duration(days: 7))
        ),
      PeriodoProduccion.quincena => d.day <= 15
          ? (
              desde: DateTime(d.year, d.month, 1),
              hasta: DateTime(d.year, d.month, 16)
            )
          : (
              desde: DateTime(d.year, d.month, 16),
              hasta: DateTime(d.year, d.month + 1, 1)
            ),
      PeriodoProduccion.mes => (
          desde: DateTime(d.year, d.month, 1),
          hasta: DateTime(d.year, d.month + 1, 1)
        ),
      PeriodoProduccion.todo => null,
    };
  }

  /// Rango del período inmediatamente anterior.
  ({DateTime desde, DateTime hasta})? anterior(DateTime dia) {
    final r = rango(dia);
    if (r == null) return null;
    return rango(r.desde.subtract(const Duration(days: 1)));
  }

  String get nombreAnterior => switch (this) {
        PeriodoProduccion.semana => 'semana anterior',
        PeriodoProduccion.quincena => 'quincena anterior',
        PeriodoProduccion.mes => 'mes anterior',
        PeriodoProduccion.todo => '',
      };
}

bool enRango(DateTime f, ({DateTime desde, DateTime hasta})? r) =>
    r == null || (!f.isBefore(r.desde) && f.isBefore(r.hasta));

String fechaDma(DateTime f) =>
    '${f.day.toString().padLeft(2, '0')}-${f.month.toString().padLeft(2, '0')}-${f.year}';
