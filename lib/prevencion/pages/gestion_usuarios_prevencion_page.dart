import 'package:flutter/material.dart';

import '../data/prevencion_session.dart';
import '../models/usuario_prevencion_model.dart';
import 'crear_usuario_prevencion_page.dart';

class GestionUsuariosPrevencionPage extends StatelessWidget {
  const GestionUsuariosPrevencionPage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = PrevencionSession.instance;

    return AnimatedBuilder(
      animation: session,
      builder: (context, _) {
        final usuario = session.usuarioActivo;
        if (usuario == null) {
          return const Scaffold(
            body: Center(
              child: Text('Debes iniciar sesión en Prevención para continuar.'),
            ),
          );
        }

        if (usuario.rol != RolPrevencion.jefePrevencion) {
          return Scaffold(
            backgroundColor: const Color(0xFFF6F4F7),
            appBar: AppBar(
              elevation: 0,
              backgroundColor: Colors.white,
              foregroundColor: Colors.black87,
              title: const Text('Gestión de usuarios'),
            ),
            body: const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Solo el Administrador puede crear o administrar usuarios de Prevención.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: const Color(0xFFF6F4F7),
          appBar: AppBar(
            elevation: 0,
            backgroundColor: Colors.white,
            foregroundColor: Colors.black87,
            title: const Text('Gestión de usuarios'),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Administración de ${usuario.rol.etiqueta}',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1F1F1F),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _descripcionGestion(usuario.rol),
                  style: const TextStyle(
                    fontSize: 15,
                    color: Color(0xFF6B6B6B),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 20),
                if (usuario.rol.puedeCrearUsuarios)
                  _buildCrearUsuarioCard(
                    context: context,
                    session: session,
                    usuario: usuario,
                  ),
                if (usuario.rol.puedeCrearUsuarios) const SizedBox(height: 24),
                _buildResumenUsuarios(session, usuario),
                const SizedBox(height: 18),
                ...session.usuariosVisiblesEnGestion.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _UsuarioGestionCard(
                      usuario: item,
                      session: session,
                    ),
                  ),
                ),
                if (session.usuariosVisiblesEnGestion.isEmpty)
                  _buildEstadoVacio(usuario),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCrearUsuarioCard({
    required BuildContext context,
    required PrevencionSession session,
    required UsuarioPrevencion usuario,
  }) {
    final rolCreable = session.rolCreablePorUsuarioActivo;
    if (rolCreable == null) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: _colorRol(rolCreable).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  _iconoRol(rolCreable),
                  color: _colorRol(rolCreable),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Crear ${rolCreable.etiqueta.toLowerCase()}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1F1F1F),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Las obras seleccionadas quedarán asociadas al nuevo usuario desde este mismo flujo.',
                      style: TextStyle(
                        fontSize: 13,
                        color: Color(0xFF6B6B6B),
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: () async {
              final creado = await Navigator.push<UsuarioPrevencion>(
                context,
                MaterialPageRoute(
                  builder: (_) => const CrearUsuarioPrevencionPage(),
                ),
              );

              if (creado == null || !context.mounted) {
                return;
              }

              await showDialog<void>(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('Usuario creado'),
                  content: Text(
                    'Se creó ${creado.nombre}.\n'
                    'Acceso: ${creado.username} / ${creado.pin}',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cerrar'),
                    ),
                  ],
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1F1F1F),
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            icon: const Icon(Icons.person_add_alt_1_outlined),
            label: Text('Nuevo ${rolCreable.etiqueta}'),
          ),
        ],
      ),
    );
  }

  Widget _buildResumenUsuarios(
    PrevencionSession session,
    UsuarioPrevencion usuario,
  ) {
    final visibles = session.usuariosVisiblesEnGestion;
    final prevencionistas = visibles
        .where((item) => item.rol == RolPrevencion.prevencionista)
        .length;
    final supervisores =
        visibles.where((item) => item.rol == RolPrevencion.supervisor).length;

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _ResumenGestionCard(
          titulo: 'Usuarios visibles',
          valor: visibles.length.toString(),
          color: const Color(0xFF1F1F1F),
          icono: Icons.manage_accounts_outlined,
        ),
        _ResumenGestionCard(
          titulo: 'Prevencionistas',
          valor: prevencionistas.toString(),
          color: const Color(0xFFD94B4B),
          icono: Icons.health_and_safety_outlined,
        ),
        _ResumenGestionCard(
          titulo: 'Supervisores',
          valor: supervisores.toString(),
          color: const Color(0xFF2980B9),
          icono: Icons.groups_outlined,
        ),
      ],
    );
  }

  Widget _buildEstadoVacio(UsuarioPrevencion usuario) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE6E6E6)),
      ),
      child: Text(
        usuario.rol == RolPrevencion.supervisor
            ? 'El perfil Supervisor no administra usuarios.'
            : 'Todavía no hay usuarios subordinados visibles para este perfil.',
        style: const TextStyle(
          fontSize: 14,
          color: Color(0xFF5B5B5B),
        ),
      ),
    );
  }

  String _descripcionGestion(RolPrevencion rol) {
    switch (rol) {
      case RolPrevencion.jefePrevencion:
        return 'Desde aquí creas administradores, prevencionistas y supervisores, revisas sus asignaciones y dejas el módulo listo para operar por obra.';
      case RolPrevencion.prevencionista:
        return 'Este perfil no administra usuarios. El Administrador define los accesos y las obras asociadas.';
      case RolPrevencion.supervisor:
        return 'Este perfil no crea usuarios. Solo puede operar dentro de las obras que tenga asignadas.';
    }
  }

  Color _colorRol(RolPrevencion rol) {
    switch (rol) {
      case RolPrevencion.jefePrevencion:
        return const Color(0xFF1F1F1F);
      case RolPrevencion.prevencionista:
        return const Color(0xFFD94B4B);
      case RolPrevencion.supervisor:
        return const Color(0xFF2980B9);
    }
  }

  IconData _iconoRol(RolPrevencion rol) {
    switch (rol) {
      case RolPrevencion.jefePrevencion:
        return Icons.analytics_outlined;
      case RolPrevencion.prevencionista:
        return Icons.health_and_safety_outlined;
      case RolPrevencion.supervisor:
        return Icons.manage_accounts_outlined;
    }
  }
}

class _ResumenGestionCard extends StatelessWidget {
  const _ResumenGestionCard({
    required this.titulo,
    required this.valor,
    required this.color,
    required this.icono,
  });

  final String titulo;
  final String valor;
  final Color color;
  final IconData icono;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icono, color: color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  valor,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1F1F1F),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF6B6B6B),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _UsuarioGestionCard extends StatelessWidget {
  const _UsuarioGestionCard({
    required this.usuario,
    required this.session,
  });

  final UsuarioPrevencion usuario;
  final PrevencionSession session;

  @override
  Widget build(BuildContext context) {
    final creador = usuario.creadoPorId == null
        ? null
        : session.obtenerUsuarioPorId(usuario.creadoPorId!);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: _colorRol(usuario.rol).withValues(alpha: 0.12),
                foregroundColor: _colorRol(usuario.rol),
                child: Text(
                  _iniciales(usuario.nombre),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      usuario.nombre,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1F1F1F),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${usuario.rol.etiqueta} · @${usuario.username}',
                      style: TextStyle(
                        fontSize: 14,
                        color: _colorRol(usuario.rol),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _DatoUsuario(
            etiqueta: 'Obras',
            valor: session.nombreObras(usuario.obraIds),
          ),
          const SizedBox(height: 8),
          _DatoUsuario(
            etiqueta: 'Creado por',
            valor: creador?.nombre ?? 'Carga inicial',
          ),
        ],
      ),
    );
  }

  Color _colorRol(RolPrevencion rol) {
    switch (rol) {
      case RolPrevencion.jefePrevencion:
        return const Color(0xFF1F1F1F);
      case RolPrevencion.prevencionista:
        return const Color(0xFFD94B4B);
      case RolPrevencion.supervisor:
        return const Color(0xFF2980B9);
    }
  }

  String _iniciales(String nombre) {
    final partes = nombre.trim().split(RegExp(r'\s+'));
    if (partes.length == 1) {
      return partes.first.substring(0, 1).toUpperCase();
    }

    return (partes.first.substring(0, 1) + partes.last.substring(0, 1))
        .toUpperCase();
  }
}

class _DatoUsuario extends StatelessWidget {
  const _DatoUsuario({
    required this.etiqueta,
    required this.valor,
  });

  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        style: const TextStyle(
          fontSize: 14,
          color: Color(0xFF4F4F4F),
          height: 1.35,
        ),
        children: [
          TextSpan(
            text: '$etiqueta: ',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          TextSpan(text: valor),
        ],
      ),
    );
  }
}
