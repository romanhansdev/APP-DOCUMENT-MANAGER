import 'package:flutter/material.dart';

import '../core/config/edicion.dart';
import '../core/marca/marca.dart';

const Color _homePageBg = Color(0xFFF3F4F9);
const Color _homePageBgSoft = Color(0xFFE9ECF4);
const Color _homePageBgLight = Color(0xFFF7F8FB);
const Color _homeInk = Color(0xFF1B1D2E);
const Color _homeMuted = Color(0xFF6B7084);
const Color _homeLine = Color(0xFFE1E4EE);
const Color _homeHeroStart = Color(0xFF3A4D78);
const Color _homeHeroMid = Color(0xFF1F2E4D);
const Color _homeHeroEnd = Color(0xFF15203A);

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _homePageBg,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              _homePageBgSoft,
              _homePageBg,
              _homePageBgLight,
            ],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 760;

              return CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        compact ? 20 : 32,
                        16,
                        compact ? 20 : 32,
                        24,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildTopBar(),
                          const SizedBox(height: 28),
                          _buildHeroCard(compact: compact),
                          const SizedBox(height: 24),
                          _buildSectionHeader(),
                          const SizedBox(height: 18),
                          compact
                              ? Column(
                                  children: [
                                    _ModuleCard(
                                      title: 'Prevencion',
                                      subtitle:
                                          'Riesgos, AST, inspecciones y control operativo por obra.',
                                      route: '/prevencion',
                                      accent: const Color(0xFFF07A1A),
                                      surface: const Color(0xFFFFEEDF),
                                      icon: Icons.health_and_safety_outlined,
                                      compact: compact,
                                    ),
                                    const SizedBox(height: 16),
                                    _ModuleCard(
                                      title: 'Recursos Humanos',
                                      subtitle:
                                          'Trabajadores, contratos, anexos y documentos en un solo flujo.',
                                      route: '/rrhh',
                                      accent: const Color(0xFF1F2E4D),
                                      surface: const Color(0xFFE8ECF3),
                                      icon: Icons.badge_outlined,
                                      compact: compact,
                                    ),
                                    const SizedBox(height: 16),
                                    _ModuleCard(
                                      title: 'Calidad',
                                      subtitle:
                                          'Seguimiento visual, observaciones y control por vivienda.',
                                      route: '/calidad',
                                      accent: const Color(0xFF1E9E63),
                                      surface: const Color(0xFFE3F6EE),
                                      icon: Icons.verified_outlined,
                                      compact: compact,
                                      disponible: !kEdicionMvp,
                                    ),
                                  ],
                                )
                              : Row(
                                  children: [
                                    Expanded(
                                      child: _ModuleCard(
                                        title: 'Prevencion',
                                        subtitle:
                                            'Riesgos, AST, inspecciones y control operativo por obra.',
                                        route: '/prevencion',
                                        accent: const Color(0xFFF07A1A),
                                        surface: const Color(0xFFFFEEDF),
                                        icon: Icons.health_and_safety_outlined,
                                        compact: compact,
                                      ),
                                    ),
                                    const SizedBox(width: 18),
                                    Expanded(
                                      child: _ModuleCard(
                                        title: 'Recursos Humanos',
                                        subtitle:
                                            'Trabajadores, contratos, anexos y documentos en un solo flujo.',
                                        route: '/rrhh',
                                        accent: const Color(0xFF1F2E4D),
                                        surface: const Color(0xFFE8ECF3),
                                        icon: Icons.badge_outlined,
                                        compact: compact,
                                      ),
                                    ),
                                    const SizedBox(width: 18),
                                    Expanded(
                                      child: _ModuleCard(
                                        title: 'Calidad',
                                        subtitle:
                                            'Seguimiento visual, observaciones y control por vivienda.',
                                        route: '/calidad',
                                        accent: const Color(0xFF1E9E63),
                                        surface: const Color(0xFFE3F6EE),
                                        icon: Icons.verified_outlined,
                                        compact: compact,
                                        disponible: !kEdicionMvp,
                                      ),
                                    ),
                                  ],
                                ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return const Row(
      children: [
        IconoMarca(size: 46, sombra: false),
        SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Document Manager',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: _homeInk,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Centro de operacion documental',
                style: TextStyle(
                  fontSize: 13,
                  color: _homeMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHeroCard({required bool compact}) {
    return Container(
      width: double.infinity,
      height: compact ? 230 : 300,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _homeHeroStart,
            _homeHeroMid,
            _homeHeroEnd,
          ],
        ),
        image: const DecorationImage(
          image: AssetImage('assets/home_construction_hero.png'),
          fit: BoxFit.cover,
          alignment: Alignment.centerRight,
          colorFilter: ColorFilter.mode(
            Color(0x6615203A),
            BlendMode.multiply,
          ),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 28,
            offset: Offset(0, 18),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    Color(0xF21F2E4D),
                    Color(0xD91F2E4D),
                    Color(0x8015203A),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            right: compact ? 20 : 34,
            bottom: compact ? 20 : 28,
            child: Opacity(
              opacity: 0.48,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SimboloMarca(
                    size: compact ? 48 : 64,
                    tinta: Colors.white,
                    acento: Marca.naranja,
                    relleno: Colors.transparent,
                  ),
                  SizedBox(width: compact ? 12 : 18),
                  NombreMarca(
                    color: Colors.white,
                    acento: Marca.naranja,
                    tamano: compact ? 17 : 23,
                    alineacion: CrossAxisAlignment.start,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Modulos principales',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: _homeInk,
          ),
        ),
        SizedBox(height: 6),
        Text(
          'Selecciona el area desde la que quieres trabajar hoy.',
          style: TextStyle(
            fontSize: 14,
            color: _homeMuted,
          ),
        ),
      ],
    );
  }
}

class _ModuleCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String route;
  final Color accent;
  final Color surface;
  final IconData icon;
  final bool compact;
  final bool disponible;

  const _ModuleCard({
    required this.title,
    required this.subtitle,
    required this.route,
    required this.accent,
    required this.surface,
    required this.icon,
    required this.compact,
    this.disponible = true,
  });

  @override
  Widget build(BuildContext context) {
    final abrir = disponible ? () => Navigator.pushNamed(context, route) : null;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: abrir,
        borderRadius: BorderRadius.circular(28),
        child: Ink(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.82),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: _homeLine,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x12000000),
                blurRadius: 20,
                offset: Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(
                  icon,
                  color: accent,
                  size: 30,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 22,
                  height: 1.05,
                  fontWeight: FontWeight.w700,
                  color: _homeInk,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                subtitle,
                maxLines: compact ? 4 : 5,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.45,
                  color: _homeMuted,
                ),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: abrir,
                style: FilledButton.styleFrom(
                  backgroundColor: accent.withValues(alpha: 0.14),
                  foregroundColor: accent,
                  disabledBackgroundColor: _homeLine,
                  disabledForegroundColor: _homeMuted,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: Icon(
                  disponible
                      ? Icons.arrow_forward_rounded
                      : Icons.schedule_rounded,
                  size: 18,
                ),
                label: Text(!disponible
                    ? 'Próximamente'
                    : (compact ? 'Entrar' : 'Abrir modulo')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
