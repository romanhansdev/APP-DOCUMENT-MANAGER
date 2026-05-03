import 'package:flutter/foundation.dart';

import '../models/zona_restringida_model.dart';

class ZonasRestringidasRepository extends ChangeNotifier {
  ZonasRestringidasRepository._internal();

  static final ZonasRestringidasRepository instance =
      ZonasRestringidasRepository._internal();

  final List<ZonaRestringida> _zonas = [
    ZonaRestringida(
      id: 'ZR-001',
      obraId: 'obra-001',
      obraNombre: 'Edificio Vista Norte',
      registradoPor: 'Patricio Salinas',
      nombre: 'Borde de losa sin protección',
      ubicacion: 'Torre A - tercer nivel',
      motivo: 'Riesgo de caída de altura por falta de protección perimetral.',
      tipoRestriccion: TipoRestriccion.accesoTotal,
      responsable: 'Patricio Salinas',
      medidasControl:
          'Cerrar acceso, instalar barandas provisorias y señalética.',
      comentario:
          'Ingreso permitido solo a cuadrilla autorizada con línea de vida.',
      fechaRegistro: DateTime.now().subtract(const Duration(hours: 6)),
      vigenteHasta: DateTime.now().add(const Duration(days: 2)),
      estado: EstadoZona.activa,
    ),
    ZonaRestringida(
      id: 'ZR-002',
      obraId: 'obra-001',
      obraNombre: 'Edificio Vista Norte',
      registradoPor: 'Daniela Flores',
      nombre: 'Acopio de materiales pesados',
      ubicacion: 'Patio sur de maniobras',
      motivo: 'Movimiento de grúa y descarga de elementos estructurales.',
      tipoRestriccion: TipoRestriccion.accesoControlado,
      responsable: 'Daniela Flores',
      medidasControl:
          'Delimitar perímetro, controlar ingreso y uso obligatorio de casco.',
      comentario:
          'Se habilita acceso solo durante ventanas controladas por señalero.',
      fechaRegistro: DateTime.now().subtract(const Duration(days: 1, hours: 2)),
      vigenteHasta: DateTime.now().add(const Duration(days: 1)),
      estado: EstadoZona.enMonitoreo,
    ),
    ZonaRestringida(
      id: 'ZR-003',
      obraId: 'obra-002',
      obraNombre: 'Condominio Parque Sur',
      registradoPor: 'Andrea Pizarro',
      nombre: 'Tablero eléctrico intervenido',
      ubicacion: 'Subterráneo - sala técnica',
      motivo: 'Trabajos de mantenimiento eléctrico con energización parcial.',
      tipoRestriccion: TipoRestriccion.accesoParcial,
      responsable: 'Mauricio Rojas',
      medidasControl:
          'Bloqueo físico, aviso de mantención y revisión de supervisor.',
      comentario:
          'La restricción se levantará tras la verificación del electricista autorizado.',
      fechaRegistro: DateTime.now().subtract(const Duration(days: 2, hours: 4)),
      estado: EstadoZona.liberada,
    ),
  ];

  List<ZonaRestringida> get todas {
    final copia = List<ZonaRestringida>.from(_zonas);
    copia.sort((a, b) => b.fechaRegistro.compareTo(a.fechaRegistro));
    return List.unmodifiable(copia);
  }

  List<ZonaRestringida> obtenerPorObra(String obraId) {
    return todas.where((zona) => zona.obraId == obraId).toList();
  }

  int get total => _zonas.length;

  int get activas =>
      _zonas.where((zona) => zona.estado != EstadoZona.liberada).length;

  int get accesoTotal => _zonas
      .where((zona) => zona.tipoRestriccion == TipoRestriccion.accesoTotal)
      .length;

  int get liberadas =>
      _zonas.where((zona) => zona.estado == EstadoZona.liberada).length;

  String generarNuevoId() {
    var correlativoMayor = 0;

    for (final zona in _zonas) {
      final match = RegExp(r'(\d+)$').firstMatch(zona.id);
      if (match == null) {
        continue;
      }

      final numero = int.tryParse(match.group(1)!);
      if (numero != null && numero > correlativoMayor) {
        correlativoMayor = numero;
      }
    }

    final siguiente = correlativoMayor + 1;
    return 'ZR-${siguiente.toString().padLeft(3, '0')}';
  }

  void agregarZona(ZonaRestringida zona) {
    _zonas.add(zona);
    notifyListeners();
  }

  void avanzarEstado(String zonaId) {
    for (final zona in _zonas) {
      if (zona.id == zonaId) {
        switch (zona.estado) {
          case EstadoZona.activa:
            zona.estado = EstadoZona.enMonitoreo;
            break;
          case EstadoZona.enMonitoreo:
            zona.estado = EstadoZona.liberada;
            break;
          case EstadoZona.liberada:
            return;
        }

        notifyListeners();
        return;
      }
    }
  }

  void eliminarZona(String zonaId) {
    _zonas.removeWhere((zona) => zona.id == zonaId);
    notifyListeners();
  }
}
