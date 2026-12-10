import 'package:document_manager/core/config/demo_credenciales.dart';
import 'package:document_manager/cumplimiento/widgets/boton_cuenta_empresa.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:document_manager/core/marca/marca.dart';
import 'package:document_manager/core/marca/ui_marca.dart';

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

        return PaginaMarca(
          titulo: 'Prevención',
          subtitulo: '${usuario.nombre} · ${usuario.rol.etiqueta}',
          acciones: [
            TextButton(
              onPressed: session.cerrarSesionPrevencion,
              child: const Text('Cerrar sesión'),
            ),
          ],
          cuerpo: PrevencionObraContent(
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

    return PaginaMarca(
      titulo: 'Prevención',
      acciones: [
        TextButton(
          onPressed: session.cerrarSesionPrevencion,
          child: const Text('Cerrar sesión'),
        ),
      ],
      children: [
        HeroMarca(
          etiqueta: 'Días sin accidentes',
          titulo: '${seguridadResumen.diasSinAccidentes} días',
          detalle: 'Panel de ${usuario.nombre}',
          icono: Icons.verified_user_outlined,
        ),
        const SizedBox(height: 14),
        _buildObraSelectorDashboard(context, session, obras),
        const TituloSeccionMarca('Resumen'),
        GrillaMarca(
          children: [
            _buildResumenCard(
              context: context,
              titulo: 'Obras bajo control',
              valor: obras.length.toString(),
              color: Marca.navy,
              icono: Icons.apartment_outlined,
              ruta: '/prevencion_obra',
            ),
            _buildResumenCard(
              context: context,
              titulo: 'Riesgos activos',
              valor: riesgosRepo.pendientes.toString(),
              color: Marca.error,
              icono: Icons.warning_amber_rounded,
              ruta: '/riesgos',
            ),
            _buildResumenCard(
              context: context,
              titulo: 'Charlas pendientes',
              valor: charlasRepo.pendientes.toString(),
              color: Marca.naranja,
              icono: Icons.groups_outlined,
              ruta: '/charlas_seguridad',
            ),
            _buildResumenCard(
              context: context,
              titulo: 'Base de riesgos',
              valor: riesgosRepo.total.toString(),
              color: Marca.navyClaro,
              icono: Icons.analytics_outlined,
              ruta: '/base_riesgos',
            ),
            _buildResumenCard(
              context: context,
              titulo: 'Usuarios activos',
              valor: session.usuariosVisiblesEnGestion.length.toString(),
              color: Marca.navy,
              icono: Icons.manage_accounts_outlined,
              ruta: '/prevencion_usuarios',
            ),
            _buildResumenCard(
              context: context,
              titulo: 'Días sin accidentes',
              valor: seguridadResumen.diasSinAccidentes.toString(),
              color: const Color(0xFF1E9E63),
              icono: Icons.workspace_premium_outlined,
              ruta: '/metricas_seguridad',
            ),
          ],
        ),
        const TituloSeccionMarca('Accesos'),
        ..._buildAccesosOperativos(context),
        FilaMarca(
          icono: Icons.person_add_alt_1_outlined,
          titulo: 'Gestión de usuarios',
          detalle: 'Administradores, prevencionistas y supervisores por obra.',
          onTap: () => Navigator.pushNamed(context, '/prevencion_usuarios'),
        ),
        const TituloSeccionMarca('Obras asignadas'),
        ...obras.map(
          (obra) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _buildObraCard(context, session: session, obra: obra),
          ),
        ),
      ],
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
      return const AvisoMarca(
        'Este administrador no tiene obras asignadas.',
        color: Marca.navy,
      );
    }

    return TarjetaMarca(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: obraSeleccionada,
            decoration: decoracionCampoMarca(
              label: 'Obra a visualizar',
              icono: Icons.apartment_outlined,
            ),
            items: obras
                .map(
                  (obra) => DropdownMenuItem(
                    value: obra.id,
                    child: Text(obra.nombre, overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) {
                session.seleccionarObra(value);
              }
            },
          ),
          const SizedBox(height: 12),
          BotonMarca(
            texto: 'Abrir obra',
            icono: Icons.visibility_outlined,
            onPressed: () => Navigator.pushNamed(context, '/prevencion_obra'),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildAccesosOperativos(BuildContext context) {
    final accesos = [
      (
        titulo: 'Registro de riesgos',
        detalle: 'Levanta y controla riesgos de la obra',
        ruta: '/riesgos',
        icono: Icons.report_problem_outlined,
        color: Marca.error,
      ),
      (
        titulo: 'Base de riesgos',
        detalle: 'Catálogo de riesgos y medidas',
        ruta: '/base_riesgos',
        icono: Icons.library_books_outlined,
        color: Marca.navyClaro,
      ),
      (
        titulo: 'Cargar charlas diarias',
        detalle: 'Programa las charlas de la semana',
        ruta: '/cargar_charlas_diarias',
        icono: Icons.event_note_outlined,
        color: Marca.naranja,
      ),
      (
        titulo: 'Charlas realizadas',
        detalle: 'Historial con firmas',
        ruta: '/charlas_realizadas',
        icono: Icons.fact_check_outlined,
        color: Marca.navy,
      ),
      (
        titulo: 'Métricas de seguridad',
        detalle: 'Accidentes, días perdidos e índices',
        ruta: '/metricas_seguridad',
        icono: Icons.insights_outlined,
        color: const Color(0xFF1E9E63),
      ),
    ];
    return [
      for (final a in accesos)
        FilaMarca(
          icono: a.icono,
          titulo: a.titulo,
          detalle: a.detalle,
          color: a.color,
          onTap: () => Navigator.pushNamed(context, a.ruta),
        ),
    ];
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

    return TarjetaMarca(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            obra.nombre,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1B1D2E),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${obra.ubicacion} · ${obra.mandante}',
            style: const TextStyle(
              fontSize: 14,
              color: Color(0xFF6B7084),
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
                color: Marca.error,
              ),
              _buildMetricBadge(
                label: 'Charlas pendientes',
                value: charlasPendientes.toString(),
                color: const Color(0xFF1F2E4D),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: BotonMarca(
              texto: 'Monitorear obra',
              icono: Icons.visibility_outlined,
              onPressed: () {
                session.seleccionarObra(obra.id);
                Navigator.pushNamed(context, '/prevencion_obra');
              },
            ),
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
    return MosaicoMarca(
      icono: icono,
      titulo: valor,
      detalle: titulo,
      color: color,
      onTap: () => Navigator.pushNamed(context, ruta),
    );
  }

  Widget _buildInfoPill({
    required IconData icono,
    required String texto,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Marca.fondo,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 16, color: Marca.gris),
          const SizedBox(width: 6),
          Text(
            texto,
            style: const TextStyle(
              fontSize: 13,
              color: Marca.tinta,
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
              color: Marca.gris,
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

  @override
  Widget build(BuildContext context) {
    return AccesoModuloMarca(
      titulo: 'Prevención',
      subtitulo: 'Cada usuario de Prevención entra con su usuario y una clave de 4 dígitos.',
      icono: Icons.health_and_safety_outlined,
      textoBoton: 'Ingresar a Prevención',
      alIngresar: _ingresar,
      campos: [
        Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _usuarioController,
                autocorrect: false,
                textInputAction: TextInputAction.next,
                decoration: decoracionCampoMarca(
                  hint: 'Usuario',
                  icono: Icons.person_outline_rounded,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Ingresa el usuario de Prevención.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _pinController,
                obscureText: true,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                decoration: decoracionCampoMarca(
                  hint: 'Clave de 4 dígitos',
                  icono: Icons.lock_outline_rounded,
                ),
                validator: (value) {
                  if (!PrevencionSession.esPinValido(value?.trim() ?? '')) {
                    return 'La clave debe tener 4 dígitos.';
                  }
                  return null;
                },
                onFieldSubmitted: (_) => _ingresar(),
              ),
            ],
          ),
        ),
      ],
      extras: [
        const SizedBox(height: 10),
        BotonCuentaEmpresa(
          modulo: 'prevencion',
          ingresar: widget.session.iniciarSesionConServidor,
        ),
      ],
      demo: [
        if (kDemoHabilitado)
          for (final usuario in widget.session.usuariosDemoAcceso)
            UsuarioDemoMarca(
              nombre: usuario.nombre,
              detalle: '${usuario.rol.etiqueta} · ${usuario.username}',
              icono: _iconoRol(usuario.rol),
              color: _colorRol(usuario.rol),
              onTap: () => setState(() {
                _usuarioController.text = usuario.username;
                _pinController.clear();
              }),
            ),
      ],
    );
  }
}

Color _colorRol(RolPrevencion rol) {
  switch (rol) {
    case RolPrevencion.jefePrevencion:
      return Marca.navy;
    case RolPrevencion.prevencionista:
      return Marca.naranja;
    case RolPrevencion.supervisor:
      return Marca.navyClaro;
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
