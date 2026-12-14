part of '../values.dart';

/// Central palette for the app.
///
/// The "Minimalist Calm" redesign tokens are brightness-aware: [setBrightness]
/// is called by the theme provider on startup and whenever the user switches
/// theme, so every token resolves to the light or dark palette. Call sites keep
/// using `AppColors.surface` etc. unchanged.
class AppColors {
  static Brightness _brightness = Brightness.light;

  static Brightness get brightness => _brightness;

  static bool get isDark => _brightness == Brightness.dark;

  static void setBrightness(Brightness value) {
    _brightness = value;
  }

  // ---------------- legacy tokens ----------------
  static Color get primaryBackgroundColor => isDark
      ? const Color(0xFF0E1314)
      : HexColor.fromHex("FFFFFF");
  static Color get secondaryBackgroundColor => isDark
      ? const Color(0xFFE0E3E3)
      : HexColor.fromHex("001C1F");
  static final Color primaryAccentColor = HexColor.fromHex("00AABC");
  static final Color secondaryAccentColor = HexColor.fromHex("C5EFF3");
  static Color get blackAccentColor => isDark
      ? const Color(0xFFE0E3E3)
      : HexColor.fromHex("212828");
  static Color get shadeGreyAccentColor => isDark
      ? const Color(0xFF2F3536)
      : HexColor.fromHex("E4E4E4");
  static Color get fadeBlueAccentColor => isDark
      ? const Color(0xFF123539)
      : HexColor.fromHex("E5F7F8");
  static final Color navyBlueAccent = HexColor.fromHex("1D1F2C");
  static final Color trueBlueAccent = HexColor.fromHex("3250FF");
  static final Color oceanBlueColor = HexColor.fromHex("2AB2FE");
  static final Color greenTaleColor = HexColor.fromHex("21CAAD");
  static final Color yellowAccentColor = HexColor.fromHex("FFE554");

  static List<Color> get gradientColor => <Color>[
        // gradient for linear blue
        // blue
        secondaryAccentColor,
        // white
        primaryAccentColor,
      ];

  // ==================================================================
  // "Minimalist Calm" redesign tokens (Stitch design system)
  // ==================================================================

  /// Primary brand teal used for text/CTAs.
  static Color get primary => _palette.primary;
  static Color get onPrimary => _palette.onPrimary;
  static Color get primaryContainer => _palette.primaryContainer;
  static Color get onPrimaryContainer => _palette.onPrimaryContainer;

  /// Soft tinted surface for icon chips, pills and secondary buttons.
  static Color get primaryTint => _palette.primaryTint;
  static Color get onPrimaryTint => _palette.onPrimaryTint;

  static Color get secondary => _palette.secondary;
  static Color get onSecondary => _palette.onSecondary;
  static Color get secondaryContainer => _palette.secondaryContainer;
  static Color get onSecondaryContainer => _palette.onSecondaryContainer;

  static Color get tertiary => _palette.tertiary;
  static Color get onTertiary => _palette.onTertiary;
  static Color get tertiaryContainer => _palette.tertiaryContainer;
  static Color get onTertiaryContainer => _palette.onTertiaryContainer;

  static Color get error => _palette.error;
  static Color get onError => _palette.onError;
  static Color get errorContainer => _palette.errorContainer;
  static Color get onErrorContainer => _palette.onErrorContainer;

  static Color get background => _palette.background;
  static Color get onBackground => _palette.onBackground;
  static Color get surface => _palette.surface;
  static Color get surfaceDim => _palette.surfaceDim;
  static Color get surfaceBright => _palette.surfaceBright;
  static Color get surfaceContainerLowest => _palette.surfaceContainerLowest;
  static Color get surfaceContainerLow => _palette.surfaceContainerLow;
  static Color get surfaceContainer => _palette.surfaceContainer;
  static Color get surfaceContainerHigh => _palette.surfaceContainerHigh;
  static Color get surfaceContainerHighest =>
      _palette.surfaceContainerHighest;

  static Color get onSurface => _palette.onSurface;
  static Color get surfaceVariant => _palette.surfaceVariant;
  static Color get onSurfaceVariant => _palette.onSurfaceVariant;
  static Color get outline => _palette.outline;
  static Color get outlineVariant => _palette.outlineVariant;

  static Color get inverseSurface => _palette.inverseSurface;
  static Color get inverseOnSurface => _palette.inverseOnSurface;
  static Color get inversePrimary => _palette.inversePrimary;

  static Color get aquaMist => _palette.aquaMist;
  static Color get aquaCyan => _palette.aquaCyan;

  /// Gradient used by primary CTAs in the redesign.
  static List<Color> get primaryGradient => <Color>[aquaCyan, primary];

  /// Material [ColorScheme] for the given [brightness], independent of the
  /// currently active palette so both themes can be built up front.
  static ColorScheme schemeFor(Brightness brightness) {
    final _Palette p = brightness == Brightness.dark ? _dark : _light;
    return ColorScheme(
      brightness: brightness,
      primary: p.primary,
      onPrimary: p.onPrimary,
      primaryContainer: p.primaryContainer,
      onPrimaryContainer: p.onPrimaryContainer,
      secondary: p.secondary,
      onSecondary: p.onSecondary,
      secondaryContainer: p.secondaryContainer,
      onSecondaryContainer: p.onSecondaryContainer,
      tertiary: p.tertiary,
      onTertiary: p.onTertiary,
      tertiaryContainer: p.tertiaryContainer,
      onTertiaryContainer: p.onTertiaryContainer,
      error: p.error,
      onError: p.onError,
      errorContainer: p.errorContainer,
      onErrorContainer: p.onErrorContainer,
      surface: p.surface,
      onSurface: p.onSurface,
      surfaceDim: p.surfaceDim,
      surfaceBright: p.surfaceBright,
      surfaceContainerLowest: p.surfaceContainerLowest,
      surfaceContainerLow: p.surfaceContainerLow,
      surfaceContainer: p.surfaceContainer,
      surfaceContainerHigh: p.surfaceContainerHigh,
      surfaceContainerHighest: p.surfaceContainerHighest,
      onSurfaceVariant: p.onSurfaceVariant,
      outline: p.outline,
      outlineVariant: p.outlineVariant,
      inverseSurface: p.inverseSurface,
      onInverseSurface: p.inverseOnSurface,
      inversePrimary: p.inversePrimary,
    );
  }

  static _Palette get _palette => isDark ? _dark : _light;

  static const _Palette _light = _Palette(
    primary: Color(0xFF004D55),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFF0A6670),
    onPrimaryContainer: Color(0xFF98E1EC),
    primaryTint: Color(0xFFE9F3F4),
    onPrimaryTint: Color(0xFF004D55),
    secondary: Color(0xFF496367),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFCBE8EC),
    onSecondaryContainer: Color(0xFF314B4F),
    tertiary: Color(0xFF6A3811),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFF864F26),
    onTertiaryContainer: Color(0xFFFFCBAA),
    error: Color(0xFFBA1A1A),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFFDAD6),
    onErrorContainer: Color(0xFF93000A),
    background: Color(0xFFF7FAFA),
    onBackground: Color(0xFF181C1D),
    surface: Color(0xFFF7FAFA),
    surfaceDim: Color(0xFFD8DADB),
    surfaceBright: Color(0xFFFFFFFF),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF1F4F4),
    surfaceContainer: Color(0xFFECEEEF),
    surfaceContainerHigh: Color(0xFFE6E9E9),
    surfaceContainerHighest: Color(0xFFE0E3E3),
    onSurface: Color(0xFF181C1D),
    surfaceVariant: Color(0xFFDAE4E6),
    onSurfaceVariant: Color(0xFF566062),
    outline: Color(0xFF6F797A),
    outlineVariant: Color(0xFFDAE4E6),
    inverseSurface: Color(0xFF2D3132),
    inverseOnSurface: Color(0xFFEFF1F1),
    inversePrimary: Color(0xFF89D2DD),
    aquaMist: Color(0xFFA5EEFA),
    aquaCyan: Color(0xFF007986),
  );

  static const _Palette _dark = _Palette(
    primary: Color(0xFF8FD6E0),
    onPrimary: Color(0xFF00363D),
    primaryContainer: Color(0xFF005A63),
    onPrimaryContainer: Color(0xFFB6ECF5),
    primaryTint: Color(0xFF123539),
    onPrimaryTint: Color(0xFF8FD6E0),
    secondary: Color(0xFFAFCACE),
    onSecondary: Color(0xFF1B3438),
    secondaryContainer: Color(0xFF324B4F),
    onSecondaryContainer: Color(0xFFCBE7EB),
    tertiary: Color(0xFFF2B98E),
    onTertiary: Color(0xFF4A2800),
    tertiaryContainer: Color(0xFF6A3811),
    onTertiaryContainer: Color(0xFFFFDCC3),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF93000A),
    onErrorContainer: Color(0xFFFFDAD6),
    background: Color(0xFF0E1314),
    onBackground: Color(0xFFE0E3E3),
    surface: Color(0xFF0E1314),
    surfaceDim: Color(0xFF0E1314),
    surfaceBright: Color(0xFF343A3B),
    surfaceContainerLowest: Color(0xFF090C0D),
    surfaceContainerLow: Color(0xFF161B1C),
    surfaceContainer: Color(0xFF1A1F20),
    surfaceContainerHigh: Color(0xFF242A2B),
    surfaceContainerHighest: Color(0xFF2F3536),
    onSurface: Color(0xFFE0E3E3),
    surfaceVariant: Color(0xFF3F494A),
    onSurfaceVariant: Color(0xFFA8B3B5),
    outline: Color(0xFF889495),
    outlineVariant: Color(0xFF3F494A),
    inverseSurface: Color(0xFFE0E3E3),
    inverseOnSurface: Color(0xFF2B3132),
    inversePrimary: Color(0xFF004D55),
    aquaMist: Color(0xFF63C3D2),
    aquaCyan: Color(0xFF4FBCCB),
  );
}

/// Immutable set of redesign tokens for one brightness.
class _Palette {
  const _Palette({
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.primaryTint,
    required this.onPrimaryTint,
    required this.secondary,
    required this.onSecondary,
    required this.secondaryContainer,
    required this.onSecondaryContainer,
    required this.tertiary,
    required this.onTertiary,
    required this.tertiaryContainer,
    required this.onTertiaryContainer,
    required this.error,
    required this.onError,
    required this.errorContainer,
    required this.onErrorContainer,
    required this.background,
    required this.onBackground,
    required this.surface,
    required this.surfaceDim,
    required this.surfaceBright,
    required this.surfaceContainerLowest,
    required this.surfaceContainerLow,
    required this.surfaceContainer,
    required this.surfaceContainerHigh,
    required this.surfaceContainerHighest,
    required this.onSurface,
    required this.surfaceVariant,
    required this.onSurfaceVariant,
    required this.outline,
    required this.outlineVariant,
    required this.inverseSurface,
    required this.inverseOnSurface,
    required this.inversePrimary,
    required this.aquaMist,
    required this.aquaCyan,
  });

  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color primaryTint;
  final Color onPrimaryTint;
  final Color secondary;
  final Color onSecondary;
  final Color secondaryContainer;
  final Color onSecondaryContainer;
  final Color tertiary;
  final Color onTertiary;
  final Color tertiaryContainer;
  final Color onTertiaryContainer;
  final Color error;
  final Color onError;
  final Color errorContainer;
  final Color onErrorContainer;
  final Color background;
  final Color onBackground;
  final Color surface;
  final Color surfaceDim;
  final Color surfaceBright;
  final Color surfaceContainerLowest;
  final Color surfaceContainerLow;
  final Color surfaceContainer;
  final Color surfaceContainerHigh;
  final Color surfaceContainerHighest;
  final Color onSurface;
  final Color surfaceVariant;
  final Color onSurfaceVariant;
  final Color outline;
  final Color outlineVariant;
  final Color inverseSurface;
  final Color inverseOnSurface;
  final Color inversePrimary;
  final Color aquaMist;
  final Color aquaCyan;
}

/// Radii used across the "Minimalist Calm" redesign.
class FoamRadius {
  static const double sm = 8;
  static const double base = 12;
  static const double md = 14;
  static const double lg = 16;
  static const double xl = 20;
  static const double sheet = 28;

  static BorderRadius get allSm => BorderRadius.circular(sm);
  static BorderRadius get all => BorderRadius.circular(base);
  static BorderRadius get allMd => BorderRadius.circular(md);
  static BorderRadius get allLg => BorderRadius.circular(lg);
  static BorderRadius get allXl => BorderRadius.circular(xl);
  static BorderRadius get allSheet => BorderRadius.circular(sheet);
}

/// Typography for the "Minimalist Calm" redesign.
///
/// Display/headline use Alatsi, title/body/label use Instrument Sans and
/// tabular data uses Red Hat Mono.
class FoamText {
  static TextStyle displayLgMobile({Color? color}) => GoogleFonts.alatsi(
        fontSize: 28,
        height: 36 / 30,
        letterSpacing: -0.3,
        fontWeight: FontWeight.w400,
        color: color ?? AppColors.onSurface,
      );

  static TextStyle displayLg({Color? color}) => GoogleFonts.alatsi(
        fontSize: 34,
        height: 42 / 36,
        letterSpacing: -0.5,
        fontWeight: FontWeight.w400,
        color: color ?? AppColors.onSurface,
      );

  static TextStyle headlineLg({Color? color}) => GoogleFonts.alatsi(
        fontSize: 26,
        height: 34 / 28,
        letterSpacing: -0.25,
        fontWeight: FontWeight.w400,
        color: color ?? AppColors.onSurface,
      );

  static TextStyle headlineMd({Color? color}) => GoogleFonts.alatsi(
        fontSize: 22,
        // // height: 30 / 24,
        // letterSpacing: -0.2,
        fontWeight: FontWeight.w400,
        color: color ?? AppColors.onSurface,
      );

  static TextStyle titleLg({Color? color}) => GoogleFonts.instrumentSans(
        fontSize: 16,
        height: 24 / 18,
        letterSpacing: -0.1,
        fontWeight: FontWeight.w600,
        color: color ?? AppColors.onSurface,
      );

  static TextStyle titleMd({Color? color}) => GoogleFonts.instrumentSans(
        fontSize: 14,
        height: 22 / 16,
        fontWeight: FontWeight.w600,
        color: color ?? AppColors.onSurface,
      );

  static TextStyle bodyLg({Color? color}) => GoogleFonts.instrumentSans(
        fontSize: 14,
        height: 24 / 16,
        fontWeight: FontWeight.w400,
        color: color ?? AppColors.onSurface,
      );

  static TextStyle bodyMd({Color? color}) => GoogleFonts.instrumentSans(
        fontSize: 12,
        height: 21 / 14,
        fontWeight: FontWeight.w400,
        color: color ?? AppColors.onSurfaceVariant,
      );

  static TextStyle labelLg({Color? color}) => GoogleFonts.instrumentSans(
        fontSize: 13,
        height: 20 / 15,
        letterSpacing: 0.1,
        fontWeight: FontWeight.w600,
        color: color ?? AppColors.onSurface,
      );

  static TextStyle labelMd({Color? color}) => GoogleFonts.instrumentSans(
        fontSize: 11,
        height: 18 / 13,
        letterSpacing: 0.1,
        fontWeight: FontWeight.w500,
        color: color ?? AppColors.onSurface,
      );

  static TextStyle labelSm({Color? color}) => GoogleFonts.instrumentSans(
        fontSize: 9,
        height: 16 / 11,
        letterSpacing: 0.2,
        fontWeight: FontWeight.w500,
        color: color ?? AppColors.onSurfaceVariant,
      );

  static TextStyle monoMd({Color? color}) => GoogleFonts.redHatMono(
        fontSize: 11,
        height: 18 / 13,
        fontWeight: FontWeight.w500,
        color: color ?? AppColors.onSurface,
      );
}

extension HexColor on Color {
  /// String is in the format "aabbcc" or "ffaabbcc" with an optional leading "#".
  static Color fromHex(String hexString) {
    final buffer = StringBuffer();
    final clean = hexString.replaceFirst('#', '').trim();
    if (clean.length == 6) buffer.write('ff');
    buffer.write(clean);
    return Color(int.parse(buffer.toString(), radix: 16));
  }

  /// Prefixes a hash sign if [leadingHashSign] is set to `true` (default is `true`).
  String toHex({bool leadingHashSign = true}) => '${leadingHashSign ? '#' : ''}'
      '${alpha.toRadixString(16).padLeft(2, '0')}'
      '${red.toRadixString(16).padLeft(2, '0')}'
      '${green.toRadixString(16).padLeft(2, '0')}'
      '${blue.toRadixString(16).padLeft(2, '0')}';
}
