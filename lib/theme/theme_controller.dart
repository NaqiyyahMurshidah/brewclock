// Remembers Day / Night / Match phone and switches the whole app.

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_colors.dart';

enum AppearanceMode {
  system(
    'Match phone',
    'Follows your phone\'s light or dark setting',
    Icons.brightness_auto_outlined,
  ),
  day('Day', 'Warm peach and beige colours', Icons.light_mode_outlined),
  night(
    'Night',
    'Soft mocha colours, easy on the eyes',
    Icons.dark_mode_outlined,
  );

  final String label;
  final String description;
  final IconData icon;

  const AppearanceMode(this.label, this.description, this.icon);
}

class ThemeController extends ChangeNotifier with WidgetsBindingObserver {
  ThemeController._();

  static final ThemeController instance = ThemeController._();

  static const String _prefsKey = 'appearance_mode';

  AppearanceMode _mode = AppearanceMode.system;
  AppearanceMode get mode => _mode;

  /// For MaterialApp.themeMode
  ThemeMode get themeMode => switch (_mode) {
    AppearanceMode.system => ThemeMode.system,
    AppearanceMode.day => ThemeMode.light,
    AppearanceMode.night => ThemeMode.dark,
  };

  /// Day or night right now (Match phone asks the phone).
  Brightness get brightness => switch (_mode) {
    AppearanceMode.day => Brightness.light,
    AppearanceMode.night => Brightness.dark,
    AppearanceMode.system =>
      WidgetsBinding.instance.platformDispatcher.platformBrightness,
  };

  /// Call once before runApp: loads the saved choice.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? saved = prefs.getString(_prefsKey);
      _mode = AppearanceMode.values.firstWhere(
        (m) => m.name == saved,
        orElse: () => AppearanceMode.system,
      );
    } catch (e) {
      debugPrint('Could not load appearance setting: $e');
    }
    AppColors.use(brightness);
    WidgetsBinding.instance.addObserver(this);
  }

  Future<void> setMode(AppearanceMode mode) async {
    if (mode == _mode) return;
    _mode = mode;
    _apply();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, mode.name);
    } catch (e) {
      debugPrint('Could not save appearance setting: $e');
    }
  }

  /// The phone switched light/dark.
  @override
  void didChangePlatformBrightness() {
    if (_mode == AppearanceMode.system) _apply();
  }

  void _apply() {
    final Brightness next = brightness;
    if (AppColors.current.brightness != next) {
      AppColors.use(next);
      _rebuildEverything();
    }
    notifyListeners();
  }

  /// Screens read colours from AppColors, so ask every widget to build
  /// again with the new palette. Screen state (scroll, text typed) is kept.
  static void _rebuildEverything() {
    void markDirty(Element element) {
      element.markNeedsBuild();
      element.visitChildren(markDirty);
    }

    WidgetsBinding.instance.rootElement?.visitChildren(markDirty);
  }
}
