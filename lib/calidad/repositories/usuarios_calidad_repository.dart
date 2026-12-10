import 'package:document_manager/core/config/demo_credenciales.dart';
import '../models/calidad_usuario_model.dart';

import 'package:flutter/foundation.dart';

class UsuariosCalidadRepository extends ChangeNotifier {
  UsuariosCalidadRepository._internal();

  static final UsuariosCalidadRepository instance =
      UsuariosCalidadRepository._internal();

  final List<UsuarioCalidad> _usuarios = [
    const UsuarioCalidad(
      id: 'cal-admin-001',
      nombre: 'Camila Torres',
      username: 'ctorres',
      email: 'camila@lossauces.cl',
      password: kDemoPin,
      empresaId: 'empresa-demo-001',
      pin: kDemoPin,
      rol: RolCalidad.administrador,
      cargo: 'Administrador de calidad',
      proyectoIds: ['proyecto-pullmahue'],
    ),
    const UsuarioCalidad(
      id: 'cal-sup-001',
      nombre: 'Mauricio Díaz',
      username: 'mdiaz',
      email: 'mauricio@lossauces.cl',
      password: kDemoPin,
      empresaId: 'empresa-demo-001',
      pin: kDemoPin,
      rol: RolCalidad.supervisor,
      cargo: 'Supervisor de terminaciones',
      proyectoIds: ['proyecto-pullmahue'],
    ),
  ];

  List<UsuarioCalidad> get todos => List.unmodifiable(_usuarios);

  List<UsuarioCalidad> supervisoresPorEmpresa(String empresaId) {
    return _usuarios
        .where(
          (usuario) =>
              usuario.empresaId == empresaId &&
              usuario.rol == RolCalidad.supervisor,
        )
        .toList();
  }

  UsuarioCalidad get usuarioDemoPrincipal => _usuarios.last;

  UsuarioCalidad? autenticarPorCorreo({
    required String email,
    required String password,
  }) {
    final correo = email.trim().toLowerCase();
    final clave = password.trim();

    for (final usuario in _usuarios) {
      if (!usuario.activo) continue;
      if (usuario.email.toLowerCase() == correo && claveCoincide(usuario.password, clave)) {
        return usuario;
      }
    }
    return null;
  }

  UsuarioCalidad? autenticarModuloCalidad({
    required String usuarioOEmail,
    required String pin,
  }) {
    final identificador = usuarioOEmail.trim().toLowerCase();
    final clave = pin.trim();

    for (final usuario in _usuarios) {
      if (!usuario.activo) continue;
      final coincideUsuario = usuario.username.toLowerCase() == identificador;
      final coincideCorreo = usuario.email.toLowerCase() == identificador;
      if ((coincideUsuario || coincideCorreo) && claveCoincide(usuario.pin, clave)) {
        return usuario;
      }
    }
    return null;
  }

  UsuarioCalidad crearSupervisor({
    required String nombre,
    required String email,
    required String empresaId,
    required String pin,
    required String password,
    String? telefono,
    String? cargo,
    List<String> proyectoIds = const [],
  }) {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final supervisor = UsuarioCalidad(
      id: 'cal-sup-$timestamp',
      nombre: nombre.trim(),
      username: _crearUsername(nombre),
      email: email.trim().toLowerCase(),
      password: password.trim(),
      empresaId: empresaId,
      pin: pin.trim(),
      rol: RolCalidad.supervisor,
      telefono: telefono?.trim().isEmpty ?? true ? null : telefono?.trim(),
      cargo: cargo?.trim().isEmpty ?? true ? 'Supervisor' : cargo?.trim(),
      proyectoIds: List.unmodifiable(proyectoIds),
    );
    _usuarios.add(supervisor);
    notifyListeners();
    return supervisor;
  }

  void actualizarProyectos({
    required String usuarioId,
    required List<String> proyectoIds,
  }) {
    for (var i = 0; i < _usuarios.length; i++) {
      final usuario = _usuarios[i];
      if (usuario.id != usuarioId) continue;
      _usuarios[i] = usuario.copyWith(
        proyectoIds: List.unmodifiable(proyectoIds),
      );
      notifyListeners();
      return;
    }
  }

  void cambiarEstado({
    required String usuarioId,
    required bool activo,
  }) {
    for (var i = 0; i < _usuarios.length; i++) {
      final usuario = _usuarios[i];
      if (usuario.id != usuarioId) continue;
      _usuarios[i] = usuario.copyWith(activo: activo);
      notifyListeners();
      return;
    }
  }

  String sugerirEmail({
    required String nombre,
    required String dominio,
  }) {
    final base = _crearUsername(nombre);
    return '$base@$dominio'.toLowerCase();
  }

  String _crearUsername(String nombre) {
    final limpio = nombre
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-záéíóúñü\s]'), '')
        .split(RegExp(r'\s+'))
        .where((parte) => parte.isNotEmpty)
        .toList();
    if (limpio.isEmpty) return 'supervisor';
    final inicial = limpio.first.substring(0, 1);
    final apellido = limpio.length > 1 ? limpio.last : limpio.first;
    return '$inicial$apellido'
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ñ', 'n')
        .replaceAll('ü', 'u');
  }
}
