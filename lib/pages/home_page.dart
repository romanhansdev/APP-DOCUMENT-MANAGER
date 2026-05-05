import 'package:flutter/material.dart';

const Color _homePageBg = Color(0xFFF5F1E8);
const Color _homePageBgSoft = Color(0xFFEEE8DD);
const Color _homePageBgLight = Color(0xFFF9F6F0);
const Color _homeInk = Color(0xFF34271B);
const Color _homeMuted = Color(0xFF7A6F63);
const Color _homeLine = Color(0xFFD8D0C4);
const Color _homeHeroStart = Color(0xFF2F2113);
const Color _homeHeroMid = Color(0xFF59483A);
const Color _homeHeroEnd = Color(0xFF8C8072);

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
                                      accent: const Color(0xFF8B6A42),
                                      surface: const Color(0xFFF2E7D7),
                                      icon: Icons.health_and_safety_outlined,
                                      compact: compact,
                                    ),
                                    const SizedBox(height: 16),
                                    _ModuleCard(
                                      title: 'Recursos Humanos',
                                      subtitle:
                                          'Trabajadores, contratos, anexos y documentos en un solo flujo.',
                                      route: '/rrhh',
                                      accent: const Color(0xFF6F6458),
                                      surface: const Color(0xFFECE6DF),
                                      icon: Icons.badge_outlined,
                                      compact: compact,
                                    ),
                                    const SizedBox(height: 16),
                                    _ModuleCard(
                                      title: 'Calidad',
                                      subtitle:
                                          'Seguimiento visual, observaciones y control por vivienda.',
                                      route: '/calidad',
                                      accent: const Color(0xFF4F6A63),
                                      surface: const Color(0xFFE4ECE8),
                                      icon: Icons.verified_outlined,
                                      compact: compact,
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
                                        accent: const Color(0xFF8B6A42),
                                        surface: const Color(0xFFF2E7D7),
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
                                        accent: const Color(0xFF6F6458),
                                        surface: const Color(0xFFECE6DF),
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
                                        accent: const Color(0xFF4F6A63),
                                        surface: const Color(0xFFE4ECE8),
                                        icon: Icons.verified_outlined,
                                        compact: compact,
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
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _homeLine,
            ),
          ),
          child: const Icon(
            Icons.dashboard_customize_outlined,
            color: _homeInk,
          ),
        ),
        const SizedBox(width: 14),
        const Expanded(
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
      padding: EdgeInsets.all(compact ? 22 : 28),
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
          Positioned(
            top: -30,
            right: -18,
            child: Container(
              width: compact ? 120 : 180,
              height: compact ? 120 : 180,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.06),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            bottom: -40,
            right: compact ? 18 : 46,
            child: Container(
              width: compact ? 80 : 110,
              height: compact ? 80 : 110,
              decoration: BoxDecoration(
                color: const Color(0xFFF1E5D6).withValues(alpha: 0.18),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'Plataforma modular',
                  style: TextStyle(
                    color: Color(0xFFF3EBE2),
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                compact
                    ? 'Gestiona personas, seguridad y calidad desde una sola vista.'
                    : 'Gestiona personas, seguridad y calidad con una experiencia mas clara, elegante y centralizada.',
                style: const TextStyle(
                  fontSize: 28,
                  height: 1.15,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Accede rapido a cada area y manten el control operativo del proyecto con una interfaz mas ejecutiva y mejor preparada para crecer.',
                style: TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: Color(0xFFF0E5D9),
                ),
              ),
              const SizedBox(height: 22),
              const Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _HeroMetric(
                    value: '3',
                    label: 'modulos activos',
                  ),
                  _HeroMetric(
                    value: '1',
                    label: 'panel central',
                  ),
                  _HeroMetric(
                    value: '24/7',
                    label: 'acceso digital',
                  ),
                ],
              ),
            ],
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

  const _ModuleCard({
    required this.title,
    required this.subtitle,
    required this.route,
    required this.accent,
    required this.surface,
    required this.icon,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => Navigator.pushNamed(context, route),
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
                onPressed: () => Navigator.pushNamed(context, route),
                style: FilledButton.styleFrom(
                  backgroundColor: accent.withValues(alpha: 0.14),
                  foregroundColor: accent,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                label: Text(compact ? 'Entrar' : 'Abrir modulo'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  final String value;
  final String label;

  const _HeroMetric({
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 92),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.10),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: Color(0xFFF2E9DE),
            ),
          ),
        ],
      ),
    );
  }
}
