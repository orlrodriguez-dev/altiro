import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/altiro_tokens.dart';

/// Isotipo + marca "altiro" en Nunito Black y minúsculas (regla de marca V2.0).
class AltiroBrandLogo extends StatelessWidget {
  const AltiroBrandLogo({
    super.key,
    this.logoSize = 33,
    this.fontSize = 21,
  });

  final double logoSize;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          'assets/images/altiro_logo.png',
          width: logoSize,
          height: logoSize,
          fit: BoxFit.contain,
          semanticLabel: 'Isotipo de altiro',
        ),
        const SizedBox(width: 8),
        Text(
          'altiro',
          style: GoogleFonts.nunito(
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            color: AltiroColors.primaryDark,
            height: 1.0,
            letterSpacing: -0.4,
          ),
        ),
      ],
    );
  }
}
