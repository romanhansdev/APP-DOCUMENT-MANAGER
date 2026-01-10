import 'package:flutter/material.dart';

import '../data/trabajadores_data.dart';
import '../data/contratos_data.dart';
import '../services/contrato_pdf_service.dart';

class IngresarTrabajadorPage extends StatefulWidget {
  const IngresarTrabajadorPage({super.key});

  @override
  State<IngresarTrabajadorPage> createState() => _IngresarTrabajadorPageState();
}

class _IngresarTrabajadorPageState extends State<IngresarTrabajadorPage> {
  final nombresController = TextEditingController();
  final apellidosController = TextEditingController();
  final documentoController = TextEditingController();
  final nacionalidadController = TextEditingController();
  final empresaController = TextEditingController();

  final hitoController = TextEditingController();

  // Campos extra solo para Empresa mandante (para generar contrato)
  final trabajadorDireccionController = TextEditingController();
  final trabajadorComunaController = TextEditingController();
  final trabajadorRegionController = TextEditingController();
  final trabajadorProcedenciaController = TextEditingController();
  final trabajadorEmailController = TextEditingController();

  // =========================
  // PREVISIÓN DEL TRABAJADOR (NUEVO)
  // =========================
  final trabajadorAfpController = TextEditingController();
  final trabajadorSaludController = TextEditingController();

  // =========================
  // PENDIENTES EMPRESA MANDANTE (NUEVO)
  // =========================
  final empresaRutController = TextEditingController();
  final representanteLegalController = TextEditingController();
  final representanteRutController = TextEditingController();
  final empresaDireccionController = TextEditingController();
  final empresaComunaController = TextEditingController();
  final empresaEmailController = TextEditingController();

  final ciudadFirmaController = TextEditingController();
  final ciudadObraController = TextEditingController();
  final obraNombreController = TextEditingController();
  final obraUbicacionController = TextEditingController();
  final obraComunaController = TextEditingController();

  final cargoController = TextEditingController();
  final pagoDiaNumController = TextEditingController();
  final pagoDiaLetrasController = TextEditingController();
  final pagoTratoNumController = TextEditingController();
  final pagoTratoDetalleController = TextEditingController();

  final bonoController = TextEditingController();
  final incentivosController = TextEditingController();
  final premiosController = TextEditingController();
  final gratificacionController = TextEditingController();

  final diaPagoController = TextEditingController();
  final supleNumController = TextEditingController();
  final diaSupleController = TextEditingController();

  final jornadaMananaDesdeController = TextEditingController();
  final jornadaMananaHastaController = TextEditingController();
  final jornadaTardeDesdeController = TextEditingController();
  final jornadaTardeHastaController = TextEditingController();
  final diasSemanaController = TextEditingController();
  final colacionHorasController = TextEditingController();

  final asigColacionController = TextEditingController();
  final asigMovilizacionController = TextEditingController();
  final asigHerramientasController = TextEditingController();

  final ciudadJurisdiccionController = TextEditingController();

  String tipoEmpresa = 'Empresa mandante';
  String tipoContrato = 'Plazo fijo';

  DateTime? fechaInicio;
  DateTime? fechaTermino;

  bool get esMandante => tipoEmpresa == 'Empresa mandante';
  bool get esObraFaena => tipoContrato == 'Obra o faena';
  bool get esIndefinido => tipoContrato == 'Plazo indefinido';
  bool get esAnexo => tipoContrato == 'Anexo';

  bool get rutExiste =>
      TrabajadoresData.existeTrabajador(documentoController.text.trim());

  bool camposValidos() {
    final rut = documentoController.text.trim();
    if (rut.isEmpty || fechaInicio == null) return false;

    // Si NO existe el trabajador, exigimos datos base
    if (!rutExiste) {
      if (nombresController.text.trim().isEmpty ||
          apellidosController.text.trim().isEmpty ||
          nacionalidadController.text.trim().isEmpty ||
          empresaController.text.trim().isEmpty) {
        return false;
      }
    }

    if (!esIndefinido && !esAnexo && fechaTermino == null) return false;

    if (esObraFaena && hitoController.text.trim().isEmpty) return false;

    // Si es mandante, validamos los campos clave para generar contrato
    if (esMandante && !esAnexo) {
      if (ciudadFirmaController.text.trim().isEmpty ||
          trabajadorDireccionController.text.trim().isEmpty ||
          trabajadorComunaController.text.trim().isEmpty ||
          trabajadorRegionController.text.trim().isEmpty ||
          trabajadorEmailController.text.trim().isEmpty ||
          cargoController.text.trim().isEmpty ||
          ciudadObraController.text.trim().isEmpty ||
          obraNombreController.text.trim().isEmpty ||
          obraUbicacionController.text.trim().isEmpty ||
          obraComunaController.text.trim().isEmpty ||
          pagoDiaNumController.text.trim().isEmpty ||
          pagoDiaLetrasController.text.trim().isEmpty ||
          diaPagoController.text.trim().isEmpty ||
          diasSemanaController.text.trim().isEmpty ||
          colacionHorasController.text.trim().isEmpty ||
          jornadaMananaDesdeController.text.trim().isEmpty ||
          jornadaMananaHastaController.text.trim().isEmpty ||
          jornadaTardeDesdeController.text.trim().isEmpty ||
          jornadaTardeHastaController.text.trim().isEmpty ||
          ciudadJurisdiccionController.text.trim().isEmpty ||

          // =========================
          // PENDIENTES EMPRESA MANDANTE (VALIDACIÓN NUEVA)
          // =========================
          empresaRutController.text.trim().isEmpty ||
          representanteLegalController.text.trim().isEmpty ||
          representanteRutController.text.trim().isEmpty ||
          empresaDireccionController.text.trim().isEmpty ||
          empresaComunaController.text.trim().isEmpty ||
          empresaEmailController.text.trim().isEmpty ||

          // =========================
          // PREVISIÓN TRABAJADOR (VALIDACIÓN NUEVA)
          // =========================
          trabajadorAfpController.text.trim().isEmpty ||
          trabajadorSaludController.text.trim().isEmpty) {
        return false;
      }
    }

    // Si es anexo, la fecha término es obligatoria
    if (esAnexo && fechaTermino == null) return false;

    return true;
  }

  Future<void> seleccionarFecha(BuildContext context, bool inicio) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (picked != null) {
      setState(() {
        if (inicio) {
          fechaInicio = picked;
        } else {
          fechaTermino = picked;
        }
      });
    }
  }

  Future<void> guardarTrabajador() async {
    if (!camposValidos()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Debe completar los campos obligatorios'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final rut = documentoController.text.trim();

    // Anexo: requiere contrato base
    if (esAnexo) {
      final contratos = ContratosData.obtenerContratosPorRut(rut);
      final tieneContratoBase = contratos.any((c) => c['esAnexo'] == false);

      if (!tieneContratoBase) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('El anexo requiere un contrato base'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      ContratosData.agregarAnexo(
        rut: rut,
        fechaInicio: fechaInicio!,
        fechaTermino: fechaTermino!,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Anexo creado correctamente'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context);
      return;
    }

    // Crear o actualizar trabajador (evita duplicados)
    final trabajador = {
      'rut': rut,
      'nombres': nombresController.text.trim(),
      'apellidos': apellidosController.text.trim(),
      'nacionalidad': nacionalidadController.text.trim(),
      'empresa': empresaController.text.trim(),
      'tipo_empresa': tipoEmpresa,
      'tipo_contrato': tipoContrato,
      'hito': esObraFaena ? hitoController.text.trim() : null,
      'estado': 'Vigente',
      'fecha_inicio': fechaInicio!.toIso8601String(),
      'fecha_termino': (esIndefinido ? null : fechaTermino?.toIso8601String()),

      // Campos útiles para contrato mandante
      'direccion': trabajadorDireccionController.text.trim(),
      'comuna': trabajadorComunaController.text.trim(),
      'region': trabajadorRegionController.text.trim(),
      'procedencia': trabajadorProcedenciaController.text.trim(),
      'email': trabajadorEmailController.text.trim(),
      'cargo': cargoController.text.trim(),

      // =========================
      // PREVISIÓN TRABAJADOR (NUEVO)
      // =========================
      'afp': trabajadorAfpController.text.trim(),
      'salud': trabajadorSaludController.text.trim(),

      // (Opcional) guardar empresa mandante en el trabajador también
      'empresa_rut': empresaRutController.text.trim(),
      'rep_legal': representanteLegalController.text.trim(),
      'rep_rut': representanteRutController.text.trim(),
      'empresa_direccion': empresaDireccionController.text.trim(),
      'empresa_comuna': empresaComunaController.text.trim(),
      'empresa_email': empresaEmailController.text.trim(),
    };

    if (rutExiste) {
      TrabajadoresData.actualizarTrabajador(rut, trabajador);
    } else {
      TrabajadoresData.agregarTrabajador(trabajador);
    }

    // Contrato automático mandante: generar PDF y guardar como contrato base
    if (esMandante) {
      final now = DateTime.now();
      final dataContrato = <String, dynamic>{
        // Firma
        'ciudad_firma': ciudadFirmaController.text.trim(),
        'dia': now.day.toString(),
        'mes': _mesEnEspanol(now.month),
        'anio': now.year.toString(),

        // Empleador
        'empresa_nombre': empresaController.text.trim(),
        'empresa_rut': empresaRutController.text.trim(),
        'rep_nombre': representanteLegalController.text.trim(),
        'rep_rut': representanteRutController.text.trim(),
        'empresa_domicilio': empresaDireccionController.text.trim(),
        'empresa_comuna': empresaComunaController.text.trim(),
        'empresa_email': empresaEmailController.text.trim(),

        // Trabajador
        'trab_nombre':
            '${nombresController.text.trim()} ${apellidosController.text.trim()}',
        'trab_rut': rut,
        'trab_nacionalidad': nacionalidadController.text.trim(),
        'trab_domicilio': trabajadorDireccionController.text.trim(),
        'trab_comuna': trabajadorComunaController.text.trim(),
        'trab_region': trabajadorRegionController.text.trim(),
        'trab_procedencia': trabajadorProcedenciaController.text.trim(),
        'trab_email': trabajadorEmailController.text.trim(),

        // =========================
        // PREVISIÓN PARA PDF (NUEVO)
        // =========================
        'trab_afp': trabajadorAfpController.text.trim(),
        'trab_salud': trabajadorSaludController.text.trim(),

        // Trabajo / obra
        'cargo': cargoController.text.trim(),
        'ciudad_obra': ciudadObraController.text.trim(),
        'obra_nombre': obraNombreController.text.trim(),
        'obra_ubicacion': obraUbicacionController.text.trim(),
        'obra_comuna': obraComunaController.text.trim(),

        // Pagos
        'pago_dia_num': pagoDiaNumController.text.trim(),
        'pago_dia_letras': pagoDiaLetrasController.text.trim(),
        'pago_trato_num': pagoTratoNumController.text.trim(),
        'pago_trato_detalle': pagoTratoDetalleController.text.trim(),

        // Extras
        'bono': bonoController.text.trim(),
        'incentivos': incentivosController.text.trim(),
        'premios': premiosController.text.trim(),
        'gratificacion': gratificacionController.text.trim(),

        // Pago / suple
        'dia_pago': diaPagoController.text.trim(),
        'suple_num': supleNumController.text.trim(),
        'dia_suple': diaSupleController.text.trim(),

        // Jornada
        'jornada_manana': jornadaMananaDesdeController.text.trim(),
        'jornada_manana_hasta': jornadaMananaHastaController.text.trim(),
        'jornada_tarde': jornadaTardeDesdeController.text.trim(),
        'jornada_tarde_hasta': jornadaTardeHastaController.text.trim(),
        'dias_semana': diasSemanaController.text.trim(),
        'colacion_horas': colacionHorasController.text.trim(),

        // Asignaciones
        'asig_colacion': asigColacionController.text.trim(),
        'asig_movilizacion': asigMovilizacionController.text.trim(),
        'asig_herramientas': asigHerramientasController.text.trim(),

        // Duración / ingreso
        'duracion':
            _duracionContratoTexto(tipoContrato, fechaInicio, fechaTermino),
        'fecha_ingreso': fechaInicio!.toLocal().toString().split(' ')[0],

        // Jurisdicción
        'ciudad_jurisdiccion': ciudadJurisdiccionController.text.trim(),
      };

      try {
        // Genera el contrato PDF.
        // En Web: descarga automáticamente.
        // En móvil: guarda y abre el archivo desde el servicio.
        await ContratoPdfService.generarContratoConstruccionPdf(
          data: dataContrato,
        );

        // Se registra el contrato base en la data interna.
        // No se persiste un path local porque en Web no existe sistema de archivos.
        ContratosData.guardarContratoBase(
          rut: rut,
          tipo: tipoContrato,
          fechaInicio: fechaInicio!,
          fechaTermino: esIndefinido ? null : fechaTermino,
          archivoPath: null,
        );

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Trabajador y contrato generados correctamente'),
            backgroundColor: Colors.green,
          ),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('No se pudo generar el contrato: $e'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    } else {
      // Contratista / otra: contrato manual en data
      ContratosData.agregarContrato(
        rut: rut,
        tipo: tipoContrato,
        empresa: empresaController.text.trim(),
        fechaInicio: fechaInicio,
        fechaTermino: esIndefinido ? null : fechaTermino,
        hito: esObraFaena ? hitoController.text.trim() : null,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Trabajador creado correctamente'),
          backgroundColor: Colors.green,
        ),
      );
    }

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ingresar trabajador'),
        backgroundColor: Colors.deepPurple,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _input(nombresController, 'Nombres'),
            _input(apellidosController, 'Apellidos'),
            _input(documentoController, 'Número de Documento / RUT'),
            _input(nacionalidadController, 'Nacionalidad'),
            _input(empresaController, 'Empresa'),

            const SizedBox(height: 16),

            DropdownButtonFormField<String>(
              value: tipoEmpresa,
              decoration: const InputDecoration(labelText: 'Tipo de empresa'),
              items: const [
                DropdownMenuItem(
                  value: 'Empresa mandante',
                  child: Text('Empresa mandante'),
                ),
                DropdownMenuItem(
                  value: 'Contratista',
                  child: Text('Contratista'),
                ),
                DropdownMenuItem(
                  value: 'Otra',
                  child: Text('Otra'),
                ),
              ],
              onChanged: (v) => setState(() => tipoEmpresa = v!),
            ),

            const SizedBox(height: 16),

            DropdownButtonFormField<String>(
              value: tipoContrato,
              decoration: const InputDecoration(labelText: 'Tipo de contrato'),
              items: [
                const DropdownMenuItem(
                  value: 'Plazo fijo',
                  child: Text('Plazo fijo'),
                ),
                const DropdownMenuItem(
                  value: 'Plazo indefinido',
                  child: Text('Plazo indefinido'),
                ),
                const DropdownMenuItem(
                  value: 'Obra o faena',
                  child: Text('Obra o faena'),
                ),
                if (rutExiste)
                  const DropdownMenuItem(
                    value: 'Anexo',
                    child: Text('Anexo'),
                  ),
              ],
              onChanged: (v) => setState(() => tipoContrato = v!),
            ),

            if (esObraFaena) ...[
              const SizedBox(height: 12),
              _input(hitoController, 'Faena / ITO / Hito asociado'),
            ],

            const SizedBox(height: 16),

            ListTile(
              title: Text(
                fechaInicio == null
                    ? 'Fecha de inicio'
                    : 'Inicio: ${fechaInicio!.toLocal().toString().split(' ')[0]}',
              ),
              trailing: const Icon(Icons.calendar_today),
              onTap: () => seleccionarFecha(context, true),
            ),

            if (!esIndefinido && !esAnexo)
              ListTile(
                title: Text(
                  fechaTermino == null
                      ? 'Fecha de término'
                      : 'Término: ${fechaTermino!.toLocal().toString().split(' ')[0]}',
                ),
                trailing: const Icon(Icons.calendar_today),
                onTap: () => seleccionarFecha(context, false),
              ),

            if (esAnexo)
              ListTile(
                title: Text(
                  fechaTermino == null
                      ? 'Fecha de término (Anexo)'
                      : 'Término (Anexo): ${fechaTermino!.toLocal().toString().split(' ')[0]}',
                ),
                trailing: const Icon(Icons.calendar_today),
                onTap: () => seleccionarFecha(context, false),
              ),

            // Campos adicionales para mandante (solo si es mandante y no es anexo)
            if (esMandante && !esAnexo) ...[
              const SizedBox(height: 24),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Datos para generar contrato (Empresa mandante)',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 12),

              // =========================
              // PREVISIÓN TRABAJADOR (UI NUEVA)
              // =========================
              const SizedBox(height: 10),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Previsión del trabajador',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 8),
              _input(trabajadorAfpController, 'AFP'),
              _input(trabajadorSaludController, 'Sistema de salud (Fonasa / Isapre)'),

              const SizedBox(height: 16),

              // =========================
              // PENDIENTES EMPRESA MANDANTE (UI NUEVA)
              // =========================
              const SizedBox(height: 10),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Datos empresa mandante',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 8),
              _input(empresaRutController, 'RUT empresa'),
              _input(representanteLegalController, 'Representante legal'),
              _input(representanteRutController, 'RUT representante'),
              _input(empresaDireccionController, 'Dirección empresa'),
              _input(empresaComunaController, 'Comuna empresa'),
              _input(empresaEmailController, 'Correo empresa'),

              const SizedBox(height: 16),

              _input(ciudadFirmaController, 'Ciudad de firma'),
              _input(trabajadorDireccionController, 'Dirección trabajador'),
              _input(trabajadorComunaController, 'Comuna trabajador'),
              _input(trabajadorRegionController, 'Región trabajador'),
              _input(trabajadorProcedenciaController, 'Procedencia'),
              _input(trabajadorEmailController, 'Correo trabajador'),
              _input(cargoController, 'Cargo / oficio'),

              _input(ciudadObraController, 'Ciudad de la obra'),
              _input(obraNombreController, 'Nombre de la obra'),
              _input(obraUbicacionController, 'Ubicación de la obra'),
              _input(obraComunaController, 'Comuna o localidad de la obra'),

              _input(pagoDiaNumController, 'Pago por día (número)'),
              _input(pagoDiaLetrasController, 'Pago por día (en letras)'),
              _input(pagoTratoNumController, 'A trato (número, opcional)'),
              _input(pagoTratoDetalleController, 'A trato (detalle, opcional)'),

              _input(bonoController, 'Bono (opcional)'),
              _input(incentivosController, 'Incentivos (opcional)'),
              _input(premiosController, 'Premios (opcional)'),
              _input(gratificacionController, 'Gratificación (opcional)'),

              _input(diaPagoController, 'Día de pago remuneración'),
              _input(supleNumController, 'Suple/adelanto (opcional)'),
              _input(diaSupleController, 'Día suple (opcional)'),

              _input(jornadaMananaDesdeController, 'Jornada mañana desde'),
              _input(jornadaMananaHastaController, 'Jornada mañana hasta'),
              _input(jornadaTardeDesdeController, 'Jornada tarde desde'),
              _input(jornadaTardeHastaController, 'Jornada tarde hasta'),
              _input(diasSemanaController, 'Distribución días (ej: viernes)'),
              _input(colacionHorasController, 'Horas colación'),

              _input(asigColacionController, 'Asignación colación (opcional)'),
              _input(asigMovilizacionController, 'Asignación movilización (opcional)'),
              _input(asigHerramientasController, 'Asignación herramientas (opcional)'),

              _input(ciudadJurisdiccionController, 'Ciudad jurisdicción'),
            ],

            const SizedBox(height: 20),

            ElevatedButton.icon(
              onPressed: () {
                Navigator.pushNamed(
                  context,
                  '/contratos_trabajador',
                  arguments: documentoController.text.trim(),
                );
              },
              icon: const Icon(Icons.folder),
              label: const Text('Contrato / Anexos'),
            ),

            const SizedBox(height: 12),

            ElevatedButton.icon(
              onPressed: () {
                Navigator.pushNamed(
                  context,
                  '/documentos_trabajador',
                  arguments: documentoController.text.trim(),
                );
              },
              icon: const Icon(Icons.folder_open),
              label: const Text('Documentos del trabajador'),
            ),

            const SizedBox(height: 30),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: guardarTrabajador,
                child: const Text('Guardar trabajador'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _input(TextEditingController controller, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(labelText: label),
      ),
    );
  }

  static String _mesEnEspanol(int month) {
    const meses = [
      'enero',
      'febrero',
      'marzo',
      'abril',
      'mayo',
      'junio',
      'julio',
      'agosto',
      'septiembre',
      'octubre',
      'noviembre',
      'diciembre',
    ];
    if (month < 1 || month > 12) return '';
    return meses[month - 1];
  }

  static String _duracionContratoTexto(
    String tipoContrato,
    DateTime? inicio,
    DateTime? termino,
  ) {
    if (tipoContrato == 'Plazo indefinido') return 'Plazo indefinido';
    if (inicio == null) return '';
    if (termino == null) return tipoContrato;
    final i = inicio.toLocal().toString().split(' ')[0];
    final t = termino.toLocal().toString().split(' ')[0];
    return '$tipoContrato, desde $i hasta $t';
  }

  @override
  void dispose() {
    nombresController.dispose();
    apellidosController.dispose();
    documentoController.dispose();
    nacionalidadController.dispose();
    empresaController.dispose();
    hitoController.dispose();

    trabajadorDireccionController.dispose();
    trabajadorComunaController.dispose();
    trabajadorRegionController.dispose();
    trabajadorProcedenciaController.dispose();
    trabajadorEmailController.dispose();

    // PREVISIÓN (NUEVO)
    trabajadorAfpController.dispose();
    trabajadorSaludController.dispose();

    // NUEVOS
    empresaRutController.dispose();
    representanteLegalController.dispose();
    representanteRutController.dispose();
    empresaDireccionController.dispose();
    empresaComunaController.dispose();
    empresaEmailController.dispose();

    ciudadFirmaController.dispose();
    ciudadObraController.dispose();
    obraNombreController.dispose();
    obraUbicacionController.dispose();
    obraComunaController.dispose();

    cargoController.dispose();
    pagoDiaNumController.dispose();
    pagoDiaLetrasController.dispose();
    pagoTratoNumController.dispose();
    pagoTratoDetalleController.dispose();

    bonoController.dispose();
    incentivosController.dispose();
    premiosController.dispose();
    gratificacionController.dispose();

    diaPagoController.dispose();
    supleNumController.dispose();
    diaSupleController.dispose();

    jornadaMananaDesdeController.dispose();
    jornadaMananaHastaController.dispose();
    jornadaTardeDesdeController.dispose();
    jornadaTardeHastaController.dispose();
    diasSemanaController.dispose();
    colacionHorasController.dispose();

    asigColacionController.dispose();
    asigMovilizacionController.dispose();
    asigHerramientasController.dispose();

    ciudadJurisdiccionController.dispose();

    super.dispose();
  }
}
