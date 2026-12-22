import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../features/auth/presentation/screens/splash_screen.dart';
import '../features/auth/presentation/screens/login_screen.dart';
import '../features/auth/presentation/screens/register_screen.dart';
import '../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../features/dashboard/presentation/screens/main_shell.dart';
import '../features/dashboard/presentation/screens/dashboard_screen.dart';
import '../features/social/presentation/screens/community_screen.dart';
import '../features/gamification/presentation/screens/challenges_screen.dart';
import '../features/activity/presentation/screens/activity_screen.dart';
import '../features/activity/presentation/screens/day_detail_screen.dart';
import '../features/profile/presentation/screens/profile_screen.dart';
import '../features/profile/presentation/screens/edit_profile_screen.dart';
import '../features/profile/presentation/screens/bmi_details_screen.dart';
import '../core/providers/auth_provider.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authProvider);

  return GoRouter(
    initialLocation: '/splash',
    redirect: (context, state) async {
      final isLoading = authState.isLoading;
      if (isLoading) return null; // wait until auth resolves

      final user = authState.valueOrNull;
      final hasSession = user != null; // guest OR signed-in

      final isAuthRoute = state.matchedLocation.startsWith('/auth');
      final isSplash = state.matchedLocation == '/splash';
      final isOnboarding = state.matchedLocation == '/onboarding';

      // When user has a session (guest or signed-in) and hits auth routes,
      // redirect to /onboarding if this user hasn't finished, or /dashboard if completed
      if (hasSession && isAuthRoute) {
        final prefs = await SharedPreferences.getInstance();
        final userKey = 'has_completed_onboarding_${user.id}';
        final hasCompleted = prefs.getBool(userKey) ?? false;
        return hasCompleted ? '/dashboard' : '/onboarding';
      }

      // If user has no session at all and tries to access protected pages, send to login
      if (!hasSession && !isAuthRoute && !isSplash && !isOnboarding) {
        return '/auth/login';
      }

      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/auth/login', builder: (_, __) => const LoginScreen()),
      GoRoute(
          path: '/auth/register', builder: (_, __) => const RegisterScreen()),
      GoRoute(
          path: '/onboarding', builder: (_, __) => const OnboardingScreen()),
      GoRoute(
          path: '/profile/edit',
          builder: (_, __) => const EditProfileScreen()),
      GoRoute(
          path: '/profile/bmi',
          builder: (_, __) => const BmiDetailsScreen()),
      GoRoute(
          path: '/activity/day/:date',
          builder: (_, state) =>
              DayDetailScreen(dateKey: state.pathParameters['date'] ?? '')),
      ShellRoute(
        builder: (_, __, child) => MainShell(child: child),
        routes: [
          GoRoute(
              path: '/dashboard', builder: (_, __) => const DashboardScreen()),
          GoRoute(
              path: '/community', builder: (_, __) => const CommunityScreen()),
          GoRoute(
              path: '/challenges',
              builder: (_, __) => const ChallengesScreen()),
          GoRoute(
              path: '/activity', builder: (_, __) => const ActivityScreen()),
          GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
        ],
      ),
    ],
  );
});
