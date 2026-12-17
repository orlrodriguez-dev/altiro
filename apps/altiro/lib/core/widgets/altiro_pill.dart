import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/altiro_tokens.dart';

enum AltiroPillVariant { green, amber, red }

/// Equivalente a `.pill`, `.pill.amber` y `.pill.red` del HTML V5.2.
class AltiroPill extends StatelessWidget {
  const AltiroPill({
    super.key,
    required this.label,
    this.variant = AltiroPillVariant.green,
  });

  final String label;
  final AltiroPillVariant variant;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg) = switch (variant) {
      AltiroPillVariant.green => (AltiroColors.soft, AltiroColors.primaryDark),
      AltiroPillVariant.amber => (
          AltiroColors.pillAmberBg,
          AltiroColors.pillAmberText,
        ),
      AltiroPillVariant.red => (
          AltiroColors.pillRedBg,
          AltiroColors.pillRedText,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AltiroRadii.pill),
      ),
      child: Text(
        label,
        style: GoogleFonts.nunito(
          fontSize: 11,
          fontWeight: FontWeight.w900,
          color: fg,
          height: 1.15,
        ),
      ),
    );
  }
}

/// Equivalente a `.badge-premium` (`★ Patrocinado`).
class AltiroSponsoredBadge extends StatelessWidget {
  const AltiroSponsoredBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: AltiroColors.soft,
        borderRadius: BorderRadius.circular(AltiroRadii.xs),
      ),
      child: Text(
        '★ Patrocinado',
        style: GoogleFonts.nunito(
          fontSize: 10.7,
          fontWeight: FontWeight.w900,
          color: AltiroColors.primaryDark,
          height: 1.1,
        ),
      ),
    );
  }
}
