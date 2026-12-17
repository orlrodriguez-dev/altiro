import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'altiro_tokens.dart';

/// Tema principal de altiro usando Nunito vía google_fonts y tokens V5.2.
abstract final class AltiroTheme {
  static ThemeData light() {
    final baseTextTheme = GoogleFonts.nunitoTextTheme();

    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AltiroColors.surfaceContent,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AltiroColors.primary,
        primary: AltiroColors.primary,
        onPrimary: Colors.white,
        secondary: AltiroColors.primaryDark,
        error: AltiroColors.accentCoral,
        surface: AltiroColors.surface,
        onSurface: AltiroColors.ink,
      ),
      textTheme: baseTextTheme.apply(
        bodyColor: AltiroColors.ink,
        displayColor: AltiroColors.ink,
      ),
      dividerColor: AltiroColors.line,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 11,
        ),
        hintStyle: GoogleFonts.nunito(
          fontSize: 13.5,
          color: AltiroColors.muted,
          fontWeight: FontWeight.w600,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AltiroRadii.md),
          borderSide: const BorderSide(color: AltiroColors.inputBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AltiroRadii.md),
          borderSide: const BorderSide(color: AltiroColors.inputBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AltiroRadii.md),
          borderSide: const BorderSide(
            color: AltiroColors.primary,
            width: 1.6,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AltiroColors.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AltiroColors.primary.withValues(alpha: 0.42),
          disabledForegroundColor: Colors.white,
          elevation: 0,
          textStyle: GoogleFonts.nunito(
            fontWeight: FontWeight.w900,
            fontSize: 13,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AltiroRadii.button),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: AltiroColors.primaryDark,
          side: const BorderSide(color: AltiroColors.outlineButtonBorder),
          textStyle: GoogleFonts.nunito(
            fontWeight: FontWeight.w900,
            fontSize: 13,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AltiroRadii.button),
          ),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AltiroColors.primary;
          }
          return Colors.white;
        }),
        side: const BorderSide(color: AltiroColors.outlineButtonBorder, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
    );
  }
}
