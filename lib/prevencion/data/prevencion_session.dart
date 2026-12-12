import 'package:document_manager/core/config/demo_credenciales.dart';
import 'package:flutter/foundation.dart';

import '../../core/remoto/sincronizador.dart';
import '../../cumplimiento/cumplimiento_sesion.dart';
import '../models/obra_prevencion_model.dart';
import '../sync/prevencion_json.dart';
import '../models/usuario_prevencion_model.dart';

class PrevencionSession extends ChangeNotifier {
  PrevencionSession._internal() {
    Sincronizador.instance.registrar(AdaptadorEntidad(
      modulo: 'prevencion',
      entidad: 'obras',
      limpiarLocal: () {
        _obras.clear();
        notifyListeners();
      },
      aplicar: (id, datos, anulacion) {
        _obras.removeWhere((o) => o.id == id);
        if (anulacion == null) _obras.add(obraDesdeJson(datos));
        notifyListeners();
      },
    ));
  }

  /// Ingreso con la cuenta de la empresa (servidor). El rol y las obras visibles
  /// los define el administrador en el servidor; aquí no hay PIN.
  String? iniciarSesionConServidor() {
    final sesion = CumplimientoSesion.instance;
    final acceso = sesion.accesoModulo('prevencion');
    if (!sesion.activa || acceso == null) {
      return 'Tu cuenta no tiene acceso a Prevención. Pídelo al administrador.';
    }
    final rol = switch (acceso.rol) {
      'prevencionista' => RolPrevencion.prevencionista,
      'supervisor' => RolPrevencion.supervisor,
      _ => RolPrevencion
          .jefePrevencion, // jefePrevencion o administrador de la empresa
    };
    final obraIds = acceso.alcance.isNotEmpty
        ? acceso.alcance
        : _obras.map((o) => o.id).toList();
    _usuarioActivo = UsuarioPrevencion(
      id: 'servidor',
      nombre: sesion.nombre.isNotEmpty ? sesion.nombre : sesion.email,
      username: sesion.email,
      pin: '',
      rol: rol,
      obraIds: obraIds,
    );
    _obraActivaId = obraIds.isNotEmpty ? obraIds.first : null;
    notifyListeners();
    return null;
  }

  static final PrevencionSession instance = PrevencionSession._internal();

  final List<UsuarioPrevencion> _usuarios = [
    UsuarioPrevencion(
      id: 'usr-jefe-001',
      nombre: 'Claudia Navarro',
      username: 'cnavarro',
      pin: kDemoPin,
      rol: RolPrevencion.jefePrevencion,
      obraIds: ['obra-001', 'obra-002', 'obra-003'],
    ),
    UsuarioPrevencion(
      id: 'usr-prev-001',
      nombre: 'Patricio Salinas',
      username: 'psalinas',
      pin: kDemoPin,
      rol: RolPrevencion.prevencionista,
      obraIds: ['obra-001'],
      creadoPorId: 'usr-jefe-001',
    ),
    UsuarioPrevencion(
      id: 'usr-prev-002',
      nombre: 'Andrea Pizarro',
      username: 'apizarro',
      pin: kDemoPin,
      rol: RolPrevencion.prevencionista,
      obraIds: ['obra-002', 'obra-003'],
      creadoPorId: 'usr-jefe-001',
    ),
    UsuarioPrevencion(
      id: 'usr-sup-001',
      nombre: 'Daniela Flores',
      username: 'dflores',
      pin: kDemoPin,
      rol: RolPrevencion.supervisor,
      obraIds: ['obra-001'],
      creadoPorId: 'usr-prev-001',
    ),
    UsuarioPrevencion(
      id: 'usr-sup-002',
      nombre: 'Mauricio Rojas',
      username: 'mrojas',
      pin: kDemoPin,
      rol: RolPrevencion.supervisor,
      obraIds: ['obra-002'],
      creadoPorId: 'usr-prev-002',
    ),
  ];

  final List<ObraPrevencion> _obras = [
    ObraPrevencion(
      id: 'obra-001',
      nombre: 'Pullmahue',
      ubicacion: 'Padre Hurtado',
      mandante: 'Constructora Pullmahue SpA',
      prevencionistaId: 'usr-prev-001',
      supervisorIds: ['usr-sup-001'],
      rrhhObraNombre: 'Pullmahue',
    ),
    ObraPrevencion(
      id: 'obra-002',
      nombre: 'Condominio Parque Sur',
      ubicacion: 'San Bernardo',
      mandante: 'Constructora Andina',
      prevencionistaId: 'usr-prev-002',
      supervisorIds: ['usr-sup-002'],
    ),
    ObraPrevencion(
      id: 'obra-003',
      nombre: 'Centro Logístico Los Boldos',
      ubicacion: 'Lampa',
      mandante: 'Logística Boldos',
      prevencionistaId: 'usr-prev-002',
      supervisorIds: [],
    ),
  ];

  UsuarioPrevencion? _usuarioActivo;
  String? _obraActivaId;

  List<UsuarioPrevencion> get usuarios =>
      List<UsuarioPrevencion>.unmodifiable(_usuarios);

  List<ObraPrevencion> get obras => List<ObraPrevencion>.unmodifiable(_obras);

  UsuarioPrevencion? get usuarioActivo => _usuarioActivo;

  String? get obraActivaId => _obraActivaId;

  bool get tieneSesionPrevencion => _usuarioActivo != null;

  List<RolPrevencion> get rolesCreablesPorUsuarioActivo =>
      _usuarioActivo?.rol.rolesCreables ?? const [];

  RolPrevencion? get rolCreablePorUsuarioActivo =>
      rolesCreablesPorUsuarioActivo.isEmpty
          ? null
          : rolesCreablesPorUsuarioActivo.first;

  ObraPrevencion? get obraActiva {
    if (_obraActivaId == null) {
      return null;
    }

    return obtenerObraPorId(_obraActivaId!);
  }

  List<ObraPrevencion> get obrasUsuarioActivo {
    final usuario = _usuarioActivo;
    if (usuario == null) {
      return const [];
    }

    return usuario.obraIds
        .map(obtenerObraPorId)
        .whereType<ObraPrevencion>()
        .toList();
  }

  List<ObraPrevencion> get obrasDisponiblesParaCrearUsuarios {
    final usuario = _usuarioActivo;
    if (usuario == null) {
      return const [];
    }

    return obrasUsuarioActivo;
  }

  List<UsuarioPrevencion> get usuariosVisiblesEnGestion {
    final usuario = _usuarioActivo;
    if (usuario == null) {
      return const [];
    }

    final visibles = switch (usuario.rol) {
      RolPrevencion.jefePrevencion =>
        _usuarios.where((item) => item.id != usuario.id).toList(),
      RolPrevencion.prevencionista => <UsuarioPrevencion>[],
      RolPrevencion.supervisor => <UsuarioPrevencion>[],
    };

    visibles.sort((a, b) {
      final rol = a.rol.index.compareTo(b.rol.index);
      if (rol != 0) {
        return rol;
      }
      return a.nombre.compareTo(b.nombre);
    });

    return visibles;
  }

  List<UsuarioPrevencion> get usuariosDemoAcceso {
    const idsDemo = {'usr-jefe-001', 'usr-sup-001'};
    final demo =
        _usuarios.where((usuario) => idsDemo.contains(usuario.id)).toList();
    demo.sort((a, b) => a.rol.index.compareTo(b.rol.index));
    return demo;
  }

  static bool esPinValido(String pin) {
    return RegExp(r'^\d{4}$').hasMatch(pin);
  }

  String? iniciarSesionPrevencion({
    required String username,
    required String pin,
  }) {
    final usernameNormalizado = username.trim().toLowerCase();
    final pinNormalizado = pin.trim();

    if (usernameNormalizado.isEmpty) {
      return 'Ingresa el usuario del módulo de Prevención.';
    }

    if (!esPinValido(pinNormalizado)) {
      return 'La clave debe tener exactamente 4 dígitos.';
    }

    final usuario = _usuarios.cast<UsuarioPrevencion?>().firstWhere(
          (item) =>
              item != null &&
              item.activo &&
              item.username.toLowerCase() == usernameNormalizado &&
              claveCoincide(item.pin, pinNormalizado),
          orElse: () => null,
        );

    if (usuario == null) {
      return 'Usuario o clave inválidos para el módulo de Prevención.';
    }

    _usuarioActivo = usuario;
    _obraActivaId = usuario.obraIds.isNotEmpty ? usuario.obraIds.first : null;
    notifyListeners();
    return null;
  }

  void seleccionarUsuario(UsuarioPrevencion usuario) {
    _usuarioActivo = usuario;
    _obraActivaId = usuario.obraIds.isNotEmpty ? usuario.obraIds.first : null;
    notifyListeners();
  }

  void seleccionarObra(String obraId) {
    final usuario = _usuarioActivo;
    if (usuario == null || !usuario.obraIds.contains(obraId)) {
      return;
    }

    _obraActivaId = obraId;
    notifyListeners();
  }

  void seleccionarObraGestion(String obraId) {
    final usuario = _usuarioActivo;
    if (usuario == null || obtenerObraPorId(obraId) == null) {
      return;
    }

    if (usuario.rol == RolPrevencion.supervisor &&
        !usuario.obraIds.contains(obraId)) {
      return;
    }

    _obraActivaId = obraId;
    notifyListeners();
  }

  void cerrarSesionPrevencion() {
    _usuarioActivo = null;
    _obraActivaId = null;
    notifyListeners();
  }

  bool puedeCrearRol(RolPrevencion rol) {
    return rolesCreablesPorUsuarioActivo.contains(rol);
  }

  ({UsuarioPrevencion? usuario, String? error}) crearUsuarioPrevencion({
    required String nombre,
    required String username,
    required String pin,
    required RolPrevencion rol,
    required List<String> obraIds,
  }) {
    final creador = _usuarioActivo;
    if (creador == null) {
      return (usuario: null, error: 'Debes iniciar sesión en Prevención.');
    }

    if (!puedeCrearRol(rol)) {
      return (
        usuario: null,
        error: 'Tu perfil no tiene permiso para crear ese tipo de usuario.',
      );
    }

    final nombreLimpio = nombre.trim();
    final usernameLimpio = username.trim().toLowerCase();
    final pinLimpio = pin.trim();
    final obrasSeleccionadas = obraIds.toSet().toList()..sort();
    final obrasPermitidas = obrasDisponiblesParaCrearUsuarios.map((e) => e.id);

    if (nombreLimpio.isEmpty) {
      return (usuario: null, error: 'Ingresa el nombre del usuario.');
    }

    if (usernameLimpio.length < 4) {
      return (
        usuario: null,
        error: 'El usuario debe tener al menos 4 caracteres.',
      );
    }

    if (!RegExp(r'^[a-z0-9._-]+$').hasMatch(usernameLimpio)) {
      return (
        usuario: null,
        error:
            'Usa solo letras minúsculas, números, punto, guion o guion bajo.',
      );
    }

    if (!esPinValido(pinLimpio)) {
      return (
        usuario: null,
        error: 'La clave del módulo debe ser numérica y de 4 dígitos.',
      );
    }

    if (obrasSeleccionadas.isEmpty) {
      return (
        usuario: null,
        error: 'Selecciona al menos una obra para asociar al usuario.',
      );
    }

    if (rol == RolPrevencion.supervisor && obrasSeleccionadas.length != 1) {
      return (
        usuario: null,
        error: 'Cada supervisor debe quedar asignado a una sola obra.',
      );
    }

    final hayObraNoPermitida = obrasSeleccionadas.any(
      (obraId) => !obrasPermitidas.contains(obraId),
    );
    if (hayObraNoPermitida) {
      return (
        usuario: null,
        error: 'Seleccionaste una obra fuera del alcance de tu perfil.',
      );
    }

    final usuarioExistente = obtenerUsuarioPorUsername(usernameLimpio);
    if (usuarioExistente != null) {
      return (
        usuario: null,
        error: 'Ese usuario ya existe en Prevención. Usa otro nombre.',
      );
    }

    if (rol == RolPrevencion.prevencionista) {
      _reasignarObrasDePrevencionista(obrasSeleccionadas);
    }

    final nuevoUsuario = UsuarioPrevencion(
      id: _generarNuevoUsuarioId(rol),
      nombre: nombreLimpio,
      username: usernameLimpio,
      pin: pinLimpio,
      rol: rol,
      obraIds: obrasSeleccionadas,
      creadoPorId: creador.id,
    );

    _usuarios.add(nuevoUsuario);

    if (rol == RolPrevencion.prevencionista) {
      for (final obraId in obrasSeleccionadas) {
        final obra = obtenerObraPorId(obraId);
        if (obra == null) {
          continue;
        }
        _reemplazarObra(
          obra.copyWith(prevencionistaId: nuevoUsuario.id),
        );
      }
    }

    if (rol == RolPrevencion.supervisor) {
      for (final obraId in obrasSeleccionadas) {
        final obra = obtenerObraPorId(obraId);
        if (obra == null) {
          continue;
        }

        final supervisorIds = List<String>.from(obra.supervisorIds);
        if (!supervisorIds.contains(nuevoUsuario.id)) {
          supervisorIds.add(nuevoUsuario.id);
        }

        _reemplazarObra(
          obra.copyWith(supervisorIds: supervisorIds),
        );
      }
    }

    notifyListeners();
    return (usuario: nuevoUsuario, error: null);
  }

  ObraPrevencion? obtenerObraPorId(String obraId) {
    for (final obra in _obras) {
      if (obra.id == obraId) {
        return obra;
      }
    }

    return null;
  }

  UsuarioPrevencion? obtenerUsuarioPorId(String usuarioId) {
    for (final usuario in _usuarios) {
      if (usuario.id == usuarioId) {
        return usuario;
      }
    }

    return null;
  }

  UsuarioPrevencion? obtenerUsuarioPorUsername(String username) {
    for (final usuario in _usuarios) {
      if (usuario.username.toLowerCase() == username.toLowerCase()) {
        return usuario;
      }
    }

    return null;
  }

  UsuarioPrevencion? obtenerPrevencionistaDeObra(String obraId) {
    final obra = obtenerObraPorId(obraId);
    if (obra == null) {
      return null;
    }

    return obtenerUsuarioPorId(obra.prevencionistaId);
  }

  List<UsuarioPrevencion> obtenerSupervisoresDeObra(String obraId) {
    final obra = obtenerObraPorId(obraId);
    if (obra == null) {
      return const [];
    }

    return obra.supervisorIds
        .map(obtenerUsuarioPorId)
        .whereType<UsuarioPrevencion>()
        .toList();
  }

  String nombreObras(List<String> obraIds) {
    return obraIds
        .map(obtenerObraPorId)
        .whereType<ObraPrevencion>()
        .map((obra) => obra.nombre)
        .join(' · ');
  }

  void _reasignarObrasDePrevencionista(List<String> obraIds) {
    for (var index = 0; index < _usuarios.length; index++) {
      final usuario = _usuarios[index];
      if (usuario.rol != RolPrevencion.prevencionista) {
        continue;
      }

      final obrasActualizadas =
          usuario.obraIds.where((obraId) => !obraIds.contains(obraId)).toList();

      if (obrasActualizadas.length == usuario.obraIds.length) {
        continue;
      }

      _usuarios[index] = usuario.copyWith(obraIds: obrasActualizadas);
    }
  }

  void _reemplazarObra(ObraPrevencion obraActualizada) {
    final index = _obras.indexWhere((obra) => obra.id == obraActualizada.id);
    if (index == -1) {
      return;
    }

    _obras[index] = obraActualizada;
    Sincronizador.instance.guardar(
        'prevencion', 'obras', obraActualizada.id, obraAJson(obraActualizada));
  }

  String _generarNuevoUsuarioId(RolPrevencion rol) {
    final prefijo = switch (rol) {
      RolPrevencion.jefePrevencion => 'usr-jefe-',
      RolPrevencion.prevencionista => 'usr-prev-',
      RolPrevencion.supervisor => 'usr-sup-',
    };

    final correlativo =
        _usuarios.where((usuario) => usuario.id.startsWith(prefijo)).length + 1;

    return '$prefijo${correlativo.toString().padLeft(3, '0')}';
  }
}
