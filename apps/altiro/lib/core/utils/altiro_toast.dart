import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/altiro_tokens.dart';

/// Muestra un aviso flotante estilizado igual a `.toast` del HTML V5.2.
void showAltiroToast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.nunito(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
        backgroundColor: const Color(0xFF23372A),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AltiroRadii.notice),
        ),
        duration: const Duration(seconds: 3),
      ),
    );
}
