import 'package:flutter/material.dart';
import 'package:foam_mobile/theme/theme.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:hive/hive.dart';

class ThemeProvider extends ChangeNotifier with WidgetsBindingObserver {
  ThemeProvider() {
    try {
      WidgetsBinding.instance.addObserver(this);
    } catch (_) {
      // WidgetsBinding not available - system brightness changes won't be
      // observed, which is fine outside a running app.
    }
    _restore();
  }

  static const String _boxName = 'foam';
  static const String _boxKey = 'theme_mode';

  // height and width by default
  double height = 0;
  double width = 0;

  // follow the device by default
  ThemeMode _themeMode = ThemeMode.system;

  //getter method to access the current theme mode
  ThemeMode get themeMode => _themeMode;

  Brightness get _platformBrightness {
    try {
      return WidgetsBinding.instance.platformDispatcher.platformBrightness;
    } catch (_) {
      return Brightness.light;
    }
  }

  /// Brightness actually in effect, resolving [ThemeMode.system] against the
  /// device setting.
  Brightness get effectiveBrightness => switch (_themeMode) {
        ThemeMode.dark => Brightness.dark,
        ThemeMode.light => Brightness.light,
        ThemeMode.system => _platformBrightness,
      };

  //getter method to access the theme from other parts of the code
  ThemeData get themeData =>
      effectiveBrightness == Brightness.dark ? darkMode : lightMode;

  //getter method to see if the dark is turned on or not
  bool get isDarkMode => effectiveBrightness == Brightness.dark;

  //setter method to set the new theme
  set themeData(ThemeData themeData) {
    setThemeMode(
      themeData.brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
    );
  }

  //this enables the switching of themes
  //from either dark mode or light mode
  void toggleTheme() {
    setThemeMode(isDarkMode ? ThemeMode.light : ThemeMode.dark);
  }

  void setThemeMode(ThemeMode mode) {
    if (_themeMode == mode) return;
    _themeMode = mode;
    AppColors.setBrightness(effectiveBrightness);
    notifyListeners();
    _persist(mode);
  }

  @override
  void didChangePlatformBrightness() {
    if (_themeMode != ThemeMode.system) return;
    AppColors.setBrightness(effectiveBrightness);
    notifyListeners();
  }

  @override
  void dispose() {
    try {
      WidgetsBinding.instance.removeObserver(this);
    } catch (_) {
      // Ignore when the binding is not available.
    }
    super.dispose();
  }

  // Restores the saved preference. Guarded because tests build the provider
  // without an open Hive box.
  void _restore() {
    try {
      switch (Hive.box(_boxName).get(_boxKey)) {
        case 'dark':
          _themeMode = ThemeMode.dark;
        case 'light':
          _themeMode = ThemeMode.light;
        case 'system':
          _themeMode = ThemeMode.system;
      }
    } catch (_) {
      // Hive not available (e.g. widget tests) - keep the default.
    }
    AppColors.setBrightness(effectiveBrightness);
  }

  void _persist(ThemeMode mode) {
    try {
      Hive.box(_boxName).put(
        _boxKey,
        switch (mode) {
          ThemeMode.dark => 'dark',
          ThemeMode.light => 'light',
          ThemeMode.system => 'system',
        },
      );
    } catch (_) {
      // Hive not available (e.g. widget tests) - skip persistence.
    }
  }
}
