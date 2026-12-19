// ============================================================
//  BrewClock colours: THE place to change how the app looks.
// ============================================================
//
// Two palettes in the same coffee family:
//   - day:   soft nude tones (ivory, sand, rosy cocoa accents)
//   - night: BrewClock's original dark coffee look (espresso, gold)
//
// Screens never use hex codes. They use AppColors.card,
// AppColors.accent, AppColors.textPrimary... which return the colour from
// the palette in use. Change a colour below and every screen follows.
//
// Day / Night / Match phone is chosen in Profile > Appearance
// (see theme_controller.dart).
//
// ------------------------------------------------------------
//  Design rules these palettes follow (checked by
//  test/design_rules_test.dart, so run `flutter test` after editing):
// ------------------------------------------------------------
//  1. Readable text (WCAG 2.2 AA, 1.4.3): every text colour (textPrimary,
//     textSecondary, textMuted, accent, sleep, success, warning, danger)
//     has at least 4.5:1 contrast on every surface (background, card,
//     cardRaised, elevated). These colours are also used for small labels.
//  2. Readable buttons: onAccent has at least 4.5:1 on accent.
//  3. Visible controls (WCAG 1.4.11): `outline` (input fields, radio
//     circles, tappable boxes) has at least 3:1 on the surfaces it sits on.
//     `border` is only for decoration (dividers, empty progress bars).
//  4. Nothing blends: card, elevated (sheets, bottom bar) and cardRaised
//     each stand apart from what they sit on (at least 1.15:1), and
//     cardRaised is lighter than card, in both modes.
//  5. 60-30-10: background ~60%, cards ~30%, accent ~10%. Keep accent for
//     what matters (buttons, highlights), not large areas.
//  6. Night mode: no pure black or pure white (they cause glare).
//  7. Colour is never the only signal: good/careful/error colours always
//     come with words or icons (WCAG 1.4.1).

import 'package:flutter/material.dart';

/// Every colour role the app uses.
class BrewPalette {
  final Brightness brightness;

  // Surfaces, from back to front
  final Color background; // behind everything
  final Color card; // cards
  final Color cardRaised; // boxes inside cards, chips, input fields
  final Color elevated; // bottom navigation bar and bottom sheets
  final Color border; // decoration only: dividers, progress-bar tracks
  final Color outline; // controls: input fields, radio circles (3:1)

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
    required this.outline,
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

  /// ☀️ Day: aesthetic nude. Ivory page, sand-nude cards, light ivory
  /// boxes and sheets, rosy cocoa accents.
  static const BrewPalette day = BrewPalette(
    brightness: Brightness.light,
    background: Color(0xFFEFE6DD), // ivory nude
    card: Color(0xFFE3CCBA), // sand nude
    cardRaised: Color(0xFFF7F1EA), // light ivory (boxes inside cards)
    elevated: Color(0xFFFBF8F4), // warm white (sheets, bottom bar)
    border: Color(0xFFCDB5A3),
    outline: Color(0xFF806B5B),
    textPrimary: Color(0xFF3B302A), // deep cocoa
    textSecondary: Color(0xFF574941),
    textMuted: Color(0xFF63544A),
    accent: Color(0xFF7A4B3A), // rosy cocoa
    accentDeep: Color(0xFF5E392B),
    onAccent: Color(0xFFFBF6F1), // ivory text on accent buttons
    sleep: Color(0xFF3A5A74), // dusty blue
    success: Color(0xFF4A5E3A), // olive sage
    warning: Color(0xFF85461C), // clay
    danger: Color(0xFF973A3A), // dusty red
  );

  /// 🌙 Night: BrewClock's original dark coffee colours. Only small nudges
  /// where the original broke a design rule (marked "nudged").
  static const BrewPalette night = BrewPalette(
    brightness: Brightness.dark,
    background: Color(0xFF1A1411), // espresso
    card: Color(0xFF30261F),
    cardRaised: Color(0xFF43312A), // nudged from 3A291F: stands out in cards
    elevated: Color(0xFF2F231C), // nudged from 2B1F19: bar stands out
    border: Color(0xFF4A3B31),
    outline: Color(0xFF9A8577), // nudged from 694B3B: fields visible
    textPrimary: Color(0xFFFFF8F2), // nudged from pure white: less glare
    textSecondary: Color(0xFFC1BCB8), // = original white 70%
    textMuted: Color(0xFFB8A99C),
    accent: Color(0xFFD8B17B), // gold
    accentDeep: Color(0xFFD8A15B),
    onAccent: Color(0xFF1A1411), // espresso text on gold buttons
    sleep: Color(0xFF00BCD4), // cyan
    success: Color(0xFF8FC98F),
    warning: Color(0xFFE0A86A),
    danger: Color(0xFFFFA8A8), // the original error pink (E65A4F too dark)
  );

  // Remember day/night, not the palette itself, so edits to the palettes
  // above show up with a hot reload.
  static Brightness _brightness = Brightness.dark;

  /// The palette in use right now.
  static BrewPalette get current =>
      _brightness == Brightness.dark ? night : day;

  /// Called by the app when Day/Night changes (see theme_controller.dart).
  static void use(Brightness brightness) {
    _brightness = brightness;
  }

  static bool get isDark => current.brightness == Brightness.dark;

  // Short names used by the screens
  static Color get background => current.background;
  static Color get card => current.card;
  static Color get cardRaised => current.cardRaised;
  static Color get elevated => current.elevated;
  static Color get border => current.border;
  static Color get outline => current.outline;
  static Color get textPrimary => current.textPrimary;
  static Color get textSecondary => current.textSecondary;
  static Color get textMuted => current.textMuted;
  static Color get accent => current.accent;
  static Color get accentDeep => current.accentDeep;
  static Color get onAccent => current.onAccent;
  static Color get sleep => current.sleep;
  static Color get success => current.success;
  static Color get warning => current.warning;
  static Color get danger => current.danger;

  /// Faint lines (grids, dividers): the text colour, mostly see-through.
  static Color faint(double alpha) =>
      current.textPrimary.withValues(alpha: alpha);
}
