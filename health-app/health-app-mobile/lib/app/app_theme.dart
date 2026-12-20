import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Charcoal Grey & Light Grey Architectural Palette
  static const charcoalBg = Color(0xFF161719);
  static const charcoalSurface = Color(0xFF202226);
  static const charcoalElevated = Color(0xFF2A2D32);
  static const charcoalBorder = Color(0xFF34383E);

  static const lightGreyPrimary = Color(0xFFE2E4E9);
  static const lightGreySecondary = Color(0xFFB8BCC6);
  static const lightGreyMuted = Color(0xFF8D929C);
  static const lightGreySurface = Color(0xFFF2F3F5);
  static const lightGreyBg = Color(0xFFE8EAEE);
  static const lightGreyBorder = Color(0xFFD5D8DF);

  // Semantic accents (refined to pair with charcoal & light grey)
  static const accentEmerald = Color(0xFF4ADE80);
  static const accentSky = Color(0xFF7DD3FC);
  static const accentAmber = Color(0xFFFBBF24);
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
        scaffoldBackgroundColor: bgLight,
        dividerColor: borderLight,
        colorScheme: const ColorScheme.light(
          primary: charcoalBg,
          onPrimary: lightGreySurface,
          secondary: charcoalElevated,
          onSecondary: lightGreySurface,
          surface: surfaceLight,
          onSurface: textLight,
          onSurfaceVariant: secondaryTextLight,
          outline: borderLight,
          error: errorColor,
          onError: lightGreySurface,
        ),
        textTheme: GoogleFonts.interTextTheme().apply(
          bodyColor: textLight,
          displayColor: textLight,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: bgLight,
          foregroundColor: textLight,
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
        iconTheme: const IconThemeData(color: textLight),
        dividerTheme: const DividerThemeData(color: borderLight, thickness: 1),
        cardTheme: CardThemeData(
          color: surfaceLight,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: borderLight, width: 1),
          ),
        ),
        bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: surfaceLight,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: surfaceLight,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: borderLight),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: bgLight,
          hintStyle: const TextStyle(color: secondaryTextLight),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: borderLight),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: borderLight),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: charcoalBg, width: 1.4),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: charcoalBg,
            foregroundColor: lightGreySurface,
            minimumSize: const Size(64, 48),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(foregroundColor: charcoalBg),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: charcoalBg,
            side: const BorderSide(color: borderLight),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          ),
        ),
        progressIndicatorTheme: const ProgressIndicatorThemeData(
          color: charcoalBg,
          linearTrackColor: borderLight,
        ),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: charcoalSurface,
          contentTextStyle: const TextStyle(color: textDark),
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
