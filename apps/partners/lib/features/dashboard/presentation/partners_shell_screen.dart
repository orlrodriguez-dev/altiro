import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../../theme/partners_theme.dart';
import '../../auth/domain/partners_auth_repository.dart';
import '../domain/partners_repository.dart';
import 'sections/menu_and_capacity_sections.dart';
import 'sections/summary_and_orders_sections.dart';
import 'sections/team_reviews_premium_sections.dart';

enum _PartnerNavTab {
  summary('Resumen', Icons.dashboard_outlined),
  orders('Reservas y pedidos', Icons.receipt_long_outlined),
  menu('Carta e inventario', Icons.restaurant_menu_outlined),
  capacity('Capacidad y mesas', Icons.table_restaurant_outlined),
  team('Equipo y cocina', Icons.groups_outlined),
  reviews('Reseñas', Icons.star_outline_rounded),
  premium('Premium', Icons.workspace_premium_outlined);

  const _PartnerNavTab(this.label, this.icon);
  final String label;
  final IconData icon;
}

/// Shell adaptable web/móvil de altiro Partners (Guía V2.0 secc. 11 y Figura D2).
class PartnersShellScreen extends StatefulWidget {
  const PartnersShellScreen({
    super.key,
    required this.currentUser,
    required this.authRepository,
    required this.repository,
  });

  final PartnersAuthUser currentUser;
  final PartnersAuthRepository authRepository;
  final PartnersRepository repository;

  @override
  State<PartnersShellScreen> createState() => _PartnersShellScreenState();
}

class _PartnersShellScreenState extends State<PartnersShellScreen> {
  _PartnerNavTab _activeTab = _PartnerNavTab.summary;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.repository,
      builder: (context, _) {
        final repo = widget.repository;
        final restaurant = repo.selectedRestaurant;

        return Scaffold(
          backgroundColor: PartnersColors.mainBg,
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 780;

                if (repo.isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (restaurant == null) {
                  return _buildNoAdminRestaurantView();
                }

                final content = SingleChildScrollView(
                  padding: EdgeInsets.all(isWide ? 24 : 14),
                  child: _buildActiveSection(repo),
                );

                if (isWide) {
                  return Row(
                    children: [
                      _buildSidebar(repo),
                      Expanded(child: content),
                    ],
                  );
                }

                return Column(
                  children: [
                    _buildCompactTopBar(repo),
                    Expanded(child: content),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildSidebar(PartnersRepository repo) {
    return Container(
      width: 224,
      color: PartnersColors.sidebarBg,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Image.asset(
                'assets/images/altiro_logo.png',
                width: 30,
                height: 30,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'altiro',
                      style: GoogleFonts.nunito(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        height: 1.0,
                      ),
                    ),
                    Text(
                      'PARTNERS',
                      style: GoogleFonts.nunito(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                        color: PartnersColors.sidebarText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (repo.authorizedRestaurants.length > 1 &&
              repo.selectedRestaurant != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: repo.selectedRestaurant!.id,
                  isExpanded: true,
                  isDense: true,
                  items: repo.authorizedRestaurants
                      .map(
                        (r) => DropdownMenuItem(
                          value: r.id,
                          child: Text(
                            r.name,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.nunito(
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (id) {
                    if (id != null) repo.selectRestaurant(id);
                  },
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],

          Expanded(
            child: ListView(
              children: [
                for (final tab in _PartnerNavTab.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Material(
                      color: _activeTab == tab
                          ? PartnersColors.sidebarActive
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        key: Key('partners-nav-${tab.name}'),
                        onTap: () => setState(() => _activeTab = tab),
                        borderRadius: BorderRadius.circular(10),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                tab.icon,
                                size: 18,
                                color: _activeTab == tab
                                    ? Colors.white
                                    : PartnersColors.sidebarText,
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Text(
                                  tab.label,
                                  style: GoogleFonts.nunito(
                                    fontSize: 13.2,
                                    fontWeight: FontWeight.w900,
                                    color: _activeTab == tab
                                        ? Colors.white
                                        : PartnersColors.sidebarText,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          const Divider(color: Color(0x33FFFFFF)),
          Text(
            widget.currentUser.email,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.nunito(
              fontSize: 11.5,
              color: PartnersColors.sidebarText,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              key: const Key('partners-signout-btn'),
              onPressed: () => widget.authRepository.signOut(),
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.transparent,
                foregroundColor: Colors.white,
                side: const BorderSide(color: Color(0x55FFFFFF)),
              ),
              child: const Text('Cerrar sesión'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactTopBar(PartnersRepository repo) {
    return Container(
      color: PartnersColors.sidebarBg,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    'assets/images/altiro_logo.png',
                    width: 26,
                    height: 26,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'altiro Partners',
                    style: GoogleFonts.nunito(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              TextButton(
                onPressed: () => widget.authRepository.signOut(),
                child: Text(
                  'Salir',
                  style: GoogleFonts.nunito(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final tab in _PartnerNavTab.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Material(
                      color: _activeTab == tab
                          ? PartnersColors.sidebarActive
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(9),
                      child: InkWell(
                        key: Key('partners-nav-${tab.name}'),
                        onTap: () => setState(() => _activeTab = tab),
                        borderRadius: BorderRadius.circular(9),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          child: Text(
                            tab.label,
                            style: GoogleFonts.nunito(
                              fontSize: 12.2,
                              fontWeight: FontWeight.w900,
                              color: _activeTab == tab
                                  ? Colors.white
                                  : PartnersColors.sidebarText,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveSection(PartnersRepository repo) {
    final restaurant = repo.selectedRestaurant!;
    return switch (_activeTab) {
      _PartnerNavTab.summary => PartnersSummarySection(
          restaurant: restaurant,
          orders: repo.orders,
          repository: repo,
          onGoToOrders: () => setState(() => _activeTab = _PartnerNavTab.orders),
        ),
      _PartnerNavTab.orders => PartnersOrdersSection(
          orders: repo.orders,
          repository: repo,
        ),
      _PartnerNavTab.menu => PartnersMenuSection(
          restaurant: restaurant,
          repository: repo,
        ),
      _PartnerNavTab.capacity => PartnersCapacitySection(
          restaurant: restaurant,
          repository: repo,
        ),
      _PartnerNavTab.team => PartnersTeamSection(
          currentAdminUid: widget.currentUser.uid,
          members: repo.members,
          authRepository: widget.authRepository,
          repository: repo,
        ),
      _PartnerNavTab.reviews => PartnersReviewsSection(
          restaurant: restaurant,
          repository: repo,
        ),
      _PartnerNavTab.premium => PartnersPremiumSection(
          restaurant: restaurant,
          repository: repo,
        ),
    };
  }

  Widget _buildNoAdminRestaurantView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: PartnersColors.line),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sin restaurante asignado',
                  style: GoogleFonts.nunito(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: PartnersColors.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'La cuenta ${widget.currentUser.email} no posee rol de administrador (admin) en ningún local de altiro-staging. Cierra sesión e ingresa con una cuenta empresarial o registra tu restaurante.',
                  style: GoogleFonts.nunito(
                    fontSize: 13.5,
                    color: PartnersColors.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => widget.authRepository.signOut(),
                  child: const Text('Cerrar sesión'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
