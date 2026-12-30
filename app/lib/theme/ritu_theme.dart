import 'package:material_ui/material_ui.dart';

abstract final class RituColors {
  static const primary = Color(0xFF4A3DCE);
  static const onPrimary = Color(0xFFFFFFFF);
  static const primaryContainer = Color(0xFF6359E8);
  static const onPrimaryContainer = Color(0xFFF4F0FF);
  static const secondary = Color(0xFF9A3F5C);
  static const onSecondary = Color(0xFFFFFFFF);
  static const secondaryContainer = Color(0xFFFD8FAE);
  static const onSecondaryContainer = Color(0xFF782441);
  static const tertiary = Color(0xFF794B04);
  static const onTertiary = Color(0xFFFFFFFF);
  static const tertiaryContainer = Color(0xFFFFDDB9);
  static const onTertiaryContainer = Color(0xFF472A00);
  static const surface = Color(0xFFF5F2FD);
  static const surfaceContainerLowest = Color(0xFFFFFFFF);
  static const surfaceContainerLow = Color(0xFFFBF8FF);
  static const surfaceContainer = Color(0xFFEFECF7);
  static const surfaceContainerHigh = Color(0xFFE9E7F1);
  static const surfaceVariant = Color(0xFFE4E0F3);
  static const onSurface = Color(0xFF1B1B22);
  static const onSurfaceVariant = Color(0xFF474554);
  static const outline = Color(0xFF777586);
  static const outlineVariant = Color(0xFFC8C4D7);
  static const auroraBlush = Color(0xFFFAB8CB);
  static const auroraPetal = Color(0xFFFFA1BF);
  static const auroraLavender = Color(0xFFC4C0FF);
  static const auroraButter = Color(0xFFFFDDB9);
  static const success = Color(0xFF1F7A53);
  static const onSuccess = Color(0xFFFFFFFF);
  static const warning = Color(0xFFB25E09);
  static const onWarning = Color(0xFFFFFFFF);
  static const error = Color(0xFFBA1A1A);
  static const onError = Color(0xFFFFFFFF);
}

/// Theme-driven colour set. Use `context.ritu` to read the active palette.
class RituPalette extends ThemeExtension<RituPalette> {
  const RituPalette({
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.secondary,
    required this.onSecondary,
    required this.secondaryContainer,
    required this.onSecondaryContainer,
    required this.tertiary,
    required this.onTertiary,
    required this.tertiaryContainer,
    required this.onTertiaryContainer,
    required this.surface,
    required this.surfaceContainerLowest,
    required this.surfaceContainerLow,
    required this.surfaceContainer,
    required this.surfaceContainerHigh,
    required this.surfaceVariant,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.outline,
    required this.outlineVariant,
    required this.auroraBlush,
    required this.auroraPetal,
    required this.auroraLavender,
    required this.auroraButter,
    required this.success,
    required this.onSuccess,
    required this.warning,
    required this.onWarning,
    required this.error,
    required this.onError,
  });

  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color secondary;
  final Color onSecondary;
  final Color secondaryContainer;
  final Color onSecondaryContainer;
  final Color tertiary;
  final Color onTertiary;
  final Color tertiaryContainer;
  final Color onTertiaryContainer;
  final Color surface;
  final Color surfaceContainerLowest;
  final Color surfaceContainerLow;
  final Color surfaceContainer;
  final Color surfaceContainerHigh;
  final Color surfaceVariant;
  final Color onSurface;
  final Color onSurfaceVariant;
  final Color outline;
  final Color outlineVariant;
  final Color auroraBlush;
  final Color auroraPetal;
  final Color auroraLavender;
  final Color auroraButter;
  final Color success;
  final Color onSuccess;
  final Color warning;
  final Color onWarning;
  final Color error;
  final Color onError;

  static const light = RituPalette(
    primary: RituColors.primary,
    onPrimary: RituColors.onPrimary,
    primaryContainer: RituColors.primaryContainer,
    onPrimaryContainer: RituColors.onPrimaryContainer,
    secondary: RituColors.secondary,
    onSecondary: RituColors.onSecondary,
    secondaryContainer: RituColors.secondaryContainer,
    onSecondaryContainer: RituColors.onSecondaryContainer,
    tertiary: RituColors.tertiary,
    onTertiary: RituColors.onTertiary,
    tertiaryContainer: RituColors.tertiaryContainer,
    onTertiaryContainer: RituColors.onTertiaryContainer,
    surface: RituColors.surface,
    surfaceContainerLowest: RituColors.surfaceContainerLowest,
    surfaceContainerLow: RituColors.surfaceContainerLow,
    surfaceContainer: RituColors.surfaceContainer,
    surfaceContainerHigh: RituColors.surfaceContainerHigh,
    surfaceVariant: RituColors.surfaceVariant,
    onSurface: RituColors.onSurface,
    onSurfaceVariant: RituColors.onSurfaceVariant,
    outline: RituColors.outline,
    outlineVariant: RituColors.outlineVariant,
    auroraBlush: RituColors.auroraBlush,
    auroraPetal: RituColors.auroraPetal,
    auroraLavender: RituColors.auroraLavender,
    auroraButter: RituColors.auroraButter,
    success: RituColors.success,
    onSuccess: RituColors.onSuccess,
    warning: RituColors.warning,
    onWarning: RituColors.onWarning,
    error: RituColors.error,
    onError: RituColors.onError,
  );

  static const dark = RituPalette(
    primary: Color(0xFFB4AAFF),
    onPrimary: Color(0xFF201A66),
    primaryContainer: Color(0xFF6B60F0),
    onPrimaryContainer: Color(0xFFF4F0FF),
    secondary: Color(0xFFFFB0C8),
    onSecondary: Color(0xFF5E1130),
    secondaryContainer: Color(0xFF8A3A58),
    onSecondaryContainer: Color(0xFFFFD9E3),
    tertiary: Color(0xFFFFC88F),
    onTertiary: Color(0xFF4A2800),
    tertiaryContainer: Color(0xFF6E4A1E),
    onTertiaryContainer: Color(0xFFFFE2C2),
    surface: Color(0xFF121018),
    surfaceContainerLowest: Color(0xFF1D1A27),
    surfaceContainerLow: Color(0xFF23202F),
    surfaceContainer: Color(0xFF0C0A12),
    surfaceContainerHigh: Color(0xFF2A2638),
    surfaceVariant: Color(0xFF353149),
    onSurface: Color(0xFFF2EFF9),
    onSurfaceVariant: Color(0xFFBDB8CF),
    outline: Color(0xFF918DA6),
    outlineVariant: Color(0xFF45415A),
    auroraBlush: Color(0xFF6B3550),
    auroraPetal: Color(0xFF7A3850),
    auroraLavender: Color(0xFF46439A),
    auroraButter: Color(0xFF6A5233),
    success: Color(0xFF6BD6A3),
    onSuccess: Color(0xFF06301E),
    warning: Color(0xFFF2B36B),
    onWarning: Color(0xFF3E2300),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
  );

  @override
  RituPalette copyWith() => this;

  @override
  RituPalette lerp(covariant ThemeExtension<RituPalette>? other, double t) {
    if (other is! RituPalette) return this;
    return t < 0.5 ? this : other;
  }
}

extension RituPaletteContext on BuildContext {
  RituPalette get ritu =>
      Theme.of(this).extension<RituPalette>() ?? RituPalette.light;
}

abstract final class RituRadii {
  static const sm = 8.0;
  static const base = 12.0;
  static const md = 16.0;
  static const lg = 20.0;
  static const xl = 28.0;
  static const full = 9999.0;
}

abstract final class RituSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
  static const section = 40.0;
  static const pageMargin = 24.0;
}

abstract final class RituShadows {
  static const sm = <BoxShadow>[
    BoxShadow(color: Color(0x0D000000), blurRadius: 2, offset: Offset(0, 1)),
  ];

  static const md = <BoxShadow>[
    BoxShadow(color: Color(0x1A000000), blurRadius: 6, offset: Offset(0, 4)),
    BoxShadow(color: Color(0x1A000000), blurRadius: 4, offset: Offset(0, 2)),
  ];
}

abstract final class RituText {
  static const family = 'PlusJakartaSans';

  static const displayLg = TextStyle(
    fontFamily: family,
    fontSize: 40,
    height: 46 / 40,
    letterSpacing: -0.5,
    fontWeight: FontWeight.w700,
  );

  static const displayLgMobile = TextStyle(
    fontFamily: family,
    fontSize: 30,
    height: 36 / 30,
    letterSpacing: -0.3,
    fontWeight: FontWeight.w700,
  );

  static const headlineLg = TextStyle(
    fontFamily: family,
    fontSize: 32,
    height: 38 / 32,
    letterSpacing: -0.3,
    fontWeight: FontWeight.w700,
  );

  static const headlineLgMobile = TextStyle(
    fontFamily: family,
    fontSize: 26,
    height: 32 / 26,
    letterSpacing: -0.2,
    fontWeight: FontWeight.w700,
  );

  static const headlineSm = TextStyle(
    fontFamily: family,
    fontSize: 20,
    height: 26 / 20,
    letterSpacing: -0.1,
    fontWeight: FontWeight.w700,
  );

  static const titleMd = TextStyle(
    fontFamily: family,
    fontSize: 16,
    height: 22 / 16,
    letterSpacing: 0,
    fontWeight: FontWeight.w600,
  );

  static const bodyLg = TextStyle(
    fontFamily: family,
    fontSize: 15,
    height: 22 / 15,
    letterSpacing: 0,
    fontWeight: FontWeight.w400,
  );

  static const bodyMd = TextStyle(
    fontFamily: family,
    fontSize: 13,
    height: 18 / 13,
    letterSpacing: 0,
    fontWeight: FontWeight.w400,
  );

  static const labelLg = TextStyle(
    fontFamily: family,
    fontSize: 14,
    height: 20 / 14,
    letterSpacing: 0.2,
    fontWeight: FontWeight.w600,
  );

  static const labelSm = TextStyle(
    fontFamily: family,
    fontSize: 12,
    height: 16 / 12,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w600,
  );
}

ThemeData buildRituTheme({Brightness brightness = Brightness.light}) {
  final palette = brightness == Brightness.dark
      ? RituPalette.dark
      : RituPalette.light;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: palette.primary,
    onPrimary: palette.onPrimary,
    primaryContainer: palette.primaryContainer,
    onPrimaryContainer: palette.onPrimaryContainer,
    secondary: palette.secondary,
    onSecondary: palette.onSecondary,
    secondaryContainer: palette.secondaryContainer,
    onSecondaryContainer: palette.onSecondaryContainer,
    tertiary: palette.tertiary,
    onTertiary: palette.onTertiary,
    tertiaryContainer: palette.tertiaryContainer,
    onTertiaryContainer: palette.onTertiaryContainer,
    error: palette.error,
    onError: palette.onError,
    surface: palette.surface,
    onSurface: palette.onSurface,
    surfaceContainerLowest: palette.surfaceContainerLowest,
    surfaceContainerLow: palette.surfaceContainerLow,
    surfaceContainer: palette.surfaceContainer,
    surfaceContainerHigh: palette.surfaceContainerHigh,
    surfaceContainerHighest: palette.surfaceVariant,
    onSurfaceVariant: palette.onSurfaceVariant,
    outline: palette.outline,
    outlineVariant: palette.outlineVariant,
  );

  TextStyle ink(TextStyle style) => style.copyWith(color: palette.onSurface);

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    extensions: [palette],
    scaffoldBackgroundColor: palette.surface,
    fontFamily: RituText.family,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    hoverColor: Colors.transparent,
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: palette.primary,
      selectionColor: palette.primary.withValues(alpha: 0.2),
      selectionHandleColor: palette.primary,
    ),
    textTheme: TextTheme(
      displayLarge: ink(RituText.displayLg),
      displayMedium: ink(RituText.displayLgMobile),
      headlineLarge: ink(RituText.headlineLg),
      headlineMedium: ink(RituText.headlineLgMobile),
      headlineSmall: ink(RituText.headlineSm),
      titleMedium: ink(RituText.titleMd),
      bodyLarge: ink(RituText.bodyLg),
      bodyMedium: ink(RituText.bodyMd),
      labelLarge: ink(RituText.labelLg),
      labelSmall: ink(RituText.labelSm),
    ),
  );
}
