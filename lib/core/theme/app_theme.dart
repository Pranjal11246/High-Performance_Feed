import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  static ThemeData dark() {
    const bg = Color(0xFF0D0D0F);
    const surface = Color(0xFF1A1A1F);
    const card = Color(0xFF212128);
    const accent = Color(0xFF7C6AF7);
    const accentLight = Color(0xFFAB9EFF);

    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bg,
      colorScheme: const ColorScheme.dark(
        primary: accent,
        secondary: accentLight,
        surface: surface,
      ),
      cardColor: card,
      fontFamily: 'Roboto',
      appBarTheme: const AppBarTheme(
        backgroundColor: bg,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
        ),
      ),
      textTheme: const TextTheme(
        headlineSmall: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 20,
        ),
        bodyMedium: TextStyle(
          color: Color(0xFFB0B0C0),
          fontSize: 14,
          height: 1.5,
        ),
        labelSmall: TextStyle(
          color: Color(0xFF6B6B80),
          fontSize: 12,
        ),
      ),
      splashFactory: NoSplash.splashFactory,
    );
  }
}
