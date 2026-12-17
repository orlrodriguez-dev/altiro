import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/altiro_pill.dart';
import '../../../../theme/altiro_tokens.dart';
import '../../domain/restaurant_model.dart';

/// Tarjeta de restaurante equivalente a `.restaurant` del HTML V5.2.
class RestaurantCard extends StatelessWidget {
  const RestaurantCard({
    super.key,
    required this.restaurant,
    required this.onOpenMenu,
    required this.onOpenMap,
    required this.onShare,
  });

  final RestaurantSummary restaurant;
  final VoidCallback onOpenMenu;
  final VoidCallback onOpenMap;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final reviewCount = restaurant.reviews.length;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4.5),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AltiroRadii.card),
        border: Border.all(color: AltiroColors.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // .food-emoji (58x58, gradiente cálido-menta)
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              gradient: AltiroColors.foodEmojiGradient,
              borderRadius: BorderRadius.circular(AltiroRadii.md),
            ),
            alignment: Alignment.center,
            child: Text(
              restaurant.emoji,
              style: const TextStyle(fontSize: 30, height: 1.0),
            ),
          ),
          const SizedBox(width: 10),
          // .rest-main
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      restaurant.name,
                      style: GoogleFonts.nunito(
                        fontSize: 14.4,
                        fontWeight: FontWeight.w900,
                        color: AltiroColors.ink,
                        height: 1.2,
                      ),
                    ),
                    if (restaurant.sponsored && restaurant.available)
                      const AltiroSponsoredBadge(),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${restaurant.type} · ${restaurant.blocksApprox} cuadras aprox. · ${restaurant.distanceMin} min',
                  style: GoogleFonts.nunito(
                    fontSize: 12.1,
                    color: AltiroColors.muted,
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 3),
                if (reviewCount > 0)
                  RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: '★ ${restaurant.formattedRating} ',
                          style: GoogleFonts.nunito(
                            fontSize: 13.4,
                            fontWeight: FontWeight.w900,
                            color: AltiroColors.starGreen,
                            letterSpacing: 0.4,
                          ),
                        ),
                        TextSpan(
                          text: '($reviewCount reseñas)',
                          style: GoogleFonts.nunito(
                            fontSize: 12.2,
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
                    style: GoogleFonts.nunito(
                      fontSize: 12.2,
                      color: AltiroColors.muted,
                    ),
                  ),
                const SizedBox(height: 5),
                AltiroPill(
                  label: restaurant.available
                      ? 'Acepta pedidos'
                      : 'Pedidos pausados',
                  variant: restaurant.available
                      ? AltiroPillVariant.green
                      : AltiroPillVariant.red,
                ),
                const SizedBox(height: 7),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _TinyActionButton(
                      label: 'Ver menú',
                      primary: true,
                      onPressed: restaurant.available ? onOpenMenu : null,
                    ),
                    _TinyActionButton(
                      label: 'Mapa',
                      primary: false,
                      onPressed: onOpenMap,
                    ),
                    _TinyActionButton(
                      label: '↗',
                      primary: false,
                      tooltip: 'Compartir restaurante',
                      onPressed: onShare,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TinyActionButton extends StatelessWidget {
  const _TinyActionButton({
    required this.label,
    required this.primary,
    required this.onPressed,
    this.tooltip,
  });

  final String label;
  final bool primary;
  final VoidCallback? onPressed;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final button = primary
        ? ElevatedButton(
            onPressed: onPressed,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: GoogleFonts.nunito(
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AltiroRadii.button),
              ),
            ),
            child: Text(label),
          )
        : OutlinedButton(
            onPressed: onPressed,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: GoogleFonts.nunito(
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AltiroRadii.button),
              ),
            ),
            child: Text(label),
          );

    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: button);
    }
    return button;
  }
}
