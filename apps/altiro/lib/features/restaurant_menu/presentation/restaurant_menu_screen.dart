import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/altiro_toast.dart';
import '../../../core/utils/text_normalizer.dart';
import '../../../core/widgets/altiro_pill.dart';
import '../../../theme/altiro_tokens.dart';
import '../../discovery/domain/restaurant_model.dart';
import '../../orders/domain/order_models.dart';

/// Datos transferidos desde la carta hacia el checkout/reserva.
class MenuCheckoutPayload {
  const MenuCheckoutPayload({
    required this.restaurant,
    required this.partySize,
    required this.guestNames,
    required this.items,
  });

  final RestaurantSummary restaurant;
  final int partySize;
  final List<String> guestNames;
  final List<CartItem> items;
}

/// Pantalla de carta del restaurante, reseñas y carrito grupal fiel al HTML V5.2.
class RestaurantMenuScreen extends StatefulWidget {
  const RestaurantMenuScreen({
    super.key,
    required this.restaurant,
    required this.defaultFirstGuestName,
    required this.onBack,
    required this.onOpenMap,
    required this.onContinueToCheckout,
  });

  final RestaurantSummary restaurant;
  final String defaultFirstGuestName;
  final VoidCallback onBack;
  final VoidCallback onOpenMap;
  final ValueChanged<MenuCheckoutPayload> onContinueToCheckout;

  @override
  State<RestaurantMenuScreen> createState() => _RestaurantMenuScreenState();
}

class _RestaurantMenuScreenState extends State<RestaurantMenuScreen> {
  String _selectedCategory = 'Todas';
  bool _reviewsExpanded = false;
  int _partySize = 1;
  late List<String> _guestNames;
  final Map<String, int> _selectedGuestByProduct = {};
  final List<CartItem> _basket = [];

  @override
  void initState() {
    super.initState();
    final first = widget.defaultFirstGuestName.trim().isNotEmpty
        ? widget.defaultFirstGuestName.trim()
        : 'Persona 1';
    _guestNames = [first];
  }

  String _guestLabel(int index) {
    if (index < _guestNames.length && _guestNames[index].trim().isNotEmpty) {
      return _guestNames[index].trim();
    }
    return 'Persona ${index + 1}';
  }

  void _changePartySize(int newSize) {
    final clamped = newSize.clamp(1, 8);
    setState(() {
      _partySize = clamped;
      while (_guestNames.length < _partySize) {
        _guestNames.add('Persona ${_guestNames.length + 1}');
      }
      if (_guestNames.length > _partySize) {
        _guestNames = _guestNames.sublist(0, _partySize);
      }
      _basket.removeWhere((item) => item.personIndex >= _partySize);
      for (final key in _selectedGuestByProduct.keys.toList()) {
        if ((_selectedGuestByProduct[key] ?? 0) >= _partySize) {
          _selectedGuestByProduct[key] = 0;
        }
      }
    });
  }

  void _addItem(MenuItemSummary product) {
    if (!widget.restaurant.available) {
      showAltiroToast(context, 'El restaurante no acepta pedidos nuevos.');
      return;
    }
    final personIndex = (_selectedGuestByProduct[product.id] ?? 0).clamp(
      0,
      _partySize - 1,
    );
    setState(() {
      final idx = _basket.indexWhere(
        (x) => x.productId == product.id && x.personIndex == personIndex,
      );
      if (idx >= 0) {
        _basket[idx] = _basket[idx].copyWith(quantity: _basket[idx].quantity + 1);
      } else {
        _basket.add(
          CartItem(
            productId: product.id,
            name: product.name,
            priceClp: product.priceClp,
            personIndex: personIndex,
            quantity: 1,
          ),
        );
      }
    });
    showAltiroToast(
      context,
      '${product.name} agregado a ${_guestLabel(personIndex)}',
    );
  }

  void _changeQty(String productId, int personIndex, int delta) {
    setState(() {
      final idx = _basket.indexWhere(
        (x) => x.productId == productId && x.personIndex == personIndex,
      );
      if (idx < 0) return;
      final nextQty = _basket[idx].quantity + delta;
      if (nextQty <= 0) {
        _basket.removeAt(idx);
      } else {
        _basket[idx] = _basket[idx].copyWith(quantity: nextQty);
      }
    });
  }

  void _updateNote(String productId, int personIndex, String note) {
    final idx = _basket.indexWhere(
      (x) => x.productId == productId && x.personIndex == personIndex,
    );
    if (idx < 0) return;
    _basket[idx] = _basket[idx].copyWith(note: note);
  }

  int get _totalItems => _basket.fold<int>(0, (sum, x) => sum + x.quantity);
  int get _subtotalClp => _basket.fold<int>(0, (sum, x) => sum + x.lineTotalClp);

  List<MenuItemSummary> get _visibleProducts {
    if (_selectedCategory == 'Todas') return widget.restaurant.products;
    return widget.restaurant.products
        .where((p) => p.category == _selectedCategory)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.restaurant;
    final categories = ['Todas', ...r.categories];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AltiroSpacing.content),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Botón volver
          OutlinedButton(
            key: const Key('menu-back-btn'),
            onPressed: widget.onBack,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: GoogleFonts.nunito(
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
            child: const Text('← Restaurantes'),
          ),
          const SizedBox(height: 12),

          // Encabezado del local
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${r.emoji} ${r.name}',
                      style: GoogleFonts.nunito(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: AltiroColors.ink,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${r.type} · ${r.blocksApprox} cuadras aprox. · ${r.distanceMin} min',
                      style: GoogleFonts.nunito(
                        fontSize: 12.2,
                        color: AltiroColors.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AltiroPill(
                label: r.available ? 'Disponible' : 'Pausado',
                variant: r.available
                    ? AltiroPillVariant.green
                    : AltiroPillVariant.red,
              ),
            ],
          ),
          const SizedBox(height: 9),

          // Acciones rápidas
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _MiniOutlineButton(
                label: '↗ Restaurante',
                onPressed: () =>
                    showAltiroToast(context, 'Enlace de ${r.name} copiado.'),
              ),
              _MiniOutlineButton(
                label: '↗ Menú',
                onPressed: () =>
                    showAltiroToast(context, 'Resumen de carta de ${r.name} copiado.'),
              ),
              _MiniOutlineButton(
                label: '⌖ Mapa',
                onPressed: widget.onOpenMap,
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Rating y reseñas desplegables (.customer-review-list)
          _ReviewsCollapsible(
            restaurant: r,
            expanded: _reviewsExpanded,
            onToggle: () => setState(() => _reviewsExpanded = !_reviewsExpanded),
          ),

          const Divider(height: 24, color: AltiroColors.line),

          // Selector rápido de comensales para asignar platos
          Text(
            '¿Cuántas personas comerán?',
            style: GoogleFonts.nunito(
              fontSize: 15.5,
              fontWeight: FontWeight.w900,
              color: AltiroColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<int>(
            key: const Key('menu-party-dropdown'),
            initialValue: _partySize,
            decoration: const InputDecoration(),
            items: List.generate(
              8,
              (i) => DropdownMenuItem<int>(
                value: i + 1,
                child: Text(
                  '${i + 1} persona${i == 0 ? '' : 's'}',
                  style: GoogleFonts.nunito(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
              ),
            ),
            onChanged: (v) {
              if (v != null) _changePartySize(v);
            },
          ),
          const SizedBox(height: 14),

          // Título de carta y chips de categorías
          Text(
            'Carta de ${r.name}',
            style: GoogleFonts.nunito(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: AltiroColors.primaryDark,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Cada plato se asigna al integrante que corresponde.',
            style: GoogleFonts.nunito(
              fontSize: 12.4,
              color: AltiroColors.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),

          Wrap(
            spacing: 7,
            runSpacing: 6,
            children: [
              for (final cat in categories)
                _CategoryChip(
                  label: cat,
                  active: _selectedCategory == cat,
                  onTap: () => setState(() => _selectedCategory = cat),
                ),
            ],
          ),
          const SizedBox(height: 8),

          // Lista de productos (.product)
          for (final product in _visibleProducts)
            _ProductCard(
              product: product,
              restaurantAvailable: r.available,
              partySize: _partySize,
              selectedGuestIndex:
                  (_selectedGuestByProduct[product.id] ?? 0).clamp(
                0,
                _partySize - 1,
              ),
              guestLabelBuilder: _guestLabel,
              onGuestChanged: (guestIdx) {
                setState(() => _selectedGuestByProduct[product.id] = guestIdx);
              },
              onAdd: () => _addItem(product),
            ),

          const SizedBox(height: 14),

          // Carrito (.groups-card)
          Text(
            'Mi pedido ($_totalItems producto${_totalItems == 1 ? '' : 's'})',
            style: GoogleFonts.nunito(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: AltiroColors.primaryDark,
            ),
          ),
          const SizedBox(height: 6),

          if (_basket.isEmpty)
            Text(
              'Todavía no agregas productos.',
              style: GoogleFonts.nunito(
                fontSize: 12.6,
                color: AltiroColors.muted,
                fontWeight: FontWeight.w600,
              ),
            )
          else
            for (final item in _basket)
              _CartItemCard(
                key: ValueKey('${item.productId}-${item.personIndex}'),
                guestLabel: _guestLabel(item.personIndex),
                item: item,
                onDecrement: () =>
                    _changeQty(item.productId, item.personIndex, -1),
                onIncrement: () =>
                    _changeQty(item.productId, item.personIndex, 1),
                onNoteChanged: (note) =>
                    _updateNote(item.productId, item.personIndex, note),
              ),

          const SizedBox(height: 12),

          // Total
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total',
                style: GoogleFonts.nunito(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: AltiroColors.ink,
                ),
              ),
              Text(
                formatClp(_subtotalClp),
                style: GoogleFonts.nunito(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: AltiroColors.primaryDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Botón continuar a reserva y pago
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              key: const Key('continue-checkout-btn'),
              onPressed: (_basket.isEmpty || !r.available)
                  ? null
                  : () {
                      widget.onContinueToCheckout(
                        MenuCheckoutPayload(
                          restaurant: r,
                          partySize: _partySize,
                          guestNames: List<String>.from(_guestNames),
                          items: List<CartItem>.from(_basket),
                        ),
                      );
                    },
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: const Text('Continuar a reserva y pago'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewsCollapsible extends StatelessWidget {
  const _ReviewsCollapsible({
    required this.restaurant,
    required this.expanded,
    required this.onToggle,
  });

  final RestaurantSummary restaurant;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final reviews = restaurant.reviews;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (reviews.isNotEmpty)
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: '★ ${restaurant.formattedRating} ',
                  style: GoogleFonts.nunito(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: AltiroColors.starGreen,
                  ),
                ),
                TextSpan(
                  text: '(${reviews.length} reseñas)',
                  style: GoogleFonts.nunito(
                    fontSize: 12.3,
                    color: AltiroColors.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          )
        else
          Text(
            '☆☆☆☆☆ · Sin valoraciones todavía',
            style: GoogleFonts.nunito(fontSize: 12.3, color: AltiroColors.muted),
          ),
        const SizedBox(height: 7),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: const Color(0xFFF5F9F6),
            borderRadius: BorderRadius.circular(AltiroRadii.md),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: onToggle,
                borderRadius: BorderRadius.circular(AltiroRadii.md),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 9,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '★ Valoraciones y respuestas (${reviews.length})',
                          style: GoogleFonts.nunito(
                            fontSize: 12.8,
                            fontWeight: FontWeight.w900,
                            color: AltiroColors.primaryDark,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        expanded
                            ? Icons.keyboard_arrow_up
                            : Icons.keyboard_arrow_down,
                        size: 18,
                        color: AltiroColors.primaryDark,
                      ),
                    ],
                  ),
                ),
              ),
              if (expanded)
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                  child: reviews.isEmpty
                      ? Text(
                          'Aún no hay reseñas.',
                          style: GoogleFonts.nunito(
                            fontSize: 12.4,
                            color: AltiroColors.muted,
                          ),
                        )
                      : Column(
                          children: [
                            for (final rev in reviews)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                decoration: const BoxDecoration(
                                  border: Border(
                                    top: BorderSide(color: Color(0xFFDBE9DD)),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          rev.author,
                                          style: GoogleFonts.nunito(
                                            fontSize: 12.6,
                                            fontWeight: FontWeight.w900,
                                            color: AltiroColors.ink,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          '★' * rev.stars,
                                          style: GoogleFonts.nunito(
                                            fontSize: 12.4,
                                            fontWeight: FontWeight.w900,
                                            color: AltiroColors.starGreen,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      rev.text,
                                      style: GoogleFonts.nunito(
                                        fontSize: 12.5,
                                        color: AltiroColors.ink,
                                      ),
                                    ),
                                    if (rev.reply.isNotEmpty)
                                      Container(
                                        width: double.infinity,
                                        margin: const EdgeInsets.only(top: 7),
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFEDF7EF),
                                          borderRadius: BorderRadius.circular(8),
                                          border: const Border(
                                            left: BorderSide(
                                              color: AltiroColors.primary,
                                              width: 3,
                                            ),
                                          ),
                                        ),
                                        child: Text(
                                          'Respuesta de ${restaurant.name}: ${rev.reply}',
                                          style: GoogleFonts.nunito(
                                            fontSize: 12.2,
                                            color: AltiroColors.ink,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.product,
    required this.restaurantAvailable,
    required this.partySize,
    required this.selectedGuestIndex,
    required this.guestLabelBuilder,
    required this.onGuestChanged,
    required this.onAdd,
  });

  final MenuItemSummary product;
  final bool restaurantAvailable;
  final int partySize;
  final int selectedGuestIndex;
  final String Function(int) guestLabelBuilder;
  final ValueChanged<int> onGuestChanged;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4.5),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AltiroRadii.notice),
        border: Border.all(color: AltiroColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${product.emoji} ${product.name}',
                      style: GoogleFonts.nunito(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: AltiroColors.ink,
                      ),
                    ),
                    Text(
                      product.category,
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        color: AltiroColors.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                formatClp(product.priceClp),
                style: GoogleFonts.nunito(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w900,
                  color: AltiroColors.primaryDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (partySize > 1) ...[
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: selectedGuestIndex,
                    decoration: const InputDecoration(
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                    ),
                    items: List.generate(
                      partySize,
                      (i) => DropdownMenuItem<int>(
                        value: i,
                        child: Text(
                          guestLabelBuilder(i),
                          style: GoogleFonts.nunito(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    onChanged: (v) {
                      if (v != null) onGuestChanged(v);
                    },
                  ),
                ),
                const SizedBox(width: 8),
              ] else
                const Spacer(),
              ElevatedButton(
                key: Key('add-product-${product.id}'),
                onPressed: restaurantAvailable ? onAdd : null,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  textStyle: GoogleFonts.nunito(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                child: const Text('+ Agregar'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CartItemCard extends StatelessWidget {
  const _CartItemCard({
    super.key,
    required this.guestLabel,
    required this.item,
    required this.onDecrement,
    required this.onIncrement,
    required this.onNoteChanged,
  });

  final String guestLabel;
  final CartItem item;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final ValueChanged<String> onNoteChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4.5),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AltiroRadii.notice),
        border: Border.all(color: const Color(0xFFD9E7DC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      guestLabel,
                      style: GoogleFonts.nunito(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w900,
                        color: AltiroColors.ink,
                      ),
                    ),
                    Text(
                      '${item.name} · ${formatClp(item.lineTotalClp)}',
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        color: AltiroColors.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _QtyButton(label: '−', onPressed: onDecrement),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 9),
                    child: Text(
                      '${item.quantity}',
                      style: GoogleFonts.nunito(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  _QtyButton(label: '+', onPressed: onIncrement),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextFormField(
            initialValue: item.note,
            onChanged: onNoteChanged,
            style: GoogleFonts.nunito(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
            decoration: const InputDecoration(
              hintText: 'Observación (ej.: sin cebolla)',
              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            ),
          ),
        ],
      ),
    );
  }
}

class _QtyButton extends StatelessWidget {
  const _QtyButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: GoogleFonts.nunito(
          fontSize: 13,
          fontWeight: FontWeight.w900,
        ),
      ),
      child: Text(label),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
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
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AltiroRadii.chip),
            border: Border.all(
              color: active ? AltiroColors.primary : AltiroColors.chipBorder,
            ),
          ),
          child: Text(
            label,
            style: GoogleFonts.nunito(
              fontSize: 11.8,
              fontWeight: FontWeight.w900,
              color: active ? Colors.white : AltiroColors.primaryDark,
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniOutlineButton extends StatelessWidget {
  const _MiniOutlineButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: GoogleFonts.nunito(
          fontSize: 12,
          fontWeight: FontWeight.w900,
        ),
      ),
      child: Text(label),
    );
  }
}
