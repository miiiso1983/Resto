import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'config.dart';

/// هوية Resto البصرية: برقوقي ونحاسي + خط Cairo
class AppTheme {
  AppTheme._();

  static const Color brandDark = Color(AppConfig.brandDarkValue);
  static const Color brand = Color(AppConfig.brandValue);
  static const Color sidebar = Color(AppConfig.sidebarValue);
  static const Color sidebarHover = Color(AppConfig.sidebarHoverValue);

  static Color? organizationColor(Object? value) {
    if (value is! String || !RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(value)) return null;
    return Color(int.parse(value.substring(1), radix: 16) | 0xFF000000);
  }

  static TextStyle _text(bool useCairo, {Color? color, FontWeight? weight, double? size}) {
    final style = TextStyle(color: color, fontWeight: weight, fontSize: size);
    return useCairo ? GoogleFonts.cairo(textStyle: style) : style;
  }

  static ThemeData light({Color? primary, Color? accent}) {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary ?? sidebar,
        primary: primary ?? sidebar,
        secondary: accent ?? brandDark,
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: const Color(0xFFf8f4f7),
    );

    final useCairo = GoogleFonts.config.allowRuntimeFetching;
    final textTheme = useCairo ? GoogleFonts.cairoTextTheme(base.textTheme) : base.textTheme;

    return base.copyWith(
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1F2937),
        elevation: 0.5,
        titleTextStyle: _text(useCairo, color: const Color(0xFF1F2937), weight: FontWeight.w700, size: 18),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: primary ?? sidebar,
        selectedIconTheme: const IconThemeData(color: Colors.white),
        unselectedIconTheme: const IconThemeData(color: Colors.white70),
        selectedLabelTextStyle: _text(useCairo, color: Colors.white, weight: FontWeight.bold),
        unselectedLabelTextStyle: _text(useCairo, color: Colors.white70),
        indicatorColor: accent ?? sidebarHover,
      ),
      drawerTheme: DrawerThemeData(backgroundColor: primary ?? sidebar),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary ?? brand,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.symmetric(vertical: 6),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        filled: true,
        fillColor: Colors.white,
      ),
    );
  }
}
