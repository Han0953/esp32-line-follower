import 'package:material_ui/material_ui.dart';

class AppColors {
  static const Color bgChassis = Color(0xFFF3F2EE);
  static const Color surfaceElevated = Color(0xFFFAF9F5);
  static const Color surfaceRecessed = Color(0xFFE5E3DC);
  static const Color surfaceHover = Color(0xFFECEAE2);
  static const Color surfacePressed = Color(0xFFDCD9CF);

  static const Color inkPrimary = Color(0xFF16171A);
  static const Color inkSecondary = Color(0xFF555760);

  static const Color borderHairline = Color(0xFFCECCC3);
  static const Color borderKeycap = Color(0xFFB8B5AA);
  static const Color borderHover = Color(0xFF9E9B90);
  static const Color sliderGrip = Color(0xFF8E8C82);

  static const Color bevelHighlight = Color(0xD9FAF9F5);
  static const Color shadowInkSoft = Color(0x1416171A);
  static const Color shadowInkMedium = Color(0x2E16171A);
  static const Color modalBackdrop = Color(0x7316171A);

  static const Color accentDanger = Color(0xFFD9381E);
  static const Color accentDangerHover = Color(0xFFC43018);
  static const Color accentDangerEdge = Color(0xFF991B1B);

  static const Color accentActive = Color(0xFF1E40AF);
  static const Color accentActiveBorder = Color(0xFF152C7A);
  static const Color accentActiveEdge = Color(0xFF112466);

  static const Color accentOnline = Color(0xFF15803D);
  static const Color accentOnlineBorder = Color(0xFF0F5C2B);
  static const Color accentOnlineEdge = Color(0xFF0C4A22);

  static const Color accentAmber = Color(0xFFD97706);
}

class AppMotion {
  // Strong custom curves matching Emil Kowalski / Apple fluid motion standards (never ease-in).
  static const Curve easeOut = Cubic(0.23, 1.0, 0.32, 1.0);
  static const Curve easeInOut = Cubic(0.77, 0.0, 0.175, 1.0);

  static const Duration press = Duration(milliseconds: 90);
  static const Duration fast = Duration(milliseconds: 140);
  static const Duration popover = Duration(milliseconds: 190);
  static const Duration tabSlide = Duration(milliseconds: 220);
  static const Duration screen = Duration(milliseconds: 260);
}

class AppTextStyles {
  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  static TextStyle startTitle({bool compact = false}) => TextStyle(
        fontSize: compact ? 19 : 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        height: 1.22,
        color: AppColors.inkPrimary,
      );

  static TextStyle telemetryNum({
    double size = 17,
    Color color = AppColors.inkPrimary,
  }) =>
      TextStyle(
        fontFamily: 'monospace',
        fontFamilyFallback: const ['Consolas', 'Menlo', 'Roboto Mono'],
        fontFeatures: tabular,
        fontSize: size,
        fontWeight: FontWeight.w700,
        height: 1.15,
        color: color,
      );

  static TextStyle monoValue({
    double size = 12,
    Color color = AppColors.inkPrimary,
    FontWeight weight = FontWeight.w700,
  }) =>
      TextStyle(
        fontFamily: 'monospace',
        fontFamilyFallback: const ['Consolas', 'Menlo', 'Roboto Mono'],
        fontFeatures: tabular,
        fontSize: size,
        fontWeight: weight,
        color: color,
      );

  static TextStyle btnLabel({
    double size = 13,
    Color color = AppColors.inkPrimary,
  }) =>
      TextStyle(
        fontSize: size,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
        color: color,
      );

  static TextStyle microLabel({
    double size = 11,
    Color color = AppColors.inkSecondary,
  }) =>
      TextStyle(
        fontSize: size,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.4,
        color: color,
      );
}

ThemeData buildAppTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: AppColors.bgChassis,
    colorScheme: const ColorScheme.light(
      primary: AppColors.accentActive,
      onPrimary: AppColors.surfaceElevated,
      secondary: AppColors.accentOnline,
      onSecondary: AppColors.surfaceElevated,
      error: AppColors.accentDanger,
      onError: AppColors.surfaceElevated,
      surface: AppColors.surfaceElevated,
      onSurface: AppColors.inkPrimary,
    ),
    dividerColor: AppColors.borderHairline,
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: AppColors.accentActive,
      selectionColor: Color(0x331E40AF),
      selectionHandleColor: AppColors.accentActive,
    ),
  );
}
