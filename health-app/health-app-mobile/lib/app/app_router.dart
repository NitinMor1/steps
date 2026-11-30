import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../features/auth/presentation/screens/splash_screen.dart';
import '../features/auth/presentation/screens/login_screen.dart';
import '../features/auth/presentation/screens/register_screen.dart';
import '../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../features/dashboard/presentation/screens/main_shell.dart';
import '../features/dashboard/presentation/screens/dashboard_screen.dart';
import '../features/social/presentation/screens/community_screen.dart';
import '../features/gamification/presentation/screens/challenges_screen.dart';
import '../features/activity/presentation/screens/activity_screen.dart';
import '../features/profile/presentation/screens/profile_screen.dart';
import '../core/providers/auth_provider.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authProvider);

  return GoRouter(
    initialLocation: '/splash',
    redirect: (context, state) {
      final isLoading = authState.isLoading;
      if (isLoading) return null; // wait until auth resolves

      final user = authState.valueOrNull;
      final hasSession = user != null; // guest OR signed-in
      final isSignedIn = hasSession && user.isGuest == false; // real account only

      final isAuthRoute = state.matchedLocation.startsWith('/auth');
      final isPublicRoute = isAuthRoute ||
          state.matchedLocation == '/splash' ||
          state.matchedLocation == '/onboarding';

      // No session at all -> redirect to onboarding for protected routes
      if (!hasSession && !isPublicRoute) return '/onboarding';

      // Only block auth routes for SIGNED-IN (non-guest) users.
      // Guests must be allowed to visit /auth/login to upgrade their account.
      if (isSignedIn && isAuthRoute && state.matchedLocation != '/splash') {
        return '/dashboard';
      }

      // Block onboarding/splash if already has any session
      if (hasSession &&
          (state.matchedLocation == '/onboarding' ||
              state.matchedLocation == '/splash')) {
        return '/dashboard';
      }

      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingScreen()),
      GoRoute(path: '/auth/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/auth/register', builder: (_, __) => const RegisterScreen()),
      ShellRoute(
        builder: (_, __, child) => MainShell(child: child),
        routes: [
          GoRoute(path: '/dashboard', builder: (_, __) => const DashboardScreen()),
          GoRoute(path: '/community', builder: (_, __) => const CommunityScreen()),
          GoRoute(path: '/challenges', builder: (_, __) => const ChallengesScreen()),
          GoRoute(path: '/activity', builder: (_, __) => const ActivityScreen()),
          GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
        ],
      ),
    ],
  );
});
