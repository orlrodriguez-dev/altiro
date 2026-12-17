import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Tokens visuales de altiro Partners fieles a `.partner-sidebar`, `.partner-main`,
/// `.metric`, `.card` y Figura D2 del informe.
abstract final class PartnersColors {
  static const Color sidebarBg = Color(0xFF21332A);
  static const Color sidebarActive = Color(0xFF3D6950);
  static const Color sidebarText = Color(0xFFC8DBCC);

  static const Color primary = Color(0xFF369C4A);
  static const Color primaryDark = Color(0xFF216B37);
  static const Color accentCoral = Color(0xFFF0442D);

  static const Color ink = Color(0xFF26313A);
  static const Color muted = Color(0xFF6A7B76);
  static const Color line = Color(0xFFE1EAE4);
  static const Color mainBg = Color(0xFFFBFDFB);
  static const Color softGreen = Color(0xFFEAF5ED);
  static const Color noticeBg = Color(0xFFF0F7F0);
  static const Color noticeText = Color(0xFF3E6C48);
  static const Color warningBg = Color(0xFFFFF5E8);
  static const Color warningText = Color(0xFF956C2B);

  static const Color pillAmberBg = Color(0xFFFFF2DA);
  static const Color pillAmberText = Color(0xFFA16B13);
  static const Color pillRedBg = Color(0xFFFFEBE7);
  static const Color pillRedText = Color(0xFFB84431);

  static const LinearGradient pageGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFE8F4EB), Color(0xFFF8FAF8), Color(0xFFFFF5F0)],
    stops: [0.0, 0.4, 1.0],
  );
}

abstract final class PartnersTheme {
  static ThemeData light() {
    return ThemeData(
      useMaterial3: true,
      fontFamily: GoogleFonts.nunito().fontFamily,
      scaffoldBackgroundColor: PartnersColors.mainBg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: PartnersColors.primary,
        primary: PartnersColors.primary,
        onPrimary: Colors.white,
        secondary: PartnersColors.primaryDark,
        error: PartnersColors.accentCoral,
        surface: Colors.white,
        onSurface: PartnersColors.ink,
      ),
      dividerColor: PartnersColors.line,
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
          borderSide: const BorderSide(
            color: PartnersColors.primary,
            width: 1.6,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: PartnersColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          textStyle: GoogleFonts.nunito(
            fontWeight: FontWeight.w900,
            fontSize: 13,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: PartnersColors.primaryDark,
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
