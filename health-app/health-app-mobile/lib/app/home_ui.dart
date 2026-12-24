import 'package:flutter/material.dart';

/// Shared design tokens and visual primitives matching the Homepage
/// (Light Frosted Airy & Emerald-Teal).
class HomeUi {
  HomeUi._();

  static const Color bgCanvas = Color(0xFFEDF2F7);
  static const Color cardSurface = Color(0xFFFFFFFF);
  static const Color cardElevated = Color(0xFFF4F7FA);
  static const Color cardBorder = Color(0xFFE6ECF2);
  static const Color textPrimary = Color(0xFF142033);
  static const Color textSecondary = Color(0xFF475569);
  static const Color mutedText = Color(0xFF64748B);
  static const Color tealAccent = Color(0xFF0D9488);
  static const Color emeraldAccent = Color(0xFF10B981);
  static const Color emeraldDark = Color(0xFF059669);
  static const Color mintBg = Color(0xFFE6F7EE);
  static const Color amberAccent = Color(0xFFF97316);
  static const Color coralAccent = Color(0xFFEF4444);
  static const Color skyAccent = Color(0xFF0284C7);

  static BoxDecoration cardDecoration({
    double radius = 24,
    Color? color,
    Color? borderColor,
  }) {
    return BoxDecoration(
      color: color ?? cardSurface,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: borderColor ?? Colors.white.withOpacity(0.95),
      ),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF0F172A).withOpacity(0.06),
          blurRadius: 22,
          offset: const Offset(0, 8),
        ),
      ],
    );
  }

  static BoxDecoration subtleCardDecoration({
    double radius = 16,
    Color? color,
    Color? borderColor,
  }) {
    return BoxDecoration(
      color: color ?? cardElevated,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor ?? cardBorder),
    );
  }
}

/// Clean light frosted-wave backdrop for all non-homepage screens,
/// keeping the scenic sunrise photo exclusive to the homepage.
class HomeBackdrop extends StatelessWidget {
  final Widget child;
  const HomeBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: Container(color: HomeUi.bgCanvas),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: Image.asset(
              'assets/images/light_wave_bg.png',
              fit: BoxFit.cover,
              alignment: Alignment.center,
            ),
          ),
        ),
        child,
      ],
    );
  }
}
