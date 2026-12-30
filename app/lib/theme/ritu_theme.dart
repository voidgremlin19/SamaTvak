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
    color: RituColors.onSurface,
  );

  static const displayLgMobile = TextStyle(
    fontFamily: family,
    fontSize: 30,
    height: 36 / 30,
    letterSpacing: -0.3,
    fontWeight: FontWeight.w700,
    color: RituColors.onSurface,
  );

  static const headlineLg = TextStyle(
    fontFamily: family,
    fontSize: 32,
    height: 38 / 32,
    letterSpacing: -0.3,
    fontWeight: FontWeight.w700,
    color: RituColors.onSurface,
  );

  static const headlineLgMobile = TextStyle(
    fontFamily: family,
    fontSize: 26,
    height: 32 / 26,
    letterSpacing: -0.2,
    fontWeight: FontWeight.w700,
    color: RituColors.onSurface,
  );

  static const headlineSm = TextStyle(
    fontFamily: family,
    fontSize: 20,
    height: 26 / 20,
    letterSpacing: -0.1,
    fontWeight: FontWeight.w700,
    color: RituColors.onSurface,
  );

  static const titleMd = TextStyle(
    fontFamily: family,
    fontSize: 16,
    height: 22 / 16,
    letterSpacing: 0,
    fontWeight: FontWeight.w600,
    color: RituColors.onSurface,
  );

  static const bodyLg = TextStyle(
    fontFamily: family,
    fontSize: 15,
    height: 22 / 15,
    letterSpacing: 0,
    fontWeight: FontWeight.w400,
    color: RituColors.onSurface,
  );

  static const bodyMd = TextStyle(
    fontFamily: family,
    fontSize: 13,
    height: 18 / 13,
    letterSpacing: 0,
    fontWeight: FontWeight.w400,
    color: RituColors.onSurface,
  );

  static const labelLg = TextStyle(
    fontFamily: family,
    fontSize: 14,
    height: 20 / 14,
    letterSpacing: 0.2,
    fontWeight: FontWeight.w600,
    color: RituColors.onSurface,
  );

  static const labelSm = TextStyle(
    fontFamily: family,
    fontSize: 12,
    height: 16 / 12,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w600,
    color: RituColors.onSurface,
  );
}

ThemeData buildRituTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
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
    error: RituColors.error,
    onError: RituColors.onError,
    surface: RituColors.surface,
    onSurface: RituColors.onSurface,
    surfaceContainerLowest: RituColors.surfaceContainerLowest,
    surfaceContainerLow: RituColors.surfaceContainerLow,
    surfaceContainer: RituColors.surfaceContainer,
    surfaceContainerHigh: RituColors.surfaceContainerHigh,
    surfaceContainerHighest: RituColors.surfaceVariant,
    onSurfaceVariant: RituColors.onSurfaceVariant,
    outline: RituColors.outline,
    outlineVariant: RituColors.outlineVariant,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: RituColors.surface,
    fontFamily: RituText.family,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    hoverColor: Colors.transparent,
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: RituColors.primary,
      selectionColor: Color(0x336359E8),
      selectionHandleColor: RituColors.primary,
    ),
    textTheme: const TextTheme(
      displayLarge: RituText.displayLg,
      displayMedium: RituText.displayLgMobile,
      headlineLarge: RituText.headlineLg,
      headlineMedium: RituText.headlineLgMobile,
      headlineSmall: RituText.headlineSm,
      titleMedium: RituText.titleMd,
      bodyLarge: RituText.bodyLg,
      bodyMedium: RituText.bodyMd,
      labelLarge: RituText.labelLg,
      labelSmall: RituText.labelSm,
    ),
  );
}
