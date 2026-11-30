import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Vibrant Purple Theme (as shown in reference designs)
  static const primaryPurple = Color(0xFF7B39FD);
  static const primaryPurpleDark = Color(0xFF7B39FD);
  static const primaryPurpleLight = Color(0xFFA573FF);

  // Backward compatibility aliases
  static const primaryGreen = primaryPurple;
  static const primaryGreenDark = primaryPurpleDark;

  static const bgLight = Color(0xFFF7F8FA);
  static const bgDark = Color(0xFF181A20); // Dark theme scaffold background
  static const surfaceLight = Color(0xFFFFFFFF);
  static const surfaceDark = Color(0xFF1F222B); // Dark card & input background
  static const cardDark = Color(0xFF1F222B);
  static const textLight = Color(0xFF181A20);
  static const textDark = Color(0xFFFFFFFF);
  static const secondaryTextLight = Color(0xFF7E8494);
  static const secondaryTextDark = Color(0xFF9E9E9E);
  static const borderLight = Color(0xFFE5E7EB);
  static const borderDark = Color(0xFF262A34);

  // Buttons & pills
  static const buttonDark = Color(0xFF262A34);
  static const buttonDarkSecondary = Color(0xFF35383F);
  static const buttonPurple = Color(0xFF7B39FD);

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
          seedColor: primaryPurple,
          brightness: Brightness.light,
          primary: primaryPurple,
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
            backgroundColor: primaryPurple,
            foregroundColor: Colors.white,
            minimumSize: const Size(64, 48),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
      );

  static ThemeData get darkTheme => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bgDark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryPurple,
          brightness: Brightness.dark,
          primary: primaryPurple,
          onPrimary: Colors.white,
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
            backgroundColor: primaryPurple,
            foregroundColor: Colors.white,
            minimumSize: const Size(64, 52),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
            textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
      );
}
