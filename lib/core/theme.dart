import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// HR Profi brendi: to'q ko'k + ochiq limon urg'u (hujjatdagi brend yo'nalishi).
class AppTheme {
  static const navy = Color(0xFF0B1F3A);
  static const ink = Color(0xFF12263F);
  static const sky = Color(0xFF1E4D7B);
  static const mist = Color(0xFFE8EEF5);
  static const sand = Color(0xFFF7F4EE);
  static const accent = Color(0xFFC9A227);
  static const danger = Color(0xFFB42318);
  static const success = Color(0xFF1F7A4D);

  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: sky,
        primary: navy,
        secondary: accent,
        surface: sand,
        error: danger,
        brightness: Brightness.light,
      ),
    );
    final text = GoogleFonts.manropeTextTheme(base.textTheme).apply(
      bodyColor: ink,
      displayColor: navy,
    );
    return base.copyWith(
      textTheme: text,
      scaffoldBackgroundColor: sand,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: navy,
        titleTextStyle: GoogleFonts.manrope(
          fontWeight: FontWeight.w700,
          fontSize: 18,
          color: navy,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.85),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: mist),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: mist),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: sky, width: 1.4),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: navy,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: GoogleFonts.manrope(fontWeight: FontWeight.w700, fontSize: 16),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: navy,
          minimumSize: const Size.fromHeight(52),
          side: const BorderSide(color: navy),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white.withValues(alpha: 0.94),
        indicatorColor: mist,
        labelTextStyle: WidgetStatePropertyAll(
          GoogleFonts.manrope(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
