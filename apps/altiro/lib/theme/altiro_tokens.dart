import 'package:material_ui/material_ui.dart';

/// Tokens visuales extraídos del prototipo HTML V5.2 y la Guía de Desarrollo V2.0.
abstract final class AltiroColors {
  // Colores de marca (--g, --gd, --r)
  static const Color primary = Color(0xFF369C4A);
  static const Color primaryDark = Color(0xFF216B37);
  static const Color accentCoral = Color(0xFFF0442D);

  // Texto y líneas (--ink, --muted, --line)
  static const Color ink = Color(0xFF26313A);
  static const Color muted = Color(0xFF6A7B76);
  static const Color line = Color(0xFFE1EAE4);

  // Superficies (--bg, --soft, .phone-content)
  static const Color background = Color(0xFFF5F8F5);
  static const Color surface = Colors.white;
  static const Color surfaceContent = Color(0xFFFAFCFB);
  static const Color soft = Color(0xFFEAF5ED);

  // Gradiente de fondo general (body)
  static const Color bgGradStart = Color(0xFFE8F4EB);
  static const Color bgGradMid = Color(0xFFF8FAF8);
  static const Color bgGradEnd = Color(0xFFFFF5F0);

  // Pills, avisos y badges
  static const Color pillAmberBg = Color(0xFFFFF2DA);
  static const Color pillAmberText = Color(0xFFA16B13);
  static const Color pillRedBg = Color(0xFFFFEBE7);
  static const Color pillRedText = Color(0xFFB84431);

  static const Color noticeBg = Color(0xFFF0F7F0);
  static const Color noticeText = Color(0xFF3E6C48);
  static const Color warningBg = Color(0xFFFFF5E8);
  static const Color warningText = Color(0xFF956C2B);

  // Controles e inputs
  static const Color inputBorder = Color(0xFFCFDED4);
  static const Color outlineButtonBorder = Color(0xFFBCD8C4);
  static const Color chipBorder = Color(0xFFBCDAC7);
  static const Color viewSwitchBg = Color(0xFFEDF5EE);
  static const Color viewSwitchBorder = Color(0xFFDCE9DF);
  static const Color navInactive = Color(0xFF71827B);

  // Tarjetas y mapa
  static const Color emojiBgStart = Color(0xFFF6F0D8);
  static const Color emojiBgEnd = Color(0xFFE9F7ED);
  static const Color starGreen = Color(0xFF2B8746);
  static const Color mapBg = Color(0xFFE8F1E8);
  static const Color mapBlock = Color(0xFFD2E7D7);
  static const Color mapBorder = Color(0xFFD2E2D7);
  static const Color mapCardCurrentBg = Color(0xFFF2FAF4);

  static const LinearGradient pageBackgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [bgGradStart, bgGradMid, bgGradEnd],
    stops: [0.0, 0.4, 1.0],
  );

  static const LinearGradient foodEmojiGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [emojiBgStart, emojiBgEnd],
  );
}

abstract final class AltiroRadii {
  static const double xs = 7;
  static const double sm = 9;
  static const double md = 10;
  static const double button = 11;
  static const double notice = 12;
  static const double card = 13;
  static const double map = 15;
  static const double cardLg = 17;
  static const double chip = 20;
  static const double pill = 99;
}

abstract final class AltiroSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double content = 14;
  static const double lg = 16;
  static const double xl = 24;
}
