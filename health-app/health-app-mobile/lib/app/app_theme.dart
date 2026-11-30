import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const primaryGreen = Color(0xFF00E676);
  static const primaryGreenDark = Color(0xFF00E676);
  static const bgLight = Color(0xFFF7F9F7);
  static const bgDark = Color(0xFF070E0B);
  static const surfaceLight = Color(0xFFFFFFFF);
  static const surfaceDark = Color(0xFF0F1A15);
  static const textLight = Color(0xFF17211B);
  static const textDark = Color(0xFFF2F5F2);
  static const secondaryTextLight = Color(0xFF748078);
  static const secondaryTextDark = Color(0xFF8B9E94);
  static const borderLight = Color(0xFFE5EBE6);
  static const borderDark = Color(0xFF1B2E24);

  static const activityColor = Color(0xFFFF9100);
  static const secondaryTeal = Color(0xFF00B0FF);
  static const warningAmber = Color(0xFFFFAB00);
  static const hydrationColor = Color(0xFF00B0FF);
  static const sleepColor = Color(0xFFA855F7);
  static const errorColor = Color(0xFFE53E3E);

  static ThemeData get lightTheme => ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: bgLight,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryGreen,
          brightness: Brightness.light,
          primary: primaryGreen,
          onPrimary: Colors.white,
          surface: surfaceLight,
        ),
        textTheme: GoogleFonts.interTextTheme().apply(
          bodyColor: textLight,
          displayColor: textLight,
        ),
        cardTheme: CardThemeData(
          color: surfaceLight,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: borderLight, width: 1),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryGreen,
            foregroundColor: Colors.white,
            minimumSize: const Size(64, 48),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
      );

  static ThemeData get darkTheme => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bgDark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryGreenDark,
          brightness: Brightness.dark,
          primary: primaryGreenDark,
          onPrimary: bgDark,
          surface: surfaceDark,
        ),
        textTheme: GoogleFonts.interTextTheme().apply(
          bodyColor: textDark,
          displayColor: textDark,
        ),
        cardTheme: CardThemeData(
          color: surfaceDark,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: borderDark, width: 1),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryGreenDark,
            foregroundColor: bgDark,
            minimumSize: const Size(64, 48),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
      );
}
