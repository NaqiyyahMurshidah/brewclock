// Turns a palette from app_colors.dart into Flutter's ThemeData, so built-in
// widgets (time pickers, dialogs, snackbars, switches, text fields) match.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get day => _build(AppColors.day);
  static ThemeData get night => _build(AppColors.night);

  /// Dark status-bar icons on Day, light ones on Night.
  static SystemUiOverlayStyle overlayStyle(Brightness brightness) =>
      brightness == Brightness.dark
      ? SystemUiOverlayStyle.light
      : SystemUiOverlayStyle.dark;

  static ThemeData _build(BrewPalette p) {
    final ColorScheme scheme = ColorScheme(
      brightness: p.brightness,
      primary: p.accent,
      onPrimary: p.onAccent,
      secondary: p.sleep,
      onSecondary: p.onAccent,
      error: p.danger,
      onError: p.onAccent,
      surface: p.card,
      onSurface: p.textPrimary,
      surfaceContainerHighest: p.cardRaised,
      outline: p.outline,
      outlineVariant: p.border,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: p.brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.background,
      canvasColor: p.background,
      dividerColor: p.border,
      iconTheme: IconThemeData(color: p.textSecondary),
      textTheme: ThemeData(
        brightness: p.brightness,
      ).textTheme.apply(bodyColor: p.textPrimary, displayColor: p.textPrimary),
      appBarTheme: AppBarTheme(
        backgroundColor: p.background,
        foregroundColor: p.textPrimary,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: overlayStyle(p.brightness),
      ),
      // Its own surface + a soft shadow, so it never blends with the page
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: p.elevated,
        elevation: 8,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.textPrimary,
        contentTextStyle: TextStyle(color: p.background),
        behavior: SnackBarBehavior.floating,
      ),
      dialogTheme: DialogThemeData(backgroundColor: p.elevated),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.elevated,
        surfaceTintColor: Colors.transparent,
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: p.elevated,
        dialBackgroundColor: p.cardRaised,
        hourMinuteColor: p.cardRaised,
        hourMinuteTextColor: p.textPrimary,
        dayPeriodTextColor: p.textPrimary,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: p.accent),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? p.onAccent : p.textMuted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? p.accent : p.cardRaised,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.cardRaised,
        hintStyle: TextStyle(color: p.textMuted),
        labelStyle: TextStyle(color: p.textSecondary),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: p.accent,
        selectionColor: p.accent.withValues(alpha: .35),
        selectionHandleColor: p.accent,
      ),
    );
  }
}
