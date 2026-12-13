import 'package:material_ui/material_ui.dart';

class EatsquadColors {
  static const Color darkBg = Color(0xFF0A0B0E);
  static const Color darkSurface = Color(0xFF14171E);
  static const Color darkElevated = Color(0xFF1C2029);
  static const Color amber = Color(0xFFFACC15);
  static const Color amberDark = Color(0xFFEAB308);
  static const Color scaffoldBg = Color(0xFF0A0B0E);
  static const Color cardBg = Color(0xFF14171E);
  static const Color border = Color(0xFF232834);
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFF9CA3AF);
  static const Color veg = Color(0xFF22C55E);
  static const Color nonVeg = Color(0xFFEF4444);
}

class AppTheme {
  static ThemeData light() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: EatsquadColors.scaffoldBg,
      colorScheme: const ColorScheme.dark(
        primary: EatsquadColors.amber,
        onPrimary: Color(0xFF0A0B0E),
        secondary: EatsquadColors.amberDark,
        surface: EatsquadColors.cardBg,
        onSurface: EatsquadColors.textPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: EatsquadColors.darkBg,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: EatsquadColors.cardBg,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: EatsquadColors.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: EatsquadColors.darkElevated,
        hintStyle: const TextStyle(color: EatsquadColors.textSecondary, fontSize: 14),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: EatsquadColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: EatsquadColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: EatsquadColors.amber, width: 1.4),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: EatsquadColors.amber,
          foregroundColor: const Color(0xFF0A0B0E),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}
