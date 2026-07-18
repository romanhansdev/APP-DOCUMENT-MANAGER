import '../models/charla_seguridad_catalogo_model.dart';

class CharlasSeguridadCatalogoRepository {
  CharlasSeguridadCatalogoRepository._internal();

  static final CharlasSeguridadCatalogoRepository instance =
      CharlasSeguridadCatalogoRepository._internal();

  static const trabajosOperacionBase = [
    'Limpieza con solventes',
    'Aseo general',
    'Remates',
    'Carpintería',
    'Tabiquería',
    'Pintura',
    'Empastado',
    'Aplicación de yeso',
    'Traslado de materiales',
    'Instalaciones',
    'Excavación',
    'Trabajo en altura',
  ];

  static const recursosUtilizadosBase = [
    'Andamios',
    'Esmeril',
    'Taladro',
    'Espátulas',
    'Herramientas menores',
    'Escalas',
    'Extensiones eléctricas',
    'Arnés',
    'Compresor',
    'Equipo de pintura',
  ];

  static const riesgosInherentesBase = [
    'Golpe',
    'Atrapamiento',
    'Contacto eléctrico',
    'Caída a desnivel',
    'Caída al mismo nivel',
    'Proyección de partículas',
    'Ruidos',
    'Gases o vapores',
    'Sobreesfuerzo',
    'Exposición a químicos',
    'Incendio',
    'Corte',
  ];

  static const medidasPrevencionBase = [
    'Casco',
    'Arnés',
    'Extintor',
    'Cuerda de vida',
    'Tapones auditivos',
    'Mascarilla',
    'Señalización',
    'Guantes',
    'Lentes de seguridad',
    'Calzado de seguridad',
    'Bloqueo de energía',
    'Orden y limpieza',
  ];

  final List<PlantillaCharlaSeguridad> _plantillas = const [
    PlantillaCharlaSeguridad(
      id: 'plantilla-epp',
      categoria: 'Protección personal',
      tema: 'Uso correcto de EPP',
      contexto:
          'Ingreso a faena, tareas con riesgo de golpe, corte o proyección.',
      objetivo:
          'Reforzar el uso, ajuste, revisión y reposición de los elementos de protección personal antes de iniciar la jornada.',
      acuerdos:
          'Revisar casco, calzado, lentes, guantes y chaleco antes del turno; no iniciar faena si el EPP está dañado o no corresponde al riesgo.',
      riesgosClaves: [
        'Golpes por caída de objetos',
        'Cortes y atrapamientos menores',
        'Proyección de partículas',
        'Exposición a condiciones inseguras por uso incorrecto del EPP',
      ],
      referenciasNormativas: [
        'Ley 16.744 sobre accidentes del trabajo y enfermedades profesionales',
        'DS 40, art. 21: obligación de informar riesgos laborales',
        'DS 594: condiciones sanitarias y de seguridad en los lugares de trabajo',
      ],
      fuentes: [
        FuenteReferenciaCharla(
          titulo: 'Uso de Elementos de Protección Personal',
          entidad: 'ACHS',
          url:
              'https://www.achs.cl/empresas/fichas/detalle/trabajadores/uso-de-elementos-de-proteccion-personal',
        ),
        FuenteReferenciaCharla(
          titulo: 'Procedimiento para equipos de protección personal',
          entidad: 'ACHS',
          url:
              'https://www.achs.cl/empresas/fichas/detalle/procedimientos-de-prevencion/procedimiento-para-equipos-de-proteccion-personal',
        ),
      ],
    ),
    PlantillaCharlaSeguridad(
      id: 'plantilla-orden-limpieza',
      categoria: 'Condiciones de la faena',
      tema: 'Orden, limpieza y control de rutas peatonales',
      contexto:
          'Frentes con tránsito mixto, acopio de materiales o uso de extensiones.',
      objetivo:
          'Disminuir caídas al mismo nivel, golpes y focos de incendio manteniendo la faena despejada, señalizada y con retiro oportuno de residuos.',
      acuerdos:
          'Mantener pasillos libres, acopios delimitados, extensiones elevadas o protegidas y retiro de residuos al cierre de cada turno.',
      riesgosClaves: [
        'Tropiezos y caídas al mismo nivel',
        'Golpes contra materiales mal almacenados',
        'Incendio por acumulación de residuos o combustibles',
      ],
      referenciasNormativas: [
        'DS 594: orden y limpieza permanente en los lugares de trabajo',
        'Ley 16.744 sobre prevención de riesgos',
      ],
      fuentes: [
        FuenteReferenciaCharla(
          titulo: 'Procedimiento programa orden y limpieza',
          entidad: 'ACHS',
          url:
              'https://www.achs.cl/empresas/fichas/detalle/procedimientos-de-prevencion/procedimiento-programa-orden-y-limpieza',
        ),
        FuenteReferenciaCharla(
          titulo: 'Orden y limpieza',
          entidad: 'ACHS',
          url:
              'https://www.achs.cl/empresas/fichas/detalle/trabajadores/orden-y-limpieza',
        ),
      ],
    ),
    PlantillaCharlaSeguridad(
      id: 'plantilla-altura',
      categoria: 'Trabajo crítico',
      tema: 'Trabajo en altura y prevención de caídas',
      contexto:
          'Escalas, andamios, vanos, losas, techumbres y bordes de shaft.',
      objetivo:
          'Alinear al equipo sobre protecciones colectivas, revisión de superficies de trabajo y uso correcto de sistemas anticaídas antes de subir.',
      acuerdos:
          'Inspeccionar andamios y escalas, verificar puntos de anclaje autorizados, usar arnés cuando corresponda y suspender faena si no existen protecciones.',
      riesgosClaves: [
        'Caída de distinto nivel',
        'Desplome o uso incorrecto de andamios y escalas',
        'Caída de herramientas u objetos a niveles inferiores',
      ],
      referenciasNormativas: [
        'Ley 16.744 sobre prevención de accidentes graves',
        'DS 40, art. 21: información de riesgos y métodos correctos de trabajo',
        'DS 594: control de condiciones peligrosas en la faena',
      ],
      fuentes: [
        FuenteReferenciaCharla(
          titulo: 'Trabajo en Altura',
          entidad: 'ACHS',
          url: 'https://www.achs.cl/empresas/prevencion/trabajo-en-altura',
        ),
      ],
    ),
    PlantillaCharlaSeguridad(
      id: 'plantilla-excavaciones',
      categoria: 'Movimiento de tierra',
      tema: 'Excavaciones y control del borde de zanja',
      contexto:
          'Zanjas, fundaciones, cámaras, bordes de excavación y tránsito cercano.',
      objetivo:
          'Prevenir derrumbes, caídas al interior de la excavación y atropellos por maniobras cercanas al reforzar distancias, señalización y accesos seguros.',
      acuerdos:
          'Mantener barreras perimetrales, definir distancia de acopio y maquinaria respecto al borde, usar accesos habilitados y prohibir permanencia bajo condición inestable.',
      riesgosClaves: [
        'Derrumbe o deslizamiento de terreno',
        'Caída a excavación',
        'Golpes o atropellos por maquinaria',
        'Ingreso no autorizado al frente',
      ],
      referenciasNormativas: [
        'Ley 16.744 sobre prevención de riesgos',
        'DS 594: eliminación o control de factores de peligro en la faena',
        'DS 40, art. 21: información previa de riesgos específicos',
      ],
      fuentes: [
        FuenteReferenciaCharla(
          titulo: 'Excavaciones',
          entidad: 'ACHS',
          url: 'https://www.achs.cl/empresas/prevencion/excavaciones',
        ),
      ],
    ),
    PlantillaCharlaSeguridad(
      id: 'plantilla-espacios-confinados',
      categoria: 'Trabajo crítico',
      tema: 'Ingreso a espacios confinados',
      contexto:
          'Cámaras, estanques, recintos subterráneos o espacios con ventilación limitada.',
      objetivo:
          'Asegurar que el equipo identifique permisos, ventilación, monitoreo y plan de rescate antes de cualquier ingreso a un espacio confinado.',
      acuerdos:
          'No ingresar sin autorización, medición atmosférica, vigía exterior, ventilación controlada y plan de rescate comunicado a todo el equipo.',
      riesgosClaves: [
        'Asfixia o intoxicación',
        'Atmósferas explosivas o inflamables',
        'Dificultad de rescate y evacuación',
      ],
      referenciasNormativas: [
        'Ley 16.744 sobre prevención de riesgos',
        'DS 40, art. 21: obligación de informar peligros y medidas preventivas',
        'DS 594: control de exposición y condiciones ambientales en el trabajo',
      ],
      fuentes: [
        FuenteReferenciaCharla(
          titulo: 'Espacios confinados',
          entidad: 'ACHS',
          url: 'https://www.achs.cl/empresas/prevencion/espacios-confinados',
        ),
      ],
    ),
    PlantillaCharlaSeguridad(
      id: 'plantilla-herramientas',
      categoria: 'Herramientas y equipos',
      tema: 'Manejo seguro de herramientas manuales',
      contexto:
          'Uso diario de martillos, esmeriles manuales, llaves, cortafríos y herramientas de mano.',
      objetivo:
          'Reforzar inspección, uso correcto y retiro inmediato de herramientas en mal estado para evitar golpes, cortes y proyección de partículas.',
      acuerdos:
          'Revisar mangos, cabezas, guardas y estado general antes de usar; no improvisar herramientas; almacenar y transportar en forma segura.',
      riesgosClaves: [
        'Golpes en manos y dedos',
        'Cortes o pinchazos',
        'Proyección de partículas',
        'Sobreesfuerzo por mala técnica',
      ],
      referenciasNormativas: [
        'Ley 16.744 sobre prevención de riesgos',
        'DS 40, art. 21: información oportuna sobre métodos correctos de trabajo',
      ],
      fuentes: [
        FuenteReferenciaCharla(
          titulo: 'Manejo de herramientas manuales',
          entidad: 'ACHS',
          url:
              'https://www.achs.cl/empresas/fichas/detalle/trabajadores/manejo-de-herramientas-manuales',
        ),
      ],
    ),
    PlantillaCharlaSeguridad(
      id: 'plantilla-senalizacion',
      categoria: 'Emergencia y circulación',
      tema: 'Señalización, vías de evacuación y zonas de seguridad',
      contexto:
          'Obras con cambios de circulación, sectores restringidos o rutas de evacuación temporales.',
      objetivo:
          'Asegurar que el personal reconozca la señalética crítica, las rutas de escape y las zonas seguras antes de iniciar labores o frente a cambios en la obra.',
      acuerdos:
          'Validar que la señalética esté visible, mantener despejadas las rutas de evacuación e informar inmediatamente cualquier bloqueo o falta de demarcación.',
      riesgosClaves: [
        'Desorientación frente a emergencias',
        'Ingreso a zonas peligrosas',
        'Demora en evacuación o rescate',
      ],
      referenciasNormativas: [
        'DS 594: señalización visible y permanente en zonas de peligro y evacuación',
        'Ley 16.744 sobre prevención y control de riesgos',
      ],
      fuentes: [
        FuenteReferenciaCharla(
          titulo: 'Señales de seguridad',
          entidad: 'ACHS',
          url:
              'https://www.achs.cl/empresas/fichas/detalle/procedimientos-de-prevencion/senales-de-seguridad',
        ),
      ],
    ),
    PlantillaCharlaSeguridad(
      id: 'plantilla-carga-manual',
      categoria: 'Ergonomía y manipulación',
      tema: 'Manejo manual de cargas',
      contexto:
          'Acopio, descarga, traslado de materiales y labores repetitivas de levantamiento.',
      objetivo:
          'Disminuir lesiones musculoesqueléticas mediante técnica correcta de levantamiento, evaluación de peso y apoyo mecánico cuando sea necesario.',
      acuerdos:
          'Evaluar peso y recorrido antes de levantar, usar ayuda entre dos personas o medios mecánicos si corresponde y evitar giros bruscos con carga.',
      riesgosClaves: [
        'Sobreesfuerzo lumbar',
        'Lesiones musculoesqueléticas',
        'Caída de materiales en traslado',
      ],
      referenciasNormativas: [
        'Ley 16.744 sobre enfermedades profesionales y prevención',
        'DS 40, art. 21: información sobre riesgos y medidas preventivas',
      ],
      fuentes: [
        FuenteReferenciaCharla(
          titulo:
              'Manejo o manipulación manual de carga: evaluación y control de riesgos',
          entidad: 'ACHS / Ministerio del Trabajo y Previsión Social',
          url:
              'https://www.achs.cl/empresas/fichas/detalle/trabajadores/manejo-o-manipulacion-manual-de-carga-evaluacion-y-control-de-riesgos',
        ),
      ],
    ),
  ];

  List<PlantillaCharlaSeguridad> get todas => List.unmodifiable(_plantillas);

  PlantillaCharlaSeguridad? obtenerPorId(String id) {
    for (final plantilla in _plantillas) {
      if (plantilla.id == id) {
        return plantilla;
      }
    }
    return null;
  }
}
