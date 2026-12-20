import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
    return Scaffold(
      backgroundColor: const Color(0xFF161719),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Footprints Architectural Grey Icon
            SizedBox(
              width: 90,
              height: 90,
              child: Stack(
                children: [
                  Positioned(
                    left: 18,
                    top: 14,
                    child: Transform.rotate(
                      angle: -0.15,
                      child: Container(
                        width: 26,
                        height: 52,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE2E4E9),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFE2E4E9).withOpacity(0.55),
                              blurRadius: 20,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 18,
                    top: 4,
                    child: Transform.rotate(
                      angle: 0.15,
                      child: Container(
                        width: 26,
                        height: 52,
                        decoration: BoxDecoration(
                          color: const Color(0xFFB8BCC6),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFB8BCC6).withOpacity(0.55),
                              blurRadius: 20,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'TrackFit',
              style: TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Smart Step & Health Tracker',
              style: TextStyle(
                fontSize: 15,
                color: Color(0xFF9E9E9E),
                letterSpacing: 0.2,
              ),
            ),
            const SizedBox(height: 48),
            const SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(
                color: Color(0xFFE2E4E9),
                strokeWidth: 2.8,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
