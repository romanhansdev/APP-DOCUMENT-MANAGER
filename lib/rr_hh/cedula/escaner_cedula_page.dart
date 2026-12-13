import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../calidad/widgets/ui_calidad.dart';
import '../../core/marca/marca.dart';
import '../../data/trabajadores_data.dart';
import 'camara_cedula.dart';
import 'datos_cedula.dart';

enum PasoEscaneo { reverso, frente, revisar }

const _verde = Color(0xFF1E9E63);
const _fondoCamara = Color(0xFF0E1526);

/// Busca un trabajador de RR.HH. por RUN, sin importar puntos ni mayúsculas.
Map<String, dynamic>? trabajadorPorRun(String run) {
  final n = normalizarRut(run);
  if (n == null) return null;
  for (final t in TrabajadoresData.obtenerTrabajadores()) {
    if (normalizarRut((t['rut'] ?? '').toString()) == n) return t;
  }
  return null;
}

/// Escáner de cédula: reverso (lectura automática) → frente (foto) → revisión.
/// Devuelve un [ResultadoEscaneoCedula], o null si se sale para ingresar a mano.
class EscanerCedulaPage extends StatefulWidget {
  const EscanerCedulaPage(
      {super.key,
      this.usarCamara = true,
      this.pasoInicial = PasoEscaneo.reverso,
      this.inicial});

  /// false en pruebas y maquetas (sin cámara real).
  final bool usarCamara;
  final PasoEscaneo pasoInicial;
  final ResultadoEscaneoCedula? inicial;

  @override
  State<EscanerCedulaPage> createState() => _EscanerCedulaPageState();
}

class _EscanerCedulaPageState extends State<EscanerCedulaPage> {
  final _camara = GlobalKey<VistaCamaraCedulaState>();
  late PasoEscaneo _paso = widget.pasoInicial;
  DatosCedula? _datos;
  DatosCedula? _parcial;
  String? _reverso, _frente;
  bool _procesando = false;
  bool _linterna = false;
  int _coincidencias = 0;
  final _inicio = DateTime.now();

  @override
  void initState() {
    super.initState();
    final i = widget.inicial;
    if (i != null) {
      _datos = i.datos;
      _reverso = i.fotoReversoPath;
      _frente = i.fotoFrentePath;
    }
  }

  // ------------------------------------------------------------ lectura

  void _alReconocer(String texto) {
    if (_paso != PasoEscaneo.reverso || _procesando) return;
    final d = leerMrz(texto);
    if (d == null) return;
    final anterior = _parcial;
    final igual = anterior != null &&
        anterior.run == d.run &&
        anterior.apellidos == d.apellidos &&
        d.run.isNotEmpty;
    _coincidencias = igual ? _coincidencias + 1 : 0;
    setState(() => _parcial = d);
    // Con los controles cuadrados basta una lectura; si no, tres iguales seguidas.
    if (d.mrzVerificada || _coincidencias >= 2) _aceptarReverso(d);
  }

  Future<void> _aceptarReverso(DatosCedula d, {String? foto}) async {
    setState(() {
      _procesando = true;
      _datos = d;
    });
    _reverso = foto ?? await _camara.currentState?.tomarFoto();
    if (!mounted) return;
    setState(() {
      _procesando = false;
      _paso = PasoEscaneo.frente;
    });
  }

  Future<void> _fotoReversoManual() async {
    setState(() => _procesando = true);
    final ruta = await _camara.currentState?.tomarFoto();
    final texto = ruta == null ? '' : await reconocerTextoDeArchivo(ruta);
    final d = leerMrz(texto);
    if (!mounted) return;
    if (d != null) {
      setState(() => _procesando = false);
      await _aceptarReverso(d, foto: ruta);
      return;
    }
    setState(() {
      _procesando = false;
      _reverso = ruta;
      _paso = PasoEscaneo.frente;
    });
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text(
            'No se pudo leer el reverso. Seguimos con el frente y revisas los datos al final.')));
  }

  Future<void> _procesarFrente(String? ruta) async {
    if (ruta == null) return;
    setState(() => _procesando = true);
    final texto = await reconocerTextoDeArchivo(ruta);
    if (!mounted) return;
    setState(() {
      _frente = ruta;
      _datos = _datos == null
          ? leerFrente(texto)
          : completarConFrente(_datos!, texto);
      _procesando = false;
      _paso = PasoEscaneo.revisar;
    });
  }

  Future<void> _fotoFrente() async =>
      _procesarFrente(await _camara.currentState?.tomarFoto());

  Future<void> _galeriaFrente() async {
    final x = await ImagePicker()
        .pickImage(source: ImageSource.gallery, imageQuality: 90);
    await _procesarFrente(x?.path);
  }

  void _omitirFrente() => setState(() {
        _datos ??= const DatosCedula(
            avisos: ['No se leyó la cédula: completa los datos a mano']);
        _paso = PasoEscaneo.revisar;
      });

  void _repetir() => setState(() {
        _datos = null;
        _parcial = null;
        _reverso = null;
        _frente = null;
        _coincidencias = 0;
        _paso = PasoEscaneo.reverso;
      });

  void _usar(DatosCedula d) => Navigator.pop(
      context,
      ResultadoEscaneoCedula(
          datos: d, fotoFrentePath: _frente, fotoReversoPath: _reverso));

  // ------------------------------------------------------------ pantalla

  @override
  Widget build(BuildContext context) {
    final tamano = MediaQuery.sizeOf(context);
    final tablet = tamano.width >= 900 && tamano.width > tamano.height;
    final enCamara = _paso != PasoEscaneo.revisar;

    if (!enCamara) {
      final formulario = _RevisarCedula(
        inicial: _datos ?? const DatosCedula(),
        fotos: (frente: _frente != null, reverso: _reverso != null),
        alRepetir: _repetir,
        alUsar: _usar,
      );
      return Scaffold(
        backgroundColor: Marca.fondo,
        appBar: _barra('Datos de la cédula', oscura: false),
        body: tablet
            ? Center(
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: formulario))
            : formulario,
      );
    }

    final camara = Stack(fit: StackFit.expand, children: [
      VistaCamaraCedula(
        key: _camara,
        usarCamara: widget.usarCamara,
        leerEnVivo: _paso == PasoEscaneo.reverso && !_procesando,
        alReconocer: _alReconocer,
      ),
      _GuiaCamara(
          paso: _paso,
          procesando: _procesando,
          rutLeido: _datos?.run ?? '',
          mostrarAyuda: DateTime.now().difference(_inicio).inSeconds > 8),
      Positioned(left: 0, right: 0, bottom: 0, child: _controles()),
    ]);

    return Scaffold(
      backgroundColor: _fondoCamara,
      appBar: _barra('Escanear cédula',
          oscura: true,
          paso: _paso == PasoEscaneo.reverso ? '1 de 2' : '2 de 2'),
      body: tablet
          ? Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(flex: 11, child: camara),
              Expanded(
                  flex: 9,
                  child: _PanelLectura(datos: _datos ?? _parcial, paso: _paso)),
            ])
          : camara,
    );
  }

  PreferredSizeWidget _barra(String titulo,
          {required bool oscura, String? paso}) =>
      AppBar(
        backgroundColor: oscura ? Colors.black : Marca.navyProfundo,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(titulo, style: tc(16, w: FontWeight.w700, c: Colors.white)),
        actions: [
          if (paso != null)
            Center(
                child: Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: Text(paso,
                        style: tc(13, c: Colors.white60, w: FontWeight.w600)))),
        ],
      );

  Widget _accion(IconData i, String t, VoidCallback? f, {Key? key}) => Expanded(
        child: InkWell(
          key: key,
          onTap: _procesando ? null : f,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(i, color: Colors.white70),
              const SizedBox(height: 4),
              Text(t,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: tc(11.5, c: Colors.white60)),
            ]),
          ),
        ),
      );

  Widget _disparador(VoidCallback f, {required Key key}) => GestureDetector(
        key: key,
        onTap: _procesando ? null : f,
        child: Container(
          width: 72,
          height: 72,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 4)),
          child: Container(
            decoration: BoxDecoration(
                color: _procesando ? Colors.white24 : Marca.naranja,
                shape: BoxShape.circle),
            child: _procesando
                ? const Padding(
                    padding: EdgeInsets.all(18),
                    child: CircularProgressIndicator(
                        strokeWidth: 3, color: Colors.white))
                : null,
          ),
        ),
      );

  Widget _controles() => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 18),
          child:
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            if (_paso == PasoEscaneo.reverso) ...[
              _accion(
                  _linterna ? Icons.flash_off_rounded : Icons.flash_on_rounded,
                  'Linterna', () {
                setState(() => _linterna = !_linterna);
                _camara.currentState?.linterna(_linterna);
              }),
              _disparador(_fotoReversoManual,
                  key: const ValueKey('foto-reverso')),
              _accion(Icons.keyboard_alt_outlined, 'Ingresar a mano',
                  () => Navigator.pop(context),
                  key: const ValueKey('a-mano')),
            ] else ...[
              _accion(Icons.photo_library_outlined, 'Galería', _galeriaFrente),
              _disparador(_fotoFrente, key: const ValueKey('foto-frente')),
              _accion(Icons.skip_next_rounded, 'Omitir', _omitirFrente,
                  key: const ValueKey('omitir-frente')),
            ],
          ]),
        ),
      );
}

/// Marco, instrucciones y estado sobre la cámara.
class _GuiaCamara extends StatelessWidget {
  const _GuiaCamara(
      {required this.paso,
      required this.procesando,
      required this.rutLeido,
      required this.mostrarAyuda});
  final PasoEscaneo paso;
  final bool procesando;
  final String rutLeido;
  final bool mostrarAyuda;

  @override
  Widget build(BuildContext context) {
    final reverso = paso == PasoEscaneo.reverso;
    return LayoutBuilder(builder: (context, c) {
      final ancho = (c.maxWidth - 48).clamp(220.0, 460.0);
      return SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Column(children: [
          if (!reverso && rutLeido.isNotEmpty)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                  color: _verde.withValues(alpha: .22),
                  borderRadius: BorderRadius.circular(12)),
              child: Row(children: [
                const Icon(Icons.check_circle_rounded,
                    color: Color(0xFF4CD08A), size: 20),
                const SizedBox(width: 10),
                Expanded(
                    child: Text('Reverso leído: ${formatearRut(rutLeido)}',
                        style: tc(13, w: FontWeight.w700, c: Colors.white))),
              ]),
            ),
          const SizedBox(height: 22),
          Text(reverso ? 'Muestra el REVERSO de la cédula' : 'Ahora el FRENTE',
              textAlign: TextAlign.center,
              style: tc(18, w: FontWeight.w800, c: Colors.white)),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Text(
              reverso
                  ? 'Se lee sola, no hay que apretar nada'
                  : 'Se guarda como "Cédula de identidad" en la carpeta del trabajador',
              textAlign: TextAlign.center,
              style: tc(13, c: Colors.white70),
            ),
          ),
          const SizedBox(height: 24),
          _Marco(ancho: ancho, leyendo: reverso && !procesando),
          const SizedBox(height: 18),
          if (reverso)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: .45),
                  borderRadius: BorderRadius.circular(20)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Marca.naranja)),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                      procesando
                          ? 'Guardando foto del reverso…'
                          : 'Leyendo las 3 líneas de abajo…',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tc(12.5, w: FontWeight.w700, c: Marca.naranja)),
                ),
              ]),
            )
          else if (procesando)
            Text('Leyendo el frente…',
                style:
                    tc(12.5, w: FontWeight.w700, c: const Color(0xFF4CD08A))),
          if (reverso) ...[
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 30),
              child: Column(children: [
                _consejo(Icons.wb_sunny_outlined,
                    'Buena luz, sin reflejos sobre la cédula'),
                _consejo(
                    Icons.crop_free_rounded, 'Que la cédula llene el marco'),
                _consejo(
                  mostrarAyuda
                      ? Icons.photo_camera_outlined
                      : Icons.extension_outlined,
                  mostrarAyuda
                      ? '¿No lee? Aprieta el botón para tomar una foto'
                      : 'Funciona con cédula chilena y de extranjería',
                ),
              ]),
            ),
          ],
        ]),
      );
    });
  }

  Widget _consejo(IconData i, String t) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          Icon(i, size: 17, color: Colors.white70),
          const SizedBox(width: 10),
          Expanded(child: Text(t, style: tc(12.5, c: Colors.white70))),
        ]),
      );
}

class _Marco extends StatelessWidget {
  const _Marco({required this.ancho, required this.leyendo});
  final double ancho;
  final bool leyendo;

  @override
  Widget build(BuildContext context) {
    final alto = ancho / 1.586; // proporción de una tarjeta ID-1
    const borde = BorderSide(color: Marca.naranja, width: 4);
    return SizedBox(
      width: ancho,
      height: alto,
      child: Stack(children: [
        for (final a in [
          Alignment.topLeft,
          Alignment.topRight,
          Alignment.bottomLeft,
          Alignment.bottomRight
        ])
          Align(
            alignment: a,
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                border: Border(
                  top: a.y < 0 ? borde : BorderSide.none,
                  bottom: a.y > 0 ? borde : BorderSide.none,
                  left: a.x < 0 ? borde : BorderSide.none,
                  right: a.x > 0 ? borde : BorderSide.none,
                ),
              ),
            ),
          ),
        if (leyendo)
          Positioned(
            left: 14,
            right: 14,
            bottom: alto * .22,
            child: Container(
                height: 2,
                decoration: BoxDecoration(color: Marca.naranja, boxShadow: [
                  BoxShadow(
                      color: Marca.naranja.withValues(alpha: .7),
                      blurRadius: 10)
                ])),
          ),
      ]),
    );
  }
}

/// En tablet: los datos van apareciendo al lado de la cámara.
class _PanelLectura extends StatelessWidget {
  const _PanelLectura({required this.datos, required this.paso});
  final DatosCedula? datos;
  final PasoEscaneo paso;

  @override
  Widget build(BuildContext context) {
    final d = datos;
    String f(DateTime? x) => x == null ? '' : fechaCorta(x);
    final filas = [
      ('RUT', d == null || d.run.isEmpty ? '' : formatearRut(d.run)),
      ('Nombres', d?.nombres ?? ''),
      ('Apellidos', d?.apellidos ?? ''),
      ('Nacionalidad', d?.nacionalidad ?? ''),
      ('Fecha de nacimiento', f(d?.fechaNacimiento)),
      ('Sexo', d?.sexo ?? ''),
      ('Vence', f(d?.vencimiento)),
    ];
    return Container(
      color: Marca.fondo,
      child: ListView(padding: const EdgeInsets.all(20), children: [
        Text('Datos de la cédula',
            style: tc(18, w: FontWeight.w800, c: Marca.navy)),
        const SizedBox(height: 4),
        Text(
            paso == PasoEscaneo.reverso
                ? 'Aparecen aquí a medida que se leen.'
                : 'Reverso leído. Falta la foto del frente.',
            style: tc(13, c: Marca.gris)),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Marca.linea)),
          child: Column(children: [
            for (final (e, v) in filas)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 11),
                decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: Marca.linea))),
                child: Row(children: [
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(e,
                              style:
                                  tc(11.5, c: Marca.gris, w: FontWeight.w600)),
                          const SizedBox(height: 2),
                          Text(v.isEmpty ? '—' : v,
                              style: tc(14.5,
                                  w: FontWeight.w700,
                                  c: v.isEmpty ? Marca.gris : Marca.tinta)),
                        ]),
                  ),
                  if (v.isNotEmpty)
                    const Icon(Icons.check_circle_rounded,
                        size: 18, color: _verde),
                ]),
              ),
          ]),
        ),
      ]),
    );
  }
}

String fechaCorta(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';

/// Revisión de lo leído: todo se puede corregir antes de pasar a la ficha.
class _RevisarCedula extends StatefulWidget {
  const _RevisarCedula(
      {required this.inicial,
      required this.fotos,
      required this.alRepetir,
      required this.alUsar});
  final DatosCedula inicial;
  final ({bool frente, bool reverso}) fotos;
  final VoidCallback alRepetir;
  final ValueChanged<DatosCedula> alUsar;

  @override
  State<_RevisarCedula> createState() => _RevisarCedulaState();
}

class _RevisarCedulaState extends State<_RevisarCedula> {
  late final _run = TextEditingController(
      text: widget.inicial.run.isEmpty ? '' : formatearRut(widget.inicial.run));
  late final _nombres = TextEditingController(text: widget.inicial.nombres);
  late final _apellidos = TextEditingController(text: widget.inicial.apellidos);
  late final _nacionalidad =
      TextEditingController(text: widget.inicial.nacionalidad);
  late final _documento =
      TextEditingController(text: widget.inicial.numeroDocumento);
  late DateTime? _nacimiento = widget.inicial.fechaNacimiento;
  late DateTime? _vence = widget.inicial.vencimiento;
  late String _sexo = widget.inicial.sexo;

  @override
  void dispose() {
    for (final c in [_run, _nombres, _apellidos, _nacionalidad, _documento]) {
      c.dispose();
    }
    super.dispose();
  }

  DatosCedula get _actual => widget.inicial.copyWith(
        run: normalizarRut(_run.text) ?? _run.text.trim(),
        nombres: _nombres.text.trim(),
        apellidos: _apellidos.text.trim(),
        nacionalidad: _nacionalidad.text.trim(),
        numeroDocumento: _documento.text.trim(),
        sexo: _sexo,
        fechaNacimiento: _nacimiento,
        vencimiento: _vence,
      );

  Future<void> _fecha(bool nacimiento) async {
    final hoy = DateTime.now();
    final r = await showDatePicker(
      context: context,
      initialDate: (nacimiento ? _nacimiento : _vence) ??
          (nacimiento ? DateTime(hoy.year - 30) : hoy),
      firstDate: DateTime(1920),
      lastDate: DateTime(hoy.year + 15),
    );
    if (r != null) setState(() => nacimiento ? _nacimiento = r : _vence = r);
  }

  @override
  Widget build(BuildContext context) {
    final d = _actual;
    final runOk = normalizarRut(_run.text) != null;
    final existente = runOk ? trabajadorPorRun(_run.text) : null;
    final edad = d.edadAl(DateTime.now());
    final listo = runOk && d.nombres.isNotEmpty && d.apellidos.isNotEmpty;

    Widget texto(String etiqueta, TextEditingController c,
            {String? nota,
            bool error = false,
            Key? key,
            TextInputType? tipo}) =>
        _Campo(
          etiqueta: etiqueta,
          nota: nota,
          error: error,
          child: TextField(
            key: key,
            controller: c,
            keyboardType: tipo,
            onChanged: (_) => setState(() {}),
            style: tc(15, w: FontWeight.w700),
            decoration: InputDecoration(
              isCollapsed: true,
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.zero,
              hintText: 'Completar',
              hintStyle: tc(15, w: FontWeight.w700, c: Marca.gris),
            ),
          ),
        );
    Widget fecha(String etiqueta, DateTime? v, bool nac,
            {String? nota, bool alerta = false}) =>
        _Campo(
          etiqueta: etiqueta,
          nota: nota,
          error: alerta,
          onTap: () => _fecha(nac),
          child: Text(v == null ? 'Completar' : fechaCorta(v),
              style: tc(15,
                  w: FontWeight.w700, c: v == null ? Marca.gris : Marca.tinta)),
        );

    return Column(children: [
      Expanded(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          _Resumen(datos: widget.inicial, fotos: widget.fotos),
          for (final a in widget.inicial.avisos) _Aviso(a),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Marca.linea)),
            child: Column(children: [
              texto('RUT', _run,
                  key: const ValueKey('campo-run'),
                  tipo: TextInputType.text,
                  nota: _run.text.isEmpty
                      ? null
                      : (runOk
                          ? 'Dígito verificador correcto'
                          : 'RUT inválido: revisa el dígito verificador'),
                  error: _run.text.isNotEmpty && !runOk),
              texto('Nombres', _nombres, key: const ValueKey('campo-nombres')),
              texto('Apellidos', _apellidos,
                  key: const ValueKey('campo-apellidos')),
              texto('Nacionalidad', _nacionalidad),
              fecha('Fecha de nacimiento', _nacimiento, true,
                  nota: edad == null
                      ? null
                      : (edad < 18
                          ? '$edad años: menor de edad, requiere autorización'
                          : '$edad años'),
                  alerta: edad != null && edad < 18),
              _Campo(
                etiqueta: 'Sexo',
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isDense: true,
                    isExpanded: true,
                    value: _sexo.isEmpty ? null : _sexo,
                    hint: Text('Completar',
                        style: tc(15, w: FontWeight.w700, c: Marca.gris)),
                    style: tc(15, w: FontWeight.w700),
                    items: const [
                      DropdownMenuItem(
                          value: 'Masculino', child: Text('Masculino')),
                      DropdownMenuItem(
                          value: 'Femenino', child: Text('Femenino')),
                    ],
                    onChanged: (v) => setState(() => _sexo = v ?? ''),
                  ),
                ),
              ),
              texto('N° de documento', _documento),
              fecha('Vence', _vence, false,
                  nota: _vence == null
                      ? null
                      : (d.vigente
                          ? 'Vigente'
                          : 'Cédula vencida: pide una vigente'),
                  alerta: !d.vigente),
            ]),
          ),
          if (existente != null) ...[
            const SizedBox(height: 12),
            _Aviso(
                '${existente['nombres'] ?? ''} ${existente['apellidos'] ?? ''} ya está en RR.HH.: se abre su ficha para registrar un nuevo contrato.'
                    .trim(),
                info: true),
          ],
        ]),
      ),
      Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
        color: Colors.white,
        child: SafeArea(
          top: false,
          child: Row(children: [
            Expanded(
                flex: 2,
                child: botonBordeUi(
                    'Repetir', Icons.refresh_rounded, widget.alRepetir)),
            const SizedBox(width: 10),
            Expanded(
              flex: 3,
              child: FilledButton.icon(
                key: const ValueKey('usar-datos'),
                onPressed: listo ? () => widget.alUsar(_actual) : null,
                style: FilledButton.styleFrom(
                  backgroundColor: Marca.naranja,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                label: const Text('Usar datos'),
              ),
            ),
          ]),
        ),
      ),
    ]);
  }
}

class _Campo extends StatelessWidget {
  const _Campo(
      {required this.etiqueta,
      required this.child,
      this.nota,
      this.error = false,
      this.onTap});
  final String etiqueta;
  final Widget child;
  final String? nota;
  final bool error;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Marca.linea))),
          child: Row(children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(etiqueta,
                        style: tc(11.5, c: Marca.gris, w: FontWeight.w600)),
                    const SizedBox(height: 3),
                    child,
                    if (nota != null) ...[
                      const SizedBox(height: 2),
                      Text(nota!,
                          style: tc(11.5,
                              c: error ? Marca.naranja : _verde,
                              w: FontWeight.w600)),
                    ],
                  ]),
            ),
            Icon(onTap != null ? Icons.event_outlined : Icons.edit_outlined,
                size: 17, color: Marca.gris),
          ]),
        ),
      );
}

class _Resumen extends StatelessWidget {
  const _Resumen({required this.datos, required this.fotos});
  final DatosCedula datos;
  final ({bool frente, bool reverso}) fotos;

  @override
  Widget build(BuildContext context) {
    final ok = datos.mrzVerificada;
    final fotosTexto = switch ((fotos.frente, fotos.reverso)) {
      (true, true) => 'Frente y reverso guardados',
      (true, false) => 'Frente guardado',
      (false, true) => 'Reverso guardado',
      _ => 'Sin fotos de la cédula',
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Marca.linea)),
      child: Row(children: [
        Container(
          width: 84,
          height: 54,
          decoration: BoxDecoration(
              color: const Color(0xFFC7D6E6),
              borderRadius: BorderRadius.circular(6)),
          child: const Icon(Icons.badge_outlined, color: Color(0xFF34475E)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(ok ? 'Lectura correcta' : 'Revisa los datos',
                style:
                    tc(14, w: FontWeight.w800, c: ok ? _verde : Marca.naranja)),
            Text(fotosTexto, style: tc(12, c: Marca.gris)),
          ]),
        ),
      ]),
    );
  }
}

class _Aviso extends StatelessWidget {
  const _Aviso(this.texto, {this.info = false});
  final String texto;
  final bool info;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Marca.naranja.withValues(alpha: .08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Marca.naranja.withValues(alpha: .35)),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(info ? Icons.info_outline_rounded : Icons.warning_amber_rounded,
              color: Marca.naranja, size: 18),
          const SizedBox(width: 10),
          Expanded(child: Text(texto, style: tc(12.5))),
        ]),
      );
}
