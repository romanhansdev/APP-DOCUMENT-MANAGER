class DocumentosTrabajadorData {
  static final List<Map<String, dynamic>> _documentos = [
    {
      'rutTrabajador': '12.345.678-5',
      'tipoDocumento': 'Antecedente',
      'nombreArchivo': 'certificado_afp_maria_perez.pdf',
      'descripcion': 'Certificado AFP actualizado',
      'fechaCarga': DateTime(2026, 4, 5),
      'archivoPath': null,
    },
    {
      'rutTrabajador': '13.456.789-6',
      'tipoDocumento': 'Documento personal',
      'nombreArchivo': 'cedula_carlos_munoz.pdf',
      'descripcion': 'Copia de cedula por ambos lados',
      'fechaCarga': DateTime(2026, 3, 14),
      'archivoPath': null,
    },
    {
      'rutTrabajador': '14.567.890-7',
      'tipoDocumento': 'Antecedente',
      'nombreArchivo': 'certificado_antecedentes_daniela.pdf',
      'descripcion': 'Certificado de antecedentes vigente',
      'fechaCarga': DateTime(2026, 2, 28),
      'archivoPath': null,
    },
    {
      'rutTrabajador': '16.789.012-9',
      'tipoDocumento': 'Documento laboral',
      'nombreArchivo': 'anexo_turnos_camila.pdf',
      'descripcion': 'Documento interno de turnos y asistencia',
      'fechaCarga': DateTime(2026, 4, 10),
      'archivoPath': null,
    },
    {
      'rutTrabajador': '19.012.345-2',
      'tipoDocumento': 'Antecedente',
      'nombreArchivo': 'examen_preocupacional_paola.pdf',
      'descripcion': 'Examen preocupacional',
      'fechaCarga': DateTime(2026, 1, 4),
      'archivoPath': null,
    },
    {
      'rutTrabajador': '20.123.456-3',
      'tipoDocumento': 'Finiquito',
      'nombreArchivo': 'finiquito_luis_carrasco.pdf',
      'descripcion': 'Finiquito pendiente de firma fisica',
      'fechaCarga': DateTime(2026, 3, 2),
      'archivoPath': null,
    },
    {
      'rutTrabajador': '21.234.567-4',
      'tipoDocumento': 'Finiquito',
      'nombreArchivo': 'finiquito_nelson_pizarro.pdf',
      'descripcion': 'Finiquito cerrado',
      'fechaCarga': DateTime(2026, 2, 3),
      'archivoPath': null,
    },
  ];

  static List<Map<String, dynamic>> obtenerDocumentosPorRut(String rut) {
    final documentos = _documentos
        .where((doc) => doc['rutTrabajador'] == rut)
        .toList();

    documentos.sort((a, b) {
      final fa = a['fechaCarga'] as DateTime? ?? DateTime(1900);
      final fb = b['fechaCarga'] as DateTime? ?? DateTime(1900);
      return fb.compareTo(fa);
    });

    return documentos;
  }

  static List<Map<String, dynamic>> obtenerTodos() {
    return List<Map<String, dynamic>>.from(_documentos);
  }

  static void agregarDocumento({
    required String rutTrabajador,
    required String tipoDocumento,
    required String nombreArchivo,
    String? descripcion,
    String? archivoPath,
    DateTime? fechaCarga,
  }) {
    _documentos.add({
      'rutTrabajador': rutTrabajador,
      'tipoDocumento': tipoDocumento,
      'nombreArchivo': nombreArchivo,
      'descripcion': descripcion ?? '',
      'archivoPath': archivoPath,
      'fechaCarga': fechaCarga ?? DateTime.now(),
    });
  }
}
