import 'package:flutter/material.dart';
import 'config.dart';

/// هوية Resto البصرية: برقوقي ونحاسي + خط Almarai
class AppTheme {
  AppTheme._();

  static const Color brandDark = Color(AppConfig.brandDarkValue);
  static const Color brand = Color(AppConfig.brandValue);
  static const Color sidebar = Color(AppConfig.sidebarValue);
  static const Color sidebarHover = Color(AppConfig.sidebarHoverValue);
  static const Color copper = Color(0xFFD89B73);
  static const Color ivory = Color(0xFFFFF3E9);

  static Color? organizationColor(Object? value) {
    if (value is! String || !RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(value))
      return null;
    return Color(int.parse(value.substring(1), radix: 16) | 0xFF000000);
  }

  static ThemeData light({Color? primary, Color? accent}) {
    final base = ThemeData(
      useMaterial3: true,
      fontFamily: 'Almarai',
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary ?? sidebar,
        primary: primary ?? sidebar,
        secondary: accent ?? copper,
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: const Color(0xFFF9F1EC),
    );

    return base.copyWith(
      appBarTheme: AppBarTheme(
        backgroundColor: base.colorScheme.surface,
        foregroundColor: const Color(0xFF1F2937),
        elevation: 0.5,
        titleTextStyle: base.textTheme.titleLarge?.copyWith(
          color: const Color(0xFF1F2937),
          fontWeight: FontWeight.w700,
          fontSize: 18,
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: primary ?? sidebar,
        selectedIconTheme: const IconThemeData(color: brandDark),
        unselectedIconTheme: const IconThemeData(color: Colors.white70),
        selectedLabelTextStyle: base.textTheme.labelMedium?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
        unselectedLabelTextStyle: base.textTheme.labelMedium?.copyWith(
          color: Colors.white70,
        ),
        indicatorColor: accent ?? copper,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: base.colorScheme.surface,
        indicatorColor: (accent ?? copper).withValues(alpha: 0.35),
        elevation: 1,
      ),
      drawerTheme: DrawerThemeData(backgroundColor: primary ?? sidebar),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary ?? brand,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: const EdgeInsets.symmetric(vertical: 6),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        filled: true,
        fillColor: base.colorScheme.surface,
      ),
    );
  }
}
