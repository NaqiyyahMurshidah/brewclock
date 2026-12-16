// ============================================================
//  BrewClock colours: THE place to change how the app looks.
// ============================================================
//
// Two palettes in the same coffee family:
//   - day:   a soft "latte" look (cream background, caramel accents)
//   - night: a soft "mocha" look (warm brown, pastel caramel accents)
//
// Screens never use hex codes. They use AppColors.card,
// AppColors.accent, AppColors.textPrimary... which return the colour from
// the palette in use. Change a colour below and every screen follows.
//
// Day / Night / Match phone is chosen in Profile > Appearance
// (see theme_controller.dart).

import 'package:flutter/material.dart';

/// Every colour role the app uses.
class BrewPalette {
  final Brightness brightness;

  // Surfaces, from back to front
  final Color background; // behind everything
  final Color card; // cards
  final Color cardRaised; // boxes inside cards, chips, input fields
  final Color elevated; // bottom navigation bar and bottom sheets
  final Color border; // outlines, progress-bar tracks

  // Text and icons
  final Color textPrimary; // titles, main numbers
  final Color textSecondary; // normal body text
  final Color textMuted; // labels, hints, captions

  // Brand
  final Color accent; // caramel: buttons, highlights, caffeine
  final Color accentDeep; // a deeper caramel
  final Color onAccent; // text/icons drawn ON an accent button

  // Meaning
  final Color sleep; // anything about sleep
  final Color success; // good / on track
  final Color warning; // careful
  final Color danger; // errors, log out

  const BrewPalette({
    required this.brightness,
    required this.background,
    required this.card,
    required this.cardRaised,
    required this.elevated,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.accentDeep,
    required this.onAccent,
    required this.sleep,
    required this.success,
    required this.warning,
    required this.danger,
  });
}

class AppColors {
  AppColors._();

  /// ☀️ Day: a light beige background with stronger peach cards, so the
  /// cards stand out. Text and accents are dark enough to read on them.
  static const BrewPalette day = BrewPalette(
    brightness: Brightness.light,
    background: Color(0xFFF4E6D8), // light beige
    card: Color(0xFFF2C9AB), // peach
    cardRaised: Color(0xFFE8B793), // deeper peach (boxes inside cards)
    elevated: Color(0xFFF8E9DC), // light peach (sheets, bottom bar)
    border: Color(0xFFC9A283),
    textPrimary: Color(0xFF3D2E26), // espresso
    textSecondary: Color(0xFF55433A),
    textMuted: Color(0xFF654F41),
    accent: Color(0xFF8F5D36), // caramel
    accentDeep: Color(0xFF734726),
    onAccent: Color(0xFFFFF6EE), // cream text on caramel buttons
    sleep: Color(0xFF386F9C), // soft blue
    success: Color(0xFF3D7046), // sage
    warning: Color(0xFFA65420), // apricot
    danger: Color(0xFFB34A46), // rose
  );

  /// 🌙 Night: mocha. Softer, warmer browns than before, with pastel
  /// accents.
  static const BrewPalette night = BrewPalette(
    brightness: Brightness.dark,
    background: Color(0xFF2E2622), // warm mocha
    card: Color(0xFF3E332D),
    cardRaised: Color(0xFF4D4038),
    elevated: Color(0xFF372D28),
    border: Color(0xFF66574C),
    textPrimary: Color(0xFFFBF5EF), // milk
    textSecondary: Color(0xFFE3D5CA),
    textMuted: Color(0xFFBBA899),
    accent: Color(0xFFEECBA3), // pastel caramel
    accentDeep: Color(0xFFC9A27E),
    onAccent: Color(0xFF3A2C24), // espresso text on caramel buttons
    sleep: Color(0xFFA9D4F5), // pastel sky
    success: Color(0xFFAEDDB3), // pastel mint
    warning: Color(0xFFF6AE88), // pastel peach
    danger: Color(0xFFF4A3A0), // pastel rose
  );

  static BrewPalette _current = night;

  /// The palette in use right now.
  static BrewPalette get current => _current;

  /// Called by the app when Day/Night changes (see main.dart).
  static void use(Brightness brightness) {
    _current = brightness == Brightness.dark ? night : day;
  }

  static bool get isDark => _current.brightness == Brightness.dark;

  // Short names used by the screens
  static Color get background => _current.background;
  static Color get card => _current.card;
  static Color get cardRaised => _current.cardRaised;
  static Color get elevated => _current.elevated;
  static Color get border => _current.border;
  static Color get textPrimary => _current.textPrimary;
  static Color get textSecondary => _current.textSecondary;
  static Color get textMuted => _current.textMuted;
  static Color get accent => _current.accent;
  static Color get accentDeep => _current.accentDeep;
  static Color get onAccent => _current.onAccent;
  static Color get sleep => _current.sleep;
  static Color get success => _current.success;
  static Color get warning => _current.warning;
  static Color get danger => _current.danger;

  /// Faint lines (grids, dividers): the text colour, mostly see-through.
  static Color faint(double alpha) =>
      _current.textPrimary.withValues(alpha: alpha);
}
