import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Deep Forest Charcoal & Mint Emerald Palette
  static const charcoalBg = Color(0xFF0C120E);
  static const charcoalSurface = Color(0xFF141E18);
  static const charcoalElevated = Color(0xFF1B2820);
  static const charcoalBorder = Color(0xFF233329);

  static const lightGreyPrimary = Color(0xFF2CE59B);
  static const lightGreySecondary = Color(0xFF7D8C83);
  static const lightGreyMuted = Color(0xFF7D8C83);
  static const lightGreySurface = Color(0xFFF3F6F4);
  static const lightGreyBg = Color(0xFFEBF1ED);
  static const lightGreyBorder = Color(0xFFD0DDD5);

  // Semantic accents
  static const accentEmerald = Color(0xFF2CE59B);
  static const accentSky = Color(0xFF7DD3FC);
  static const accentAmber = Color(0xFFF5A623);
  static const accentCoral = Color(0xFFF87171);

  // Compatibility aliases for existing screens
  static const primaryPurple = lightGreyPrimary;
  static const primaryPurpleDark = lightGreySecondary;
  static const primaryPurpleLight = lightGreyPrimary;
  static const primaryGreen = lightGreyPrimary;
  static const primaryGreenDark = lightGreySecondary;

  static const bgLight = lightGreyBg;
  static const bgDark = charcoalBg;
  static const surfaceLight = lightGreySurface;
  static const surfaceDark = charcoalSurface;
  static const cardDark = charcoalSurface;
  static const textLight = Color(0xFF161719);
  static const textDark = Color(0xFFF5F6F8);
  static const secondaryTextLight = Color(0xFF5F6570);
  static const secondaryTextDark = lightGreyMuted;
  static const borderLight = lightGreyBorder;
  static const borderDark = charcoalBorder;

  // Buttons & pills
  static const buttonDark = charcoalElevated;
  static const buttonDarkSecondary = charcoalBorder;
  static const buttonPurple = lightGreyPrimary;

  static const activityColor = lightGreyPrimary;
  static const secondaryTeal = lightGreySecondary;
  static const warningAmber = accentAmber;
  static const hydrationColor = accentSky;
  static const sleepColor = lightGreySecondary;
  static const errorColor = accentCoral;

  static ThemeData get lightTheme => ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFEDF2F7),
        dividerColor: const Color(0xFFE6ECF2),
        colorScheme: const ColorScheme.light(
          primary: Color(0xFF059669),
          onPrimary: Colors.white,
          secondary: Color(0xFF0D9488),
          onSecondary: Colors.white,
          surface: Color(0xFFFFFFFF),
          onSurface: Color(0xFF142033),
          onSurfaceVariant: Color(0xFF475569),
          outline: Color(0xFFE6ECF2),
          error: Color(0xFFEF4444),
          onError: Colors.white,
        ),
        textTheme: GoogleFonts.plusJakartaSansTextTheme().apply(
          bodyColor: const Color(0xFF142033),
          displayColor: const Color(0xFF142033),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          foregroundColor: Color(0xFF142033),
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
        iconTheme: const IconThemeData(color: Color(0xFF142033)),
        dividerTheme: const DividerThemeData(color: Color(0xFFE6ECF2), thickness: 1),
        cardTheme: CardThemeData(
          color: const Color(0xFFFFFFFF),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(color: Colors.white.withOpacity(0.95), width: 1),
          ),
        ),
        bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: Color(0xFFFFFFFF),
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          ),
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: const Color(0xFFFFFFFF),
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: const BorderSide(color: Color(0xFFE6ECF2)),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFFF4F7FA),
          hintStyle: const TextStyle(color: Color(0xFF64748B)),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE6ECF2)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE6ECF2)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFF059669), width: 1.4),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF059669),
            foregroundColor: Colors.white,
            minimumSize: const Size(64, 48),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(foregroundColor: const Color(0xFF059669)),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFF142033),
            side: const BorderSide(color: Color(0xFFE6ECF2)),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          ),
        ),
        progressIndicatorTheme: const ProgressIndicatorThemeData(
          color: Color(0xFF059669),
          linearTrackColor: Color(0xFFE6ECF2),
        ),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: const Color(0xFF142033),
          contentTextStyle: const TextStyle(color: Colors.white),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          behavior: SnackBarBehavior.floating,
        ),
      );

  static ThemeData get darkTheme => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bgDark,
        dividerColor: borderDark,
        colorScheme: const ColorScheme.dark(
          primary: lightGreyPrimary,
          onPrimary: charcoalBg,
          secondary: lightGreySecondary,
          onSecondary: charcoalBg,
          surface: surfaceDark,
          onSurface: textDark,
          onSurfaceVariant: lightGreyMuted,
          outline: borderDark,
          error: errorColor,
          onError: charcoalBg,
        ),
        textTheme: GoogleFonts.interTextTheme().apply(
          bodyColor: textDark,
          displayColor: textDark,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: bgDark,
          foregroundColor: textDark,
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
        iconTheme: const IconThemeData(color: lightGreyPrimary),
        dividerTheme: const DividerThemeData(color: borderDark, thickness: 1),
        cardTheme: CardThemeData(
          color: surfaceDark,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: borderDark, width: 1),
          ),
        ),
        bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: surfaceDark,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: surfaceDark,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: borderDark),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: charcoalElevated,
          hintStyle: const TextStyle(color: lightGreyMuted),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: borderDark),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: borderDark),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: lightGreyPrimary, width: 1.4),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: lightGreyPrimary,
            foregroundColor: charcoalBg,
            minimumSize: const Size(64, 52),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(foregroundColor: lightGreyPrimary),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: lightGreyPrimary,
            side: const BorderSide(color: borderDark),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          ),
        ),
        progressIndicatorTheme: const ProgressIndicatorThemeData(
          color: lightGreyPrimary,
          linearTrackColor: charcoalElevated,
        ),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: charcoalElevated,
          contentTextStyle: const TextStyle(color: textDark),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          behavior: SnackBarBehavior.floating,
        ),
      );
}
