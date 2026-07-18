import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/charlas_seguridad_data.dart';
import '../data/metricas_seguridad_data.dart';
import '../data/prevencion_session.dart';
import '../data/riesgos_data.dart';
import '../models/charla_seguridad_model.dart';
import '../models/obra_prevencion_model.dart';
import '../models/riesgo_model.dart';
import '../models/usuario_prevencion_model.dart';
import '../pages/prevencion_obra_page.dart';

class PrevencionMenuPage extends StatelessWidget {
  const PrevencionMenuPage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = PrevencionSession.instance;

    return AnimatedBuilder(
      animation: session,
      builder: (context, _) {
        final usuario = session.usuarioActivo;

        if (usuario == null) {
          return _PrevencionAccessView(session: session);
        }

        if (usuario.rol == RolPrevencion.jefePrevencion) {
          return _buildDashboardJefe(context, session, usuario);
        }

        return Scaffold(
          backgroundColor: const Color(0xFFF6F4F7),
          appBar: AppBar(
            elevation: 0,
            backgroundColor: Colors.white,
            foregroundColor: Colors.black87,
            title: Text(usuario.rol.etiqueta),
            actions: [
              TextButton(
                onPressed: session.cerrarSesionPrevencion,
                child: const Text('Cerrar sesión'),
              ),
            ],
          ),
          body: PrevencionObraContent(
            session: session,
            usuario: usuario,
            mostrarSelectorObra: true,
          ),
        );
      },
    );
  }

  Widget _buildDashboardJefe(
    BuildContext context,
    PrevencionSession session,
    UsuarioPrevencion usuario,
  ) {
    final riesgosRepo = RiesgosRepository.instance;
    final charlasRepo = CharlasSeguridadRepository.instance;
    final obras = session.obrasUsuarioActivo;
    final seguridadResumen = SeguridadMetricasRepository.instance
        .construirDashboard(obras.map((obra) => obra.id).toList());

    return Scaffold(
      backgroundColor: const Color(0xFFF6F4F7),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        title: const Text('Administración de Prevención'),
        actions: [
          TextButton(
            onPressed: session.cerrarSesionPrevencion,
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Panel de ${usuario.nombre}',
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1F1F1F),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Aquí puedes monitorear obras, definir quién entra al módulo y dejar lista la estructura operativa de Prevención por rol.',
              style: TextStyle(
                fontSize: 15,
                color: Color(0xFF6B6B6B),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 22),
            _buildObraSelectorDashboard(context, session, obras),
            const SizedBox(height: 22),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: 260,
                  child: _buildResumenCard(
                    context: context,
                    titulo: 'Días sin accidentes',
                    valor: seguridadResumen.diasSinAccidentes.toString(),
                    color: const Color(0xFF2D6A4F),
                    icono: Icons.workspace_premium_outlined,
                    ruta: '/metricas_seguridad',
                  ),
                ),
                SizedBox(
                  width: 260,
                  child: _buildResumenCard(
                    context: context,
                    titulo: 'Obras bajo control',
                    valor: obras.length.toString(),
                    color: const Color(0xFF2980B9),
                    icono: Icons.apartment_outlined,
                    ruta: '/prevencion_obra',
                  ),
                ),
                SizedBox(
                  width: 260,
                  child: _buildResumenCard(
                    context: context,
                    titulo: 'Usuarios activos',
                    valor: session.usuariosVisiblesEnGestion.length.toString(),
                    color: const Color(0xFF1F1F1F),
                    icono: Icons.manage_accounts_outlined,
                    ruta: '/prevencion_usuarios',
                  ),
                ),
                SizedBox(
                  width: 260,
                  child: _buildResumenCard(
                    context: context,
                    titulo: 'Base de riesgos',
                    valor: riesgosRepo.total.toString(),
                    color: const Color(0xFF0A6784),
                    icono: Icons.analytics_outlined,
                    ruta: '/base_riesgos',
                  ),
                ),
                SizedBox(
                  width: 260,
                  child: _buildResumenCard(
                    context: context,
                    titulo: 'Riesgos activos',
                    valor: riesgosRepo.pendientes.toString(),
                    color: const Color(0xFFD94B4B),
                    icono: Icons.warning_amber_rounded,
                    ruta: '/riesgos',
                  ),
                ),
                SizedBox(
                  width: 260,
                  child: _buildResumenCard(
                    context: context,
                    titulo: 'Charlas pendientes',
                    valor: charlasRepo.pendientes.toString(),
                    color: const Color(0xFF8E44AD),
                    icono: Icons.groups_outlined,
                    ruta: '/charlas_seguridad',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            _buildAccesosOperativos(context),
            const SizedBox(height: 24),
            _buildGestionUsuariosCta(context),
            const SizedBox(height: 26),
            const Text(
              'Obras asignadas',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1F1F1F),
              ),
            ),
            const SizedBox(height: 14),
            ...obras.map(
              (obra) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _buildObraCard(context, session: session, obra: obra),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGestionUsuariosCta(BuildContext context) {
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
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: const Color(0xFF1F1F1F).withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.person_add_alt_1_outlined,
              color: Color(0xFF1F1F1F),
            ),
          ),
          const SizedBox(width: 16),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Gestión de usuarios',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1F1F1F),
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Crea administradores, prevencionistas y supervisores con acceso propio al módulo y asócialos a una o más obras.',
                  style: TextStyle(
                    fontSize: 13,
                    color: Color(0xFF6B6B6B),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          ElevatedButton(
            onPressed: () {
              Navigator.pushNamed(context, '/prevencion_usuarios');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1F1F1F),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text('Administrar'),
          ),
        ],
      ),
    );
  }

  Widget _buildObraSelectorDashboard(
    BuildContext context,
    PrevencionSession session,
    List<ObraPrevencion> obras,
  ) {
    final obraActiva = session.obraActiva;
    final obraSeleccionada =
        obraActiva != null && obras.any((obra) => obra.id == obraActiva.id)
            ? obraActiva.id
            : obras.isEmpty
                ? null
                : obras.first.id;

    if (obras.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFE6E6E6)),
        ),
        child: const Text('Este administrador no tiene obras asignadas.'),
      );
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
          const Text(
            'Obra a visualizar',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1F1F1F),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: obraSeleccionada,
            decoration: InputDecoration(
              labelText: 'Seleccionar obra',
              helperText: obras.length == 1
                  ? 'Este perfil tiene una obra asignada.'
                  : 'Los módulos y accesos operan sobre la obra seleccionada.',
              filled: true,
              fillColor: const Color(0xFFF6F6F6),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
            items: obras
                .map(
                  (obra) => DropdownMenuItem(
                    value: obra.id,
                    child: Text(obra.nombre),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) {
                session.seleccionarObra(value);
              }
            },
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: () => Navigator.pushNamed(context, '/prevencion_obra'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1F1F1F),
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.visibility_outlined),
            label: const Text('Abrir obra seleccionada'),
          ),
        ],
      ),
    );
  }

  Widget _buildAccesosOperativos(BuildContext context) {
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
          const Text(
            'Accesos operativos',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1F1F1F),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Accede directo a los flujos preventivos vigentes usando la obra activa de la sesión.',
            style: TextStyle(
              fontSize: 13,
              color: Color(0xFF6B6B6B),
              height: 1.35,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _buildAccesoModuloButton(
                context: context,
                titulo: 'Registro de Riesgos',
                ruta: '/riesgos',
                color: const Color(0xFFD94B4B),
              ),
              _buildAccesoModuloButton(
                context: context,
                titulo: 'Base de Riesgos',
                ruta: '/base_riesgos',
                color: const Color(0xFF0A6784),
              ),
              _buildAccesoModuloButton(
                context: context,
                titulo: 'Cargar Charlas Diarias',
                ruta: '/cargar_charlas_diarias',
                color: const Color(0xFF8E44AD),
              ),
              _buildAccesoModuloButton(
                context: context,
                titulo: 'Charlas realizadas',
                ruta: '/charlas_realizadas',
                color: const Color(0xFF6D3C8F),
              ),
              _buildAccesoModuloButton(
                context: context,
                titulo: 'Métricas de seguridad',
                ruta: '/metricas_seguridad',
                color: const Color(0xFF2D6A4F),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAccesoModuloButton({
    required BuildContext context,
    required String titulo,
    required String ruta,
    required Color color,
  }) {
    return ElevatedButton(
      onPressed: () => Navigator.pushNamed(context, ruta),
      style: ElevatedButton.styleFrom(
        backgroundColor: color.withValues(alpha: 0.12),
        foregroundColor: color,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      child: Text(
        titulo,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
    );
  }

  Widget _buildObraCard(
    BuildContext context, {
    required PrevencionSession session,
    required ObraPrevencion obra,
  }) {
    final riesgos = RiesgosRepository.instance.obtenerPorObra(obra.id);
    final charlas = CharlasSeguridadRepository.instance.obtenerPorObra(obra.id);
    final prevencionista = session.obtenerPrevencionistaDeObra(obra.id);
    final supervisores = session.obtenerSupervisoresDeObra(obra.id);

    final riesgosActivos =
        riesgos.where((item) => item.estado != EstadoRiesgo.controlado).length;
    final charlasPendientes =
        charlas.where((item) => item.estado == EstadoCharla.pendiente).length;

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
          Text(
            obra.nombre,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1F1F1F),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${obra.ubicacion} · ${obra.mandante}',
            style: const TextStyle(
              fontSize: 14,
              color: Color(0xFF6B6B6B),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildInfoPill(
                icono: Icons.health_and_safety_outlined,
                texto: prevencionista?.nombre ?? 'Sin prevencionista',
              ),
              _buildInfoPill(
                icono: Icons.groups_outlined,
                texto: supervisores.isEmpty
                    ? 'Sin supervisores'
                    : '${supervisores.length} supervisor(es)',
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _buildMetricBadge(
                label: 'Riesgos activos',
                value: riesgosActivos.toString(),
                color: const Color(0xFFD94B4B),
              ),
              _buildMetricBadge(
                label: 'Charlas pendientes',
                value: charlasPendientes.toString(),
                color: const Color(0xFF8E44AD),
              ),
            ],
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: () {
              session.seleccionarObra(obra.id);
              Navigator.pushNamed(context, '/prevencion_obra');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1F1F1F),
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            icon: const Icon(Icons.visibility_outlined),
            label: const Text('Monitorear obra'),
          ),
        ],
      ),
    );
  }

  Widget _buildResumenCard({
    required BuildContext context,
    required String titulo,
    required String valor,
    required Color color,
    required IconData icono,
    required String ruta,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.pushNamed(context, ruta),
        child: Padding(
          padding: const EdgeInsets.all(18),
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
              const SizedBox(width: 8),
              const Icon(
                Icons.touch_app_outlined,
                size: 18,
                color: Color(0xFF9A9A9A),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoPill({
    required IconData icono,
    required String texto,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F3F3),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 16, color: const Color(0xFF666666)),
          const SizedBox(width: 6),
          Text(
            texto,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF4A4A4A),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricBadge({
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF555555),
            ),
          ),
        ],
      ),
    );
  }
}

class _PrevencionAccessView extends StatefulWidget {
  const _PrevencionAccessView({
    required this.session,
  });

  final PrevencionSession session;

  @override
  State<_PrevencionAccessView> createState() => _PrevencionAccessViewState();
}

class _PrevencionAccessViewState extends State<_PrevencionAccessView> {
  final _formKey = GlobalKey<FormState>();
  final _usuarioController = TextEditingController();
  final _pinController = TextEditingController();

  @override
  void dispose() {
    _usuarioController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  void _ingresar() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final error = widget.session.iniciarSesionPrevencion(
      username: _usuarioController.text,
      pin: _pinController.text,
    );

    if (error == null || !mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error)),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    String? hint,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE1E1E1)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF1F1F1F), width: 1.4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F4F7),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        title: const Text('Acceso Prevención'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Ingreso al módulo',
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1F1F1F),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Después de entrar a Document Manager, aquí cada usuario de Prevención ingresa con su usuario y una clave corta de 4 dígitos.',
              style: TextStyle(
                fontSize: 15,
                color: Color(0xFF6B6B6B),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 22),
            Container(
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
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Credenciales del módulo',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1F1F1F),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _usuarioController,
                      autocorrect: false,
                      decoration: _inputDecoration(
                        label: 'Usuario',
                        hint: 'Ej: cnavarro',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Ingresa el usuario de Prevención.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _pinController,
                      obscureText: true,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(4),
                      ],
                      decoration: _inputDecoration(
                        label: 'Clave corta',
                        hint: '4 dígitos',
                      ),
                      validator: (value) {
                        if (!PrevencionSession.esPinValido(
                          value?.trim() ?? '',
                        )) {
                          return 'La clave debe tener 4 dígitos.';
                        }
                        return null;
                      },
                      onFieldSubmitted: (_) => _ingresar(),
                    ),
                    const SizedBox(height: 18),
                    ElevatedButton.icon(
                      onPressed: _ingresar,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1F1F1F),
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: const Icon(Icons.lock_open_outlined),
                      label: const Text('Ingresar a Prevención'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'Accesos de prueba',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1F1F1F),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Mientras la autenticación siga en memoria, puedes usar estos usuarios para probar el flujo por rol.',
              style: TextStyle(
                fontSize: 14,
                color: Color(0xFF6B6B6B),
                height: 1.35,
              ),
            ),
            const SizedBox(height: 14),
            ...widget.session.usuariosDemoAcceso.map(
              (usuario) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _DemoAccessCard(
                  usuario: usuario,
                  onTap: () {
                    setState(() {
                      _usuarioController.text = usuario.username;
                      _pinController.text = usuario.pin;
                    });
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DemoAccessCard extends StatelessWidget {
  const _DemoAccessCard({
    required this.usuario,
    required this.onTap,
  });

  final UsuarioPrevencion usuario;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _colorRol(usuario.rol).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  _iconoRol(usuario.rol),
                  color: _colorRol(usuario.rol),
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
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1F1F1F),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${usuario.rol.etiqueta} · ${usuario.username} / ${usuario.pin}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF6B6B6B),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.north_west_outlined,
                color: Color(0xFF8A8A8A),
              ),
            ],
          ),
        ),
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
