// lib/data/trabajadores_data.dart

import 'rrhh_obras_data.dart';

class TrabajadoresData {
  static final List<Map<String, dynamic>> _trabajadores =
      _crearTrabajadoresSemilla();

  static List<Map<String, dynamic>> _crearTrabajadoresSemilla() {
    const nombresBase = [
      'Maria Jose',
      'Carlos Andres',
      'Daniela Paz',
      'Felipe Antonio',
      'Camila Fernanda',
      'Jorge Luis',
      'Ricardo Esteban',
      'Paola Andrea',
      'Luis Alberto',
      'Nelson Omar',
      'Andrea Belen',
      'Patricio Saul',
      'Fernanda Isabel',
      'Cristian Felipe',
      'Valentina Paz',
      'Hector Manuel',
      'Carolina Andrea',
      'Rodrigo Esteban',
      'Javiera Belen',
      'Mauricio Andres',
    ];
    const apellidosBaseA = [
      'Perez',
      'Munoz',
      'Contreras',
      'Araya',
      'Vega',
      'Salinas',
      'Navarro',
      'Sepulveda',
      'Carrasco',
      'Pizarro',
      'Torres',
      'Sanchez',
      'Diaz',
      'Rojas',
      'Mora',
      'Valdes',
      'Rivera',
      'Castro',
      'Silva',
      'Morales',
    ];
    const apellidosBaseB = [
      'Soto',
      'Rojas',
      'Silva',
      'Torres',
      'Morales',
      'Fuentes',
      'Diaz',
      'Castro',
      'Pena',
      'Reyes',
      'Flores',
      'Nuñez',
      'Gonzalez',
      'Orellana',
      'Aravena',
      'Maldonado',
      'Escobar',
      'Leiva',
      'Campos',
      'Vargas',
    ];
    const cargosBase = [
      'Asistente administrativa',
      'Capataz',
      'Prevencionista de apoyo',
      'Maestro primera',
      'Bodeguera',
      'Gasfiter',
      'Operador retroexcavadora',
      'Pintora',
      'Ayudante electrico',
      'Soldador',
      'Supervisor de obra',
      'Maestro yesero',
      'Jornal',
      'Ayudante de bodega',
      'Maestro carpintero',
      'Chofer de obra',
      'Control documental',
      'Alarife',
      'Encargada de aseo',
      'Maestro ceramista',
    ];
    const empresasPorObra = {
      'Pullmahue': 'Constructora Pullmahue SpA',
      'Obra Huechuraba': 'Constructora Huechuraba Norte SpA',
      'Obra Peñaflor': 'Constructora Penaflor Obras SpA',
    };
    const comunasPorObra = {
      'Pullmahue': 'Padre Hurtado',
      'Obra Huechuraba': 'Huechuraba',
      'Obra Peñaflor': 'Peñaflor',
    };
    const procedenciaPorObra = {
      'Pullmahue': 'Talagante',
      'Obra Huechuraba': 'Conchali',
      'Obra Peñaflor': 'Melipilla',
    };
    const dominiosPorObra = {
      'Pullmahue': 'pullmahue.cl',
      'Obra Huechuraba': 'huechurabaobras.cl',
      'Obra Peñaflor': 'penaflorobras.cl',
    };
    const afps = [
      'Habitat',
      'Cuprum',
      'Modelo',
      'Provida',
      'Capital',
      'PlanVital',
      'Uno',
    ];
    const sistemasSalud = [
      'Fonasa',
      'Isapre Colmena',
      'Isapre Banmedica',
      'Fonasa',
      'Fonasa',
      'Isapre Consalud',
    ];

    final trabajadores = <Map<String, dynamic>>[];
    var correlativo = 0;
    const cuposPorObra = {
      'Pullmahue': 3,
      'Obra Huechuraba': 3,
      'Obra Peñaflor': 3,
    };

    for (var obraIndex = 0; obraIndex < rrhhObras.length; obraIndex++) {
      final obra = rrhhObras[obraIndex];
      final totalObra = cuposPorObra[obra] ?? 3;
      for (var i = 0; i < totalObra; i++) {
        correlativo++;
        final nombre = nombresBase[(i + obraIndex * 2) % nombresBase.length];
        final apellidoUno = apellidosBaseA[i % apellidosBaseA.length];
        final apellidoDos =
            apellidosBaseB[(i + obraIndex * 5) % apellidosBaseB.length];
        final cargo = cargosBase[(i + obraIndex * 4) % cargosBase.length];
        final estado = _estadoSemilla(i);
        final fechaInicio = _fechaInicioSemilla(
          estado: estado,
          obraIndex: obraIndex,
          iteracion: i,
        );
        final tipoContrato = i % 3 == 0
            ? 'Plazo indefinido'
            : i % 3 == 1
                ? 'Obra o faena'
                : 'Plazo fijo';
        final fechaTermino = _fechaTerminoSemilla(
          estado: estado,
          tipoContrato: tipoContrato,
          fechaInicio: fechaInicio,
          iteracion: i,
        );
        final emailSlug =
            '${_slug(nombre)}.${_slug(apellidoUno)}.${obraIndex + 1}${(i + 1).toString().padLeft(2, '0')}';

        trabajadores.add({
          'rut': _rutSemilla(correlativo),
          'nombres': nombre,
          'apellidos': '$apellidoUno $apellidoDos',
          'nacionalidad': 'Chilena',
          'empresa': empresasPorObra[obra],
          'tipo_empresa': i % 5 == 0 ? 'Contratista' : 'Empresa mandante',
          'tipo_contrato': tipoContrato,
          'hito': obra,
          'estado': estado,
          'fecha_inicio': fechaInicio.toIso8601String(),
          'fecha_termino': fechaTermino?.toIso8601String(),
          'email': '$emailSlug@${dominiosPorObra[obra]}',
          'direccion': 'Camino Interior ${210 + correlativo}',
          'comuna': comunasPorObra[obra],
          'region': 'Metropolitana',
          'procedencia': procedenciaPorObra[obra],
          'afp': afps[(i + obraIndex) % afps.length],
          'salud': sistemasSalud[(i + obraIndex) % sistemasSalud.length],
          'cargo': cargo,
        });
      }
    }

    return trabajadores;
  }

  static String _estadoSemilla(int iteracion) {
    switch (iteracion % 10) {
      case 6:
        return 'Por finiquitar';
      case 7:
        return 'Finiquitado';
      case 8:
        return 'Vencido';
      default:
        return 'Vigente';
    }
  }

  static DateTime _fechaInicioSemilla({
    required String estado,
    required int obraIndex,
    required int iteracion,
  }) {
    switch (estado) {
      case 'Finiquitado':
        return DateTime(2025, obraIndex + 2, ((iteracion % 20) + 1));
      case 'Vencido':
        return DateTime(2025, obraIndex + 1, ((iteracion % 18) + 1));
      default:
        return DateTime(2026, obraIndex + 1, ((iteracion % 20) + 1));
    }
  }

  static DateTime? _fechaTerminoSemilla({
    required String estado,
    required String tipoContrato,
    required DateTime fechaInicio,
    required int iteracion,
  }) {
    if (tipoContrato == 'Plazo indefinido') {
      return estado == 'Finiquitado'
          ? DateTime(2026, 3, ((iteracion % 20) + 1))
          : estado == 'Vencido'
              ? DateTime(2026, 4, ((iteracion % 20) + 1))
              : null;
    }

    switch (estado) {
      case 'Por finiquitar':
        return fechaInicio.add(Duration(days: 35 + (iteracion % 20)));
      case 'Finiquitado':
        return DateTime(2026, 2 + (iteracion % 2), ((iteracion % 20) + 1));
      case 'Vencido':
        return DateTime(2026, 4, ((iteracion % 20) + 1));
      default:
        return fechaInicio.add(Duration(days: 150 + (iteracion * 4)));
    }
  }

  static String _rutSemilla(int correlativo) {
    final numero = 12000000 + (correlativo * 137);
    final dv = correlativo % 10;
    return '$numero-$dv';
  }

  static String _slug(String value) {
    return value.toLowerCase().replaceAll(' ', '');
  }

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

  static List<String> obtenerObrasDisponibles() {
    return List.unmodifiable(rrhhObras);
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

  static void actualizarEstadoTrabajador(
    String rut,
    String estado, {
    String? motivoFiniquito,
    DateTime? fechaFiniquitoProgramada,
    DateTime? fechaSolicitudFiniquito,
  }) {
    final index = _trabajadores.indexWhere((t) => t['rut'] == rut);
    if (index == -1) {
      return;
    }
    _trabajadores[index] = {
      ..._trabajadores[index],
      'estado': estado,
      if (motivoFiniquito != null) 'finiquito_motivo': motivoFiniquito,
      if (fechaFiniquitoProgramada != null)
        'finiquito_fecha_programada':
            fechaFiniquitoProgramada.toIso8601String(),
      if (fechaSolicitudFiniquito != null)
        'finiquito_fecha_solicitud':
            fechaSolicitudFiniquito.toIso8601String(),
    };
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
