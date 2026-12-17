import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Tokens visuales de altiro KDS (Guía V2.0, Figura D3 y CSS V5.2).
abstract final class KdsColors {
  static const Color headerDark = Color(0xFF1F4D30);
  static const Color headerSubtle = Color(0xFFCAE4D2);
  static const Color primary = Color(0xFF369C4A);
  static const Color primaryDark = Color(0xFF216B37);
  static const Color charcoal = Color(0xFF263B34);
  static const Color accentCoral = Color(0xFFF0442D);

  static const Color ink = Color(0xFF26313A);
  static const Color muted = Color(0xFF6A7B76);
  static const Color line = Color(0xFFE1EAE4);
  static const Color background = Color(0xFFF8FBF9);
  static const Color ticketHeaderBg = Color(0xFFE9F4ED);
  static const Color guestBoxBg = Color(0xFFF5F9F6);
  static const Color guestBoxBorder = Color(0xFFD9E7DC);

  static const Color softGreen = Color(0xFFEAF5ED);
  static const Color pillAmberBg = Color(0xFFFFF2DA);
  static const Color pillAmberText = Color(0xFFA16B13);
  static const Color pillRedBg = Color(0xFFFFEBE7);
  static const Color pillRedText = Color(0xFFB84431);
  static const Color pillGrayBg = Color(0xFFF0F3EF);
  static const Color pillGrayText = Color(0xFF566963);

  static const LinearGradient pageGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFE8F4EB), Color(0xFFF8FAF8), Color(0xFFFFF5F0)],
    stops: [0.0, 0.4, 1.0],
  );
}

abstract final class KdsTheme {
  static ThemeData light() {
    return ThemeData(
      useMaterial3: true,
      fontFamily: GoogleFonts.nunito().fontFamily,
      scaffoldBackgroundColor: KdsColors.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: KdsColors.primary,
        primary: KdsColors.primary,
        onPrimary: Colors.white,
        secondary: KdsColors.headerDark,
        error: KdsColors.accentCoral,
        surface: Colors.white,
        onSurface: KdsColors.ink,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 11,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFCFDED4)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFCFDED4)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: KdsColors.primary, width: 1.6),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: KdsColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          textStyle: GoogleFonts.nunito(
            fontWeight: FontWeight.w900,
            fontSize: 13.5,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: KdsColors.primaryDark,
          side: const BorderSide(color: Color(0xFFBCD8C4)),
          textStyle: GoogleFonts.nunito(
            fontWeight: FontWeight.w900,
            fontSize: 13,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
        ),
      ),
    );
  }
}
