import 'package:flutter/material.dart';
import 'package:foam_mobile/utils/values.dart';

//light mode
ThemeData lightMode = _buildTheme(Brightness.light);

//dark mode
ThemeData darkMode = _buildTheme(Brightness.dark);

ThemeData _buildTheme(Brightness brightness) {
  final ColorScheme scheme = AppColors.schemeFor(brightness);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
  );
}
