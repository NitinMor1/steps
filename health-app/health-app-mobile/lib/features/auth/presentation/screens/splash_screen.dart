import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../app/home_ui.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/services/step_tracker_service.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    // Eagerly warm up step tracking and persistent notification bar immediately
    ref.read(stepTrackerProvider);

    await Future.delayed(const Duration(milliseconds: 1400));
    if (!mounted) return;

    final prefs = await SharedPreferences.getInstance();
    // Wait for auth state to load
    final authState = ref.read(authProvider);
    final user = authState.valueOrNull;
    final isSignedIn = user != null && user.isGuest == false;

    final userKey = user != null ? 'has_completed_onboarding_${user.id}' : 'has_completed_onboarding';
    final hasCompletedOnboarding = prefs.getBool(userKey) ?? false;

    if (isSignedIn) {
      if (!hasCompletedOnboarding) {
        context.go('/onboarding');
      } else {
        context.go('/dashboard');
      }
    } else {
      // Not logged in or guest → show login screen
      context.go('/auth/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Top soft sunrise & emerald-teal gradient (pure theme, no image)
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFFE6F7EE), // HomeUi.mintBg
                    Color(0xFFEDF2F7), // HomeUi.bgCanvas
                    Color(0xFFFFF4E6), // subtle warm sunrise tint
                  ],
                  stops: [0.0, 0.55, 1.0],
                ),
              ),
            ),
          ),

          // Soft decorative emerald glow (top-right)
          Positioned(
            top: -size.width * 0.18,
            right: -size.width * 0.12,
            child: Container(
              width: size.width * 0.65,
              height: size.width * 0.65,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    HomeUi.tealAccent.withOpacity(0.16),
                    HomeUi.tealAccent.withOpacity(0.0),
                  ],
                ),
              ),
            ),
          ),

          // Soft decorative warm sunrise glow (top-left)
          Positioned(
            top: size.height * 0.08,
            left: -size.width * 0.2,
            child: Container(
              width: size.width * 0.7,
              height: size.width * 0.7,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    HomeUi.amberAccent.withOpacity(0.12),
                    HomeUi.amberAccent.withOpacity(0.0),
                  ],
                ),
              ),
            ),
          ),

          // Curved white wave sheet matching the login page
          Positioned(
            top: size.height * 0.48,
            left: 0,
            right: 0,
            bottom: 0,
            child: ClipPath(
              clipper: _SplashWaveClipper(),
              child: Container(
                color: Colors.white,
              ),
            ),
          ),

          // Centered WalkIndia branding
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // WalkIndia App Logo
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: HomeUi.emeraldDark.withOpacity(0.24),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Image.asset(
                      'assets/icons/walkindia_logo.png',
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'WalkIndia',
                  style: TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    color: HomeUi.textPrimary,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Smart Step & Health Tracker',
                  style: TextStyle(
                    fontSize: 15,
                    color: HomeUi.textSecondary,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(height: 48),
                const SizedBox(
                  width: 26,
                  height: 26,
                  child: CircularProgressIndicator(
                    color: HomeUi.emeraldDark,
                    strokeWidth: 2.8,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SplashWaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    return Path()
      ..moveTo(0, 26)
      ..quadraticBezierTo(w * 0.25, -4, w * 0.58, 12)
      ..quadraticBezierTo(w * 0.84, 24, w, 46)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
