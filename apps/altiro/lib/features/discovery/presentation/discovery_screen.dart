import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/altiro_toast.dart';
import '../../../core/utils/text_normalizer.dart';
import '../../../core/widgets/altiro_notice.dart';
import '../../../theme/altiro_tokens.dart';
import '../../profile/domain/profile_repository.dart';
import '../domain/restaurant_model.dart';
import '../domain/restaurants_repository.dart';
import 'widgets/nearby_map_panel.dart';
import 'widgets/restaurant_card.dart';

enum DiscoveryViewMode { list, map }

/// Pantalla inicial de altiro (inicio y descubrimiento), fiel al HTML V5.2.
class DiscoveryScreen extends StatefulWidget {
  const DiscoveryScreen({
    super.key,
    required this.restaurantsRepository,
    required this.profileRepository,
    required this.onOpenMenu,
    this.initialViewMode = DiscoveryViewMode.list,
    this.initialMapRestaurantId,
  });

  final RestaurantsRepository restaurantsRepository;
  final ProfileRepository profileRepository;
  final ValueChanged<RestaurantSummary> onOpenMenu;
  final DiscoveryViewMode initialViewMode;
  final String? initialMapRestaurantId;

  @override
  State<DiscoveryScreen> createState() => _DiscoveryScreenState();
}

class _DiscoveryScreenState extends State<DiscoveryScreen> {
  static const List<String> _quickFilters = [
    'pizza',
    'completo',
    'comida china',
    'helado',
  ];

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  late DiscoveryViewMode _viewMode;
  late String _mapSelectedId;

  @override
  void initState() {
    super.initState();
    _viewMode = widget.initialViewMode;
    _mapSelectedId = widget.initialMapRestaurantId ?? 'burger';
  }

  @override
  void didUpdateWidget(covariant DiscoveryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialMapRestaurantId != null &&
        widget.initialMapRestaurantId != oldWidget.initialMapRestaurantId) {
      _mapSelectedId = widget.initialMapRestaurantId!;
      _viewMode = DiscoveryViewMode.map;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<RestaurantSummary> _filterRestaurants(List<RestaurantSummary> all) {
    final q = normalizeSearchText(_searchQuery);
    final matches = all.where((r) {
      if (!r.approved) return false;
      if (q.isEmpty) return true;
      final searchable = normalizeSearchText([
        r.name,
        r.type,
        r.description,
        ...r.products.map((p) => '${p.name} ${p.category}'),
      ].join(' '));
      return searchable.contains(q);
    }).toList();

    matches.sort((a, b) {
      final aBoost = (a.available && a.sponsored) ? 1 : 0;
      final bBoost = (b.available && b.sponsored) ? 1 : 0;
      if (bBoost != aBoost) return bBoost.compareTo(aBoost);
      return a.distanceMin.compareTo(b.distanceMin);
    });
    return matches;
  }

  void _applyFilter(String value) {
    setState(() {
      _searchQuery = value;
      _searchController.value = TextEditingValue(
        text: value,
        selection: TextSelection.collapsed(offset: value.length),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.restaurantsRepository,
        widget.profileRepository,
      ]),
      builder: (context, _) {
        final results = _filterRestaurants(
          widget.restaurantsRepository.restaurants,
        );
        final profile = widget.profileRepository.profile;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(AltiroSpacing.content),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Bloque de consentimientos separados (ubicación y promociones)
              AltiroNotice(
                margin: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ubicación y avisos',
                      style: GoogleFonts.nunito(
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                        color: AltiroColors.noticeText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    _ConsentCheckboxRow(
                      label: 'Autorizar ubicación reciente',
                      value: profile.locationConsent,
                      onChanged: (v) => widget.profileRepository.updateConsents(
                        locationConsent: v,
                      ),
                    ),
                    _ConsentCheckboxRow(
                      label: 'Autorizar promociones',
                      value: profile.marketingConsent,
                      onChanged: (v) => widget.profileRepository.updateConsents(
                        marketingConsent: v,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Sin permiso, puedes buscar manualmente y explorar el mapa.',
                      style: GoogleFonts.nunito(
                        fontSize: 11.8,
                        color: AltiroColors.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),

              // Título principal y subtítulo
              Text(
                '¿Qué te gustaría comer hoy?',
                style: GoogleFonts.nunito(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w900,
                  color: AltiroColors.ink,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Encuentra restaurantes cercanos o busca directamente por plato.',
                style: GoogleFonts.nunito(
                  fontSize: 12.6,
                  color: AltiroColors.muted,
                  fontWeight: FontWeight.w600,
                  height: 1.45,
                ),
              ),

              // Campo de búsqueda (.field > .input)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: TextField(
                  key: const Key('food-search'),
                  controller: _searchController,
                  onChanged: (v) => setState(() => _searchQuery = v),
                  textInputAction: TextInputAction.search,
                  style: GoogleFonts.nunito(
                    fontSize: 13.8,
                    fontWeight: FontWeight.w700,
                    color: AltiroColors.ink,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Busca pizza, completo, chino, postre...',
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            tooltip: 'Limpiar búsqueda',
                            icon: const Icon(
                              Icons.close,
                              size: 18,
                              color: AltiroColors.muted,
                            ),
                            onPressed: () => _applyFilter(''),
                          )
                        : null,
                  ),
                ),
              ),

              // Chips rápidos (.inline + .chip)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 7,
                  children: [
                    for (final filter in _quickFilters)
                      _FilterChipButton(
                        label: filter,
                        active: normalizeSearchText(_searchQuery) ==
                            normalizeSearchText(filter),
                        onTap: () => _applyFilter(filter),
                      ),
                    _FilterChipButton(
                      label: 'Todos',
                      active: _searchQuery.trim().isEmpty,
                      onTap: () => _applyFilter(''),
                    ),
                  ],
                ),
              ),

              // Selector Lista / Mapa (.view-switch)
              Container(
                margin: const EdgeInsets.only(top: 2, bottom: 12),
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: AltiroColors.viewSwitchBg,
                  borderRadius: BorderRadius.circular(AltiroRadii.card),
                  border: Border.all(color: AltiroColors.viewSwitchBorder),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _ViewSwitchButton(
                        key: const Key('view-switch-list'),
                        label: '☰ Lista por cercanía',
                        active: _viewMode == DiscoveryViewMode.list,
                        onTap: () =>
                            setState(() => _viewMode = DiscoveryViewMode.list),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: _ViewSwitchButton(
                        key: const Key('view-switch-map'),
                        label: '⌖ Ver mapa',
                        active: _viewMode == DiscoveryViewMode.map,
                        onTap: () =>
                            setState(() => _viewMode = DiscoveryViewMode.map),
                      ),
                    ),
                  ],
                ),
              ),

              // Contenido según modo (Lista o Mapa)
              if (_viewMode == DiscoveryViewMode.map)
                NearbyMapPanel(
                  restaurants: results,
                  selectedId: _mapSelectedId,
                  locationAuthorized: profile.locationConsent,
                  onSelectRestaurant: (id) =>
                      setState(() => _mapSelectedId = id),
                  onOpenMenu: widget.onOpenMenu,
                  onOpenRoute: (r) => showAltiroToast(
                    context,
                    'Ruta hacia ${r.name} (${r.blocksApprox} cuadras · ${r.distanceMin} min).',
                  ),
                )
              else if (results.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 36,
                    horizontal: 10,
                  ),
                  child: Center(
                    child: Text(
                      'No hay restaurantes ni platos coincidentes. Prueba con «pizza», «completo», «mote», «chino» o «helado».',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.nunito(
                        fontSize: 13.5,
                        color: AltiroColors.muted,
                        fontWeight: FontWeight.w600,
                        height: 1.5,
                      ),
                    ),
                  ),
                )
              else
                Column(
                  children: [
                    for (final restaurant in results)
                      RestaurantCard(
                        restaurant: restaurant,
                        onOpenMenu: () => widget.onOpenMenu(restaurant),
                        onOpenMap: () {
                          setState(() {
                            _mapSelectedId = restaurant.id;
                            _viewMode = DiscoveryViewMode.map;
                          });
                        },
                        onShare: () => showAltiroToast(
                          context,
                          'Enlace de ${restaurant.name} listo para compartir.',
                        ),
                      ),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }
}

class _ConsentCheckboxRow extends StatelessWidget {
  const _ConsentCheckboxRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            SizedBox(
              width: 22,
              height: 22,
              child: Checkbox(
                value: value,
                onChanged: (v) => onChanged(v ?? false),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.nunito(
                  fontSize: 12.8,
                  fontWeight: FontWeight.w700,
                  color: AltiroColors.noticeText,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? AltiroColors.primary : Colors.white,
      borderRadius: BorderRadius.circular(AltiroRadii.chip),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AltiroRadii.chip),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6.5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AltiroRadii.chip),
            border: Border.all(
              color: active ? AltiroColors.primary : AltiroColors.chipBorder,
            ),
          ),
          child: Text(
            label,
            style: GoogleFonts.nunito(
              fontSize: 11.9,
              fontWeight: FontWeight.w900,
              color: active ? Colors.white : AltiroColors.primaryDark,
              height: 1.1,
            ),
          ),
        ),
      ),
    );
  }
}

class _ViewSwitchButton extends StatelessWidget {
  const _ViewSwitchButton({
    super.key,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? AltiroColors.primary : Colors.transparent,
      borderRadius: BorderRadius.circular(AltiroRadii.sm),
      elevation: active ? 1.5 : 0,
      shadowColor: const Color(0x22174D2A),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AltiroRadii.sm),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.nunito(
              fontSize: 13,
              fontWeight: FontWeight.w900,
              color: active ? Colors.white : AltiroColors.primaryDark,
              height: 1.1,
            ),
          ),
        ),
      ),
    );
  }
}
