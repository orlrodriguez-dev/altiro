import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/app_repositories.dart';
import '../../../core/widgets/altiro_brand_logo.dart';
import '../../../core/widgets/altiro_pill.dart';
import '../../../theme/altiro_tokens.dart';
import '../../checkout/presentation/checkout_screen.dart';
import '../../checkout/presentation/order_confirmation_screen.dart';
import '../../discovery/domain/restaurant_model.dart';
import '../../discovery/presentation/discovery_screen.dart';
import '../../orders/domain/order_models.dart';
import '../../orders/presentation/order_detail_screen.dart';
import '../../orders/presentation/order_review_screen.dart';
import '../../orders/presentation/orders_list_screen.dart';
import '../../profile/presentation/profile_screen.dart';
import '../../restaurant_menu/presentation/restaurant_menu_screen.dart';

enum _HomeFlowStep { discovery, menu, checkout, confirmation }

enum _OrdersFlowStep { list, detail, review }

/// Contenedor principal de la app cliente altiro (cabecera + flujo completo + barra inferior).
class AltiroShell extends StatefulWidget {
  const AltiroShell({
    super.key,
    required this.repositories,
    this.projectId,
    this.onSignOut,
  });

  final AppRepositories repositories;
  final String? projectId;
  final Future<void> Function()? onSignOut;

  @override
  State<AltiroShell> createState() => _AltiroShellState();
}

class _AltiroShellState extends State<AltiroShell> {
  int _selectedTab = 0;

  // Estado del flujo de Inicio -> Carta -> Checkout -> Confirmación
  _HomeFlowStep _homeStep = _HomeFlowStep.discovery;
  String? _selectedRestaurantId;
  String? _mapFocusRestaurantId;
  MenuCheckoutPayload? _checkoutPayload;
  AltiroOrder? _confirmedOrder;

  // Estado del flujo de Mis pedidos -> Detalle -> Reseña
  _OrdersFlowStep _ordersStep = _OrdersFlowStep.list;
  String? _selectedOrderId;
  AltiroOrder? _reviewTargetOrder;

  void _selectTab(int index) {
    setState(() {
      _selectedTab = index;
      if (index == 0) {
        _homeStep = _HomeFlowStep.discovery;
      } else if (index == 1) {
        _ordersStep = _OrdersFlowStep.list;
      }
    });
  }

  void _openMenu(RestaurantSummary restaurant) {
    setState(() {
      _selectedTab = 0;
      _selectedRestaurantId = restaurant.id;
      _homeStep = _HomeFlowStep.menu;
    });
  }

  void _openMapForRestaurant(String restaurantId) {
    setState(() {
      _selectedTab = 0;
      _mapFocusRestaurantId = restaurantId;
      _homeStep = _HomeFlowStep.discovery;
    });
  }

  void _openOrderTracking(String orderId) {
    setState(() {
      _selectedTab = 1;
      _selectedOrderId = orderId;
      _ordersStep = _OrdersFlowStep.detail;
    });
  }

  Widget _buildActiveBody() {
    if (_selectedTab == 0) {
      return _buildHomeFlow();
    }
    if (_selectedTab == 1) {
      return _buildOrdersFlow();
    }
    return ProfileScreen(
      profileRepository: widget.repositories.profile,
      restaurantsRepository: widget.repositories.restaurants,
      ordersRepository: widget.repositories.orders,
      onOpenOrder: _openOrderTracking,
      onSignOut: widget.onSignOut,
    );
  }

  Widget _buildHomeFlow() {
    switch (_homeStep) {
      case _HomeFlowStep.discovery:
        return DiscoveryScreen(
          restaurantsRepository: widget.repositories.restaurants,
          profileRepository: widget.repositories.profile,
          initialMapRestaurantId: _mapFocusRestaurantId,
          onOpenMenu: _openMenu,
        );
      case _HomeFlowStep.menu:
        final restaurant = _selectedRestaurantId == null
            ? null
            : widget.repositories.restaurants.getById(_selectedRestaurantId!);
        if (restaurant == null) {
          return DiscoveryScreen(
            restaurantsRepository: widget.repositories.restaurants,
            profileRepository: widget.repositories.profile,
            onOpenMenu: _openMenu,
          );
        }
        return RestaurantMenuScreen(
          key: ValueKey('menu-${restaurant.id}'),
          restaurant: restaurant,
          defaultFirstGuestName: widget.repositories.profile.profile.name,
          onBack: () => setState(() => _homeStep = _HomeFlowStep.discovery),
          onOpenMap: () => _openMapForRestaurant(restaurant.id),
          onContinueToCheckout: (payload) {
            setState(() {
              _checkoutPayload = payload;
              _homeStep = _HomeFlowStep.checkout;
            });
          },
        );
      case _HomeFlowStep.checkout:
        final payload = _checkoutPayload;
        if (payload == null) {
          return DiscoveryScreen(
            restaurantsRepository: widget.repositories.restaurants,
            profileRepository: widget.repositories.profile,
            onOpenMenu: _openMenu,
          );
        }
        return CheckoutScreen(
          payload: payload,
          ordersRepository: widget.repositories.orders,
          authorName: widget.repositories.profile.profile.displayName,
          onBackToMenu: () => setState(() => _homeStep = _HomeFlowStep.menu),
          onOrderConfirmed: (order) {
            setState(() {
              _confirmedOrder = order;
              _homeStep = _HomeFlowStep.confirmation;
            });
          },
        );
      case _HomeFlowStep.confirmation:
        final order = _confirmedOrder;
        if (order == null) {
          return DiscoveryScreen(
            restaurantsRepository: widget.repositories.restaurants,
            profileRepository: widget.repositories.profile,
            onOpenMenu: _openMenu,
          );
        }
        return OrderConfirmationScreen(
          order: order,
          onGoToTracking: () {
            setState(() {
              _homeStep = _HomeFlowStep.discovery;
              _checkoutPayload = null;
            });
            _openOrderTracking(order.id);
          },
          onBackToHome: () {
            setState(() {
              _homeStep = _HomeFlowStep.discovery;
              _checkoutPayload = null;
            });
          },
        );
    }
  }

  Widget _buildOrdersFlow() {
    switch (_ordersStep) {
      case _OrdersFlowStep.list:
        return OrdersListScreen(
          ordersRepository: widget.repositories.orders,
          onSelectOrder: _openOrderTracking,
        );
      case _OrdersFlowStep.detail:
        final orderId = _selectedOrderId;
        if (orderId == null) {
          return OrdersListScreen(
            ordersRepository: widget.repositories.orders,
            onSelectOrder: _openOrderTracking,
          );
        }
        return OrderDetailScreen(
          orderId: orderId,
          ordersRepository: widget.repositories.orders,
          onBack: () => setState(() => _ordersStep = _OrdersFlowStep.list),
          onOpenRestaurantMap: _openMapForRestaurant,
          onOpenReview: (order) {
            setState(() {
              _reviewTargetOrder = order;
              _ordersStep = _OrdersFlowStep.review;
            });
          },
        );
      case _OrdersFlowStep.review:
        final target = _reviewTargetOrder;
        if (target == null) {
          return OrdersListScreen(
            ordersRepository: widget.repositories.orders,
            onSelectOrder: _openOrderTracking,
          );
        }
        return OrderReviewScreen(
          order: target,
          authorName: widget.repositories.profile.profile.displayName,
          restaurantsRepository: widget.repositories.restaurants,
          ordersRepository: widget.repositories.orders,
          onBack: () => setState(() => _ordersStep = _OrdersFlowStep.detail),
          onSubmitted: () => setState(() => _ordersStep = _OrdersFlowStep.list),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 540;

        final appContent = Scaffold(
          backgroundColor: AltiroColors.surfaceContent,
          body: SafeArea(
            child: Column(
              children: [
                // .phone-head
                Container(
                  height: 56,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(
                      bottom: BorderSide(color: AltiroColors.line),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const AltiroBrandLogo(logoSize: 33, fontSize: 21),
                      if (widget.projectId != null)
                        AltiroPill(
                          label: widget.projectId!,
                          variant: AltiroPillVariant.green,
                        ),
                    ],
                  ),
                ),

                // .phone-content
                Expanded(child: _buildActiveBody()),

                // .phone-bottom (con contador de pedidos activos .order-count51)
                ListenableBuilder(
                  listenable: widget.repositories.orders,
                  builder: (context, _) {
                    final activeCount =
                        widget.repositories.orders.activeOrders.length;
                    return Container(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        border: Border(
                          top: BorderSide(color: AltiroColors.line),
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: _BottomNavItem(
                              key: const Key('nav-home'),
                              label: '⌂ Inicio',
                              selected: _selectedTab == 0,
                              onTap: () => _selectTab(0),
                            ),
                          ),
                          Expanded(
                            child: _BottomNavItem(
                              key: const Key('nav-orders'),
                              label: '▤ Mis pedidos',
                              badgeCount: activeCount,
                              selected: _selectedTab == 1,
                              onTap: () => _selectTab(1),
                            ),
                          ),
                          Expanded(
                            child: _BottomNavItem(
                              key: const Key('nav-profile'),
                              label: '♙ Mi perfil',
                              selected: _selectedTab == 2,
                              onTap: () => _selectTab(2),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );

        if (!isWide) {
          return appContent;
        }

        // Vista web centrada con el gradiente de fondo exacto del HTML V5.2
        return Container(
          decoration: const BoxDecoration(
            gradient: AltiroColors.pageBackgroundGradient,
          ),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430, maxHeight: 860),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AltiroColors.line, width: 1.5),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1E173C2A),
                    blurRadius: 36,
                    offset: Offset(0, 14),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: appContent,
            ),
          ),
        );
      },
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  const _BottomNavItem({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badgeCount = 0,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.nunito(
                  fontSize: 12.2,
                  fontWeight: FontWeight.w900,
                  color: selected
                      ? AltiroColors.primary
                      : AltiroColors.navInactive,
                ),
              ),
            ),
            if (badgeCount > 0) ...[
              const SizedBox(width: 4),
              Container(
                constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: AltiroColors.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Text(
                  '$badgeCount',
                  style: GoogleFonts.nunito(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    height: 1.1,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
