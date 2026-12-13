part of '../values.dart';

class AppColors {
  static final Color primaryBackgroundColor = HexColor.fromHex("FFFFFF");
  static final Color secondaryBackgroundColor = HexColor.fromHex("001C1F");
  static final Color primaryAccentColor = HexColor.fromHex("00AABC");
  static final Color secondaryAccentColor = HexColor.fromHex("C5EFF3");
  static final Color blackAccentColor = HexColor.fromHex("212828");
  static final Color shadeGreyAccentColor = HexColor.fromHex("E4E4E4");
  static final Color fadeBlueAccentColor = HexColor.fromHex("E5F7F8");
  static final Color navyBlueAccent = HexColor.fromHex("1D1F2C");
  static final Color trueBlueAccent = HexColor.fromHex("3250FF");
  static final Color oceanBlueColor = HexColor.fromHex("2AB2FE");
  static final Color greenTaleColor = HexColor.fromHex("21CAAD");
  static final Color yellowAccentColor = HexColor.fromHex("FFE554");

  static final List<Color> gradientColor = <Color>[
    // gradient for linear blue
    // blue
    AppColors.secondaryAccentColor,
    // white
    AppColors.primaryAccentColor,
  ];

  // ==================================================================
  // "Minimalist Calm" redesign tokens (Stitch design system)
  // ==================================================================

  /// Primary brand teal used for text/CTAs on light surfaces.
  static const Color primary = Color(0xFF004D55);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color primaryContainer = Color(0xFF0A6670);
  static const Color onPrimaryContainer = Color(0xFF98E1EC);

  /// Soft tinted surface for icon chips, pills and secondary buttons.
  static const Color primaryTint = Color(0xFFE9F3F4);
  static const Color onPrimaryTint = Color(0xFF004D55);

  static const Color secondary = Color(0xFF496367);
  static const Color onSecondary = Color(0xFFFFFFFF);
  static const Color secondaryContainer = Color(0xFFCBE8EC);
  static const Color onSecondaryContainer = Color(0xFF314B4F);

  static const Color tertiary = Color(0xFF6A3811);
  static const Color onTertiary = Color(0xFFFFFFFF);
  static const Color tertiaryContainer = Color(0xFF864F26);
  static const Color onTertiaryContainer = Color(0xFFFFCBAA);

  static const Color error = Color(0xFFBA1A1A);
  static const Color onError = Color(0xFFFFFFFF);
  static const Color errorContainer = Color(0xFFFFDAD6);
  static const Color onErrorContainer = Color(0xFF93000A);

  static const Color background = Color(0xFFF7FAFA);
  static const Color onBackground = Color(0xFF181C1D);
  static const Color surface = Color(0xFFF7FAFA);
  static const Color surfaceDim = Color(0xFFD8DADB);
  static const Color surfaceBright = Color(0xFFFFFFFF);
  static const Color surfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color surfaceContainerLow = Color(0xFFF1F4F4);
  static const Color surfaceContainer = Color(0xFFECEEEF);
  static const Color surfaceContainerHigh = Color(0xFFE6E9E9);
  static const Color surfaceContainerHighest = Color(0xFFE0E3E3);

  static const Color onSurface = Color(0xFF181C1D);
  static const Color surfaceVariant = Color(0xFFDAE4E6);
  static const Color onSurfaceVariant = Color(0xFF566062);
  static const Color outline = Color(0xFF6F797A);
  static const Color outlineVariant = Color(0xFFDAE4E6);

  static const Color inverseSurface = Color(0xFF2D3132);
  static const Color inverseOnSurface = Color(0xFFEFF1F1);
  static const Color inversePrimary = Color(0xFF89D2DD);

  static const Color aquaMist = Color(0xFFA5EEFA);
  static const Color aquaCyan = Color(0xFF007986);

  /// Gradient used by primary CTAs in the redesign.
  static const List<Color> primaryGradient = <Color>[
    AppColors.aquaCyan,
    AppColors.primary,
  ];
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
        fontSize: 30,
        height: 36 / 30,
        letterSpacing: -0.3,
        fontWeight: FontWeight.w400,
        color: color ?? AppColors.onSurface,
      );

  static TextStyle displayLg({Color? color}) => GoogleFonts.alatsi(
        fontSize: 36,
        height: 42 / 36,
        letterSpacing: -0.5,
        fontWeight: FontWeight.w400,
        color: color ?? AppColors.onSurface,
      );

  static TextStyle headlineLg({Color? color}) => GoogleFonts.alatsi(
        fontSize: 28,
        height: 34 / 28,
        letterSpacing: -0.25,
        fontWeight: FontWeight.w400,
        color: color ?? AppColors.onSurface,
      );

  static TextStyle headlineMd({Color? color}) => GoogleFonts.alatsi(
        fontSize: 24,
        // // height: 30 / 24,
        // letterSpacing: -0.2,
        fontWeight: FontWeight.w400,
        color: color ?? AppColors.onSurface,
      );

  static TextStyle titleLg({Color? color}) => GoogleFonts.instrumentSans(
        fontSize: 18,
        height: 24 / 18,
        letterSpacing: -0.1,
        fontWeight: FontWeight.w600,
        color: color ?? AppColors.onSurface,
      );

  static TextStyle titleMd({Color? color}) => GoogleFonts.instrumentSans(
        fontSize: 16,
        height: 22 / 16,
        fontWeight: FontWeight.w600,
        color: color ?? AppColors.onSurface,
      );

  static TextStyle bodyLg({Color? color}) => GoogleFonts.instrumentSans(
        fontSize: 16,
        height: 24 / 16,
        fontWeight: FontWeight.w400,
        color: color ?? AppColors.onSurface,
      );

  static TextStyle bodyMd({Color? color}) => GoogleFonts.instrumentSans(
        fontSize: 14,
        height: 21 / 14,
        fontWeight: FontWeight.w400,
        color: color ?? AppColors.onSurfaceVariant,
      );

  static TextStyle labelLg({Color? color}) => GoogleFonts.instrumentSans(
        fontSize: 15,
        height: 20 / 15,
        letterSpacing: 0.1,
        fontWeight: FontWeight.w600,
        color: color ?? AppColors.onSurface,
      );

  static TextStyle labelMd({Color? color}) => GoogleFonts.instrumentSans(
        fontSize: 13,
        height: 18 / 13,
        letterSpacing: 0.1,
        fontWeight: FontWeight.w500,
        color: color ?? AppColors.onSurface,
      );

  static TextStyle labelSm({Color? color}) => GoogleFonts.instrumentSans(
        fontSize: 11,
        height: 16 / 11,
        letterSpacing: 0.2,
        fontWeight: FontWeight.w500,
        color: color ?? AppColors.onSurfaceVariant,
      );

  static TextStyle monoMd({Color? color}) => GoogleFonts.redHatMono(
        fontSize: 13,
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
