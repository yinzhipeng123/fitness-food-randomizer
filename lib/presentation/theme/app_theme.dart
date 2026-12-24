import 'package:flutter/material.dart';

class AppColors {
  const AppColors._();

  // Light palette: warm cream + fresh natural forest green
  static const Color lightBackground = Color(0xFFFAF8F3);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceSoft = Color(0xFFF3EFE6);
  static const Color lightPrimary = Color(0xFF2E7D5B);
  static const Color lightPrimarySoft = Color(0xFFE7F3EC);
  static const Color lightBorder = Color(0xFFE8E2D6);
  static const Color lightTextPrimary = Color(0xFF1D2420);
  static const Color lightTextSecondary = Color(0xFF5D6862);
  static const Color lightWarningBg = Color(0xFFFFF5E5);
  static const Color lightWarningFg = Color(0xFF9A5B13);

  // Dark palette: deep warm charcoal + fresh sage mint
  static const Color darkBackground = Color(0xFF121714);
  static const Color darkSurface = Color(0xFF1B231F);
  static const Color darkSurfaceSoft = Color(0xFF232E28);
  static const Color darkPrimary = Color(0xFF52B788);
  static const Color darkPrimarySoft = Color(0xFF1F382C);
  static const Color darkBorder = Color(0xFF2D3932);
  static const Color darkTextPrimary = Color(0xFFF1F4F0);
  static const Color darkTextSecondary = Color(0xFFA5B3AA);
  static const Color darkWarningBg = Color(0xFF332615);
  static const Color darkWarningFg = Color(0xFFF3B76B);
}

class AppTheme {
  const AppTheme._();

  static ThemeData light() {
    const ColorScheme scheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.lightPrimary,
      onPrimary: Colors.white,
      primaryContainer: AppColors.lightPrimarySoft,
      onPrimaryContainer: Color(0xFF184D36),
      secondary: Color(0xFF4F7F67),
      onSecondary: Colors.white,
      secondaryContainer: AppColors.lightSurfaceSoft,
      onSecondaryContainer: AppColors.lightTextPrimary,
      tertiary: Color(0xFFB7793E),
      onTertiary: Colors.white,
      tertiaryContainer: AppColors.lightWarningBg,
      onTertiaryContainer: AppColors.lightWarningFg,
      error: Color(0xFFC44536),
      onError: Colors.white,
      errorContainer: Color(0xFFFCEBE9),
      onErrorContainer: Color(0xFF8C251A),
      surface: AppColors.lightSurface,
      onSurface: AppColors.lightTextPrimary,
      onSurfaceVariant: AppColors.lightTextSecondary,
      outline: AppColors.lightBorder,
      outlineVariant: Color(0xFFF0EBE0),
      shadow: Color(0x14000000),
      scrim: Color(0x66000000),
      inverseSurface: AppColors.darkSurface,
      onInverseSurface: AppColors.darkTextPrimary,
      inversePrimary: AppColors.darkPrimary,
      surfaceContainerLowest: Color(0xFFFFFFFF),
      surfaceContainerLow: AppColors.lightBackground,
      surfaceContainer: AppColors.lightSurfaceSoft,
      surfaceContainerHigh: Color(0xFFECE6DA),
      surfaceContainerHighest: Color(0xFFE4DDD0),
    );
    return _buildTheme(scheme, AppColors.lightBackground, AppColors.lightBorder);
  }

  static ThemeData dark() {
    const ColorScheme scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: AppColors.darkPrimary,
      onPrimary: Color(0xFF0A2418),
      primaryContainer: AppColors.darkPrimarySoft,
      onPrimaryContainer: Color(0xFFB7E9CE),
      secondary: Color(0xFF7BC4A1),
      onSecondary: Color(0xFF0D281B),
      secondaryContainer: AppColors.darkSurfaceSoft,
      onSecondaryContainer: AppColors.darkTextPrimary,
      tertiary: Color(0xFFE0A458),
      onTertiary: Color(0xFF2B1A06),
      tertiaryContainer: AppColors.darkWarningBg,
      onTertiaryContainer: AppColors.darkWarningFg,
      error: Color(0xFFEF7E70),
      onError: Color(0xFF3A0E09),
      errorContainer: Color(0xFF4A1D18),
      onErrorContainer: Color(0xFFFFDAD5),
      surface: AppColors.darkSurface,
      onSurface: AppColors.darkTextPrimary,
      onSurfaceVariant: AppColors.darkTextSecondary,
      outline: AppColors.darkBorder,
      outlineVariant: Color(0xFF242E28),
      shadow: Color(0x40000000),
      scrim: Color(0x99000000),
      inverseSurface: AppColors.lightSurface,
      onInverseSurface: AppColors.lightTextPrimary,
      inversePrimary: AppColors.lightPrimary,
      surfaceContainerLowest: Color(0xFF0F1411),
      surfaceContainerLow: AppColors.darkBackground,
      surfaceContainer: AppColors.darkSurface,
      surfaceContainerHigh: AppColors.darkSurfaceSoft,
      surfaceContainerHighest: Color(0xFF2C3932),
    );
    return _buildTheme(scheme, AppColors.darkBackground, AppColors.darkBorder);
  }

  static ThemeData _buildTheme(
    ColorScheme scheme,
    Color scaffoldBg,
    Color borderColor,
  ) {
    final bool isDark = scheme.brightness == Brightness.dark;
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffoldBg,
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBg,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: scheme.onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: borderColor, width: 1),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          minimumSize: const Size(0, 50),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.onSurface,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          side: BorderSide(color: borderColor, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primaryContainer,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle>((
          Set<WidgetState> states,
        ) {
          final bool selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData>((
          Set<WidgetState> states,
        ) {
          final bool selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 24,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          );
        }),
      ),
      dividerTheme: DividerThemeData(
        color: borderColor,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark
            ? AppColors.lightSurface
            : AppColors.lightTextPrimary,
        contentTextStyle: TextStyle(
          color: isDark ? AppColors.lightTextPrimary : Colors.white,
          fontSize: 14,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      textTheme: TextTheme(
        headlineMedium: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w800,
          color: scheme.onSurface,
          letterSpacing: -0.4,
          height: 1.25,
        ),
        headlineSmall: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
          letterSpacing: -0.2,
          height: 1.3,
        ),
        titleLarge: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
          height: 1.35,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
          height: 1.4,
        ),
        bodyLarge: TextStyle(
          fontSize: 15,
          color: scheme.onSurface,
          height: 1.55,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          color: scheme.onSurfaceVariant,
          height: 1.5,
        ),
        bodySmall: TextStyle(
          fontSize: 12,
          color: scheme.onSurfaceVariant,
          height: 1.45,
        ),
      ),
    );
  }
}
