import 'package:shadcn_flutter/shadcn_flutter.dart';

/// shadcn New York (Zinc) theme tokens and semantic status helpers for PhotoGrade.
class AppTheme {
  AppTheme._();

  static const Typography _interTypography = Typography.geist(
    sans: TextStyle(fontFamily: 'Inter'),
  );

  static ThemeData light() {
    return const ThemeData(
      colorScheme: ColorSchemes.lightZinc,
      radius: 0.5,
      typography: _interTypography,
    );
  }

  static ThemeData dark() {
    return const ThemeData(
      colorScheme: ColorSchemes.darkZinc,
      radius: 0.5,
      typography: _interTypography,
    );
  }

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color success(BuildContext context) =>
      isDark(context) ? const Color(0xFF4ADE80) : const Color(0xFF15803D);

  static Color successSoft(BuildContext context) => isDark(context)
      ? const Color(0x2422C55E)
      : const Color(0xFFF0FDF4);

  static Color successBorder(BuildContext context) => isDark(context)
      ? const Color(0x4722C55E)
      : const Color(0xFFBBF7D0);

  static Color warning(BuildContext context) =>
      isDark(context) ? const Color(0xFFFBBF24) : const Color(0xFFB45309);

  static Color warningSoft(BuildContext context) => isDark(context)
      ? const Color(0x24F59E0B)
      : const Color(0xFFFFFBEB);

  static Color warningBorder(BuildContext context) => isDark(context)
      ? const Color(0x4DF59E0B)
      : const Color(0xFFFDE68A);

  static Color danger(BuildContext context) =>
      isDark(context) ? const Color(0xFFF87171) : const Color(0xFFDC2626);

  static Color dangerSoft(BuildContext context) => isDark(context)
      ? const Color(0x24EF4444)
      : const Color(0xFFFEF2F2);

  static Color dangerBorder(BuildContext context) => isDark(context)
      ? const Color(0x4DEF4444)
      : const Color(0xFFFECACA);

  /// Subtle New York card drop shadow.
  static List<BoxShadow> cardShadow(BuildContext context) => isDark(context)
      ? const [
          BoxShadow(
            color: Color(0x59000000),
            blurRadius: 2,
            offset: Offset(0, 1),
          ),
        ]
      : const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 2,
            offset: Offset(0, 1),
          ),
        ];

  /// Tabular numeric style for aligned scores, percentages, and question numbers.
  static TextStyle tabular(TextStyle base) =>
      base.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
}

/// High-contrast Zinc/emerald overlay tokens for camera HUD and image previews.
abstract final class AppHudColors {
  static const Color canvas = Color(0xFF09090B);
  static const Color previewBackdrop = Color(0xFF18181B);
  static const Color surface = Color(0xCC09090B);
  static const Color dock = Color(0xDF09090B);
  static const Color processingScrim = Color(0xB809090B);
  static const Color markerToggleBg = Color(0xC809090B);
  static const Color pillSurface = Color(0x1FFFFFFF);
  static const Color border = Color(0x38FFFFFF);
  static const Color subtleBorder = Color(0x2EFFFFFF);
  static const Color dockBorder = Color(0x28FFFFFF);
  static const Color track = Color(0x33FFFFFF);
  static const Color foreground = Color(0xFFFAFAFA);
  static const Color mutedForeground = Color(0xFFA1A1AA);
  static const Color disabledShutter = Color(0xFF52525B);
  static const Color lockedGreen = Color(0xFF4ADE80);
  static const Color lockedGreenBorder = Color(0x664ADE80);
  static const Color warningAmber = Color(0xFFFBBF24);
  static const Color dangerRed = Color(0xFFF87171);
  static const Color errorBanner = Color(0xEBDC2626);
  static const Color errorBannerBorder = Color(0x55FFFFFF);
}
