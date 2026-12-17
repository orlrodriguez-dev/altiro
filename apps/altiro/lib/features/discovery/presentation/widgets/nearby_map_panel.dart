import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/altiro_pill.dart';
import '../../../../theme/altiro_tokens.dart';
import '../../domain/restaurant_model.dart';

/// Vista de mapa de cercanía equivalente a `nearbyMapView()` del HTML V5.2.
/// En el hito de integraciones se reemplazará el lienzo por Google Maps + GPS real.
class NearbyMapPanel extends StatelessWidget {
  const NearbyMapPanel({
    super.key,
    required this.restaurants,
    required this.selectedId,
    required this.locationAuthorized,
    required this.onSelectRestaurant,
    required this.onOpenMenu,
    required this.onOpenRoute,
  });

  final List<RestaurantSummary> restaurants;
  final String selectedId;
  final bool locationAuthorized;
  final ValueChanged<String> onSelectRestaurant;
  final ValueChanged<RestaurantSummary> onOpenMenu;
  final ValueChanged<RestaurantSummary> onOpenRoute;

  @override
  Widget build(BuildContext context) {
    if (restaurants.isEmpty) {
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(vertical: 10),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AltiroRadii.card),
          border: Border.all(color: const Color(0xFFC5D8CA)),
        ),
        child: Text(
          'No hay restaurantes que coincidan con la búsqueda. Prueba con otra comida.',
          style: GoogleFonts.nunito(
            fontSize: 13,
            color: AltiroColors.muted,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }

    final selected = restaurants.firstWhere(
      (r) => r.id == selectedId,
      orElse: () => restaurants.first,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // .nearby-map (aspect-ratio 420 / 285)
        Container(
          margin: const EdgeInsets.only(top: 6, bottom: 8),
          decoration: BoxDecoration(
            color: AltiroColors.mapBg,
            borderRadius: BorderRadius.circular(AltiroRadii.map),
            border: Border.all(color: AltiroColors.mapBorder),
          ),
          clipBehavior: Clip.antiAlias,
          child: AspectRatio(
            aspectRatio: 420 / 285,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final w = constraints.maxWidth;
                final h = constraints.maxHeight;
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _MapCanvasPainter(
                          targetX: selected.mapX,
                          targetY: selected.mapY,
                        ),
                      ),
                    ),
                    // Etiqueta "Mi ubicación"
                    Positioned(
                      left: w * (18 / 420),
                      top: h * (252 / 285),
                      child: Text(
                        locationAuthorized ? 'Mi ubicación' : 'Zona manual',
                        style: GoogleFonts.nunito(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: AltiroColors.ink,
                        ),
                      ),
                    ),
                    // Marcadores de restaurantes
                    for (final r in restaurants)
                      Positioned(
                        left: (w * r.mapX) - 17,
                        top: (h * r.mapY) - 28,
                        child: _MapPinButton(
                          emoji: r.emoji,
                          name: r.name,
                          selected: r.id == selected.id,
                          onTap: () => onSelectRestaurant(r.id),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
        // .map-legend
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              _LegendItem(
                color: AltiroColors.primaryDark,
                label: locationAuthorized
                    ? 'Mi ubicación'
                    : 'Ubicación manual',
              ),
              const _LegendItem(
                color: AltiroColors.accentCoral,
                label: 'Ruta estimada',
              ),
            ],
          ),
        ),
        // .map-rest-card.current
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: AltiroColors.mapCardCurrentBg,
            borderRadius: BorderRadius.circular(AltiroRadii.notice),
            border: Border.all(color: AltiroColors.primary),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${selected.emoji} ${selected.name}',
                      style: GoogleFonts.nunito(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                        color: AltiroColors.ink,
                      ),
                    ),
                  ),
                  AltiroPill(
                    label: selected.available ? 'Disponible' : 'Pausado',
                    variant: selected.available
                        ? AltiroPillVariant.green
                        : AltiroPillVariant.red,
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                '${selected.blocksApprox} cuadras aprox. · ${selected.distanceMin} min · ${selected.type}',
                style: GoogleFonts.nunito(
                  fontSize: 12,
                  color: AltiroColors.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 3),
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: '★ ${selected.formattedRating} ',
                      style: GoogleFonts.nunito(
                        fontSize: 13.2,
                        fontWeight: FontWeight.w900,
                        color: AltiroColors.starGreen,
                      ),
                    ),
                    TextSpan(
                      text: '(${selected.reviews.length} reseñas)',
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        color: AltiroColors.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                children: [
                  ElevatedButton(
                    onPressed: selected.available
                        ? () => onOpenMenu(selected)
                        : null,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: GoogleFonts.nunito(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    child: const Text('Ver menú'),
                  ),
                  OutlinedButton(
                    onPressed: () => onOpenRoute(selected),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: GoogleFonts.nunito(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    child: const Text('Ver ruta'),
                  ),
                ],
              ),
            ],
          ),
        ),
        Text(
          'Toca un marcador para cambiar de restaurante. Google Maps y GPS real se conectarán en el siguiente hito.',
          style: GoogleFonts.nunito(
            fontSize: 12.2,
            color: AltiroColors.muted,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}

class _MapPinButton extends StatelessWidget {
  const _MapPinButton({
    required this.emoji,
    required this.name,
    required this.selected,
    required this.onTap,
  });

  final String emoji;
  final String name;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: name,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: AnimatedScale(
            scale: selected ? 1.12 : 1.0,
            duration: const Duration(milliseconds: 160),
            child: Container(
              height: 34,
              constraints: const BoxConstraints(minWidth: 34),
              padding: const EdgeInsets.symmetric(horizontal: 7),
              decoration: BoxDecoration(
                color: selected
                    ? AltiroColors.accentCoral
                    : AltiroColors.primary,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(17),
                  topRight: Radius.circular(17),
                  bottomRight: Radius.circular(17),
                  bottomLeft: Radius.circular(4),
                ),
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x66294A35),
                    blurRadius: 7,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Text(emoji, style: const TextStyle(fontSize: 15)),
            ),
          ),
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: GoogleFonts.nunito(
            fontSize: 11.2,
            fontWeight: FontWeight.w800,
            color: AltiroColors.muted,
          ),
        ),
      ],
    );
  }
}

class _MapCanvasPainter extends CustomPainter {
  const _MapCanvasPainter({required this.targetX, required this.targetY});

  final double targetX;
  final double targetY;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 420;
    final sy = size.height / 285;

    // Fondo
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = AltiroColors.mapBg,
    );

    // Manzanas verdes
    final blockPaint = Paint()..color = AltiroColors.mapBlock;
    final blocks = [
      Rect.fromLTWH(28 * sx, 24 * sy, 64 * sx, 55 * sy),
      Rect.fromLTWH(213 * sx, 25 * sy, 85 * sx, 45 * sy),
      Rect.fromLTWH(330 * sx, 204 * sy, 58 * sx, 46 * sy),
      Rect.fromLTWH(190 * sx, 162 * sy, 65 * sx, 40 * sy),
    ];
    for (final rect in blocks) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(8)),
        blockPaint,
      );
    }

    // Calles blancas
    final roadPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 13 * sx
      ..style = PaintingStyle.stroke;

    for (final y in [45, 115, 180, 248]) {
      canvas.drawLine(
        Offset(15 * sx, y * sy),
        Offset(405 * sx, y * sy),
        roadPaint,
      );
    }
    for (final x in [55, 155, 255, 355]) {
      canvas.drawLine(
        Offset(x * sx, 10 * sy),
        Offset(x * sx, 275 * sy),
        roadPaint,
      );
    }

    // Ruta punteada coral desde usuario (67, 240) hasta restaurante seleccionado
    final userOffset = Offset(67 * sx, 240 * sy);
    final cornerOffset = Offset(targetX * size.width, userOffset.dy);
    final destOffset = Offset(targetX * size.width, targetY * size.height);

    final routePaint = Paint()
      ..color = AltiroColors.accentCoral
      ..strokeWidth = 5 * sx
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    _drawDashedLine(canvas, userOffset, cornerOffset, routePaint);
    _drawDashedLine(canvas, cornerOffset, destOffset, routePaint);

    // Punto del usuario
    canvas.drawCircle(
      userOffset,
      11 * sx,
      Paint()..color = AltiroColors.primaryDark,
    );
    canvas.drawCircle(
      userOffset,
      11 * sx,
      Paint()
        ..color = Colors.white
        ..strokeWidth = 3.5 * sx
        ..style = PaintingStyle.stroke,
    );
  }

  void _drawDashedLine(Canvas canvas, Offset start, Offset end, Paint paint) {
    final total = (end - start).distance;
    if (total == 0) return;
    final dir = (end - start) / total;
    const dash = 9.0;
    const gap = 7.0;
    double dist = 0;
    while (dist < total) {
      final next = (dist + dash).clamp(0.0, total);
      canvas.drawLine(start + dir * dist, start + dir * next, paint);
      dist += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _MapCanvasPainter oldDelegate) {
    return oldDelegate.targetX != targetX || oldDelegate.targetY != targetY;
  }
}
