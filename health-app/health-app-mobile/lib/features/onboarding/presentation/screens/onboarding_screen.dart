import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/app_theme.dart';
import '../../../../core/providers/auth_provider.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageController = PageController();
  int _currentPage = 0;

  final _pages = [
    {
      'title': 'Track Steps & Movement',
      'subtitle': 'Zero effort. Your phone automatically tracks your daily steps, calories burned, distance and active time.',
      'icon': Icons.directions_walk_rounded,
      'color': AppTheme.primaryGreen,
    },
    {
      'title': 'Compete in Squad Battles',
      'subtitle': 'Join private communities, walk with friends, send cheers, and win live weekly group battles.',
      'icon': Icons.groups_rounded,
      'color': AppTheme.secondaryTeal,
    },
    {
      'title': 'Level Up & Unlock Rewards',
      'subtitle': 'Earn XP, coins, achievement badges, and advance your virtual fitness journey across India.',
      'icon': Icons.emoji_events_rounded,
      'color': AppTheme.warningAmber,
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _currentPage = i),
                itemBuilder: (_, i) {
                  final p = _pages[i];
                  return Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            color: (p['color'] as Color).withOpacity(0.12),
                            borderRadius: BorderRadius.circular(32),
                          ),
                          child: Icon(p['icon'] as IconData, size: 64, color: p['color'] as Color),
                        ),
                        const SizedBox(height: 40),
                        Text(
                          p['title'] as String,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          p['subtitle'] as String,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15,
                            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.65),
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      _pages.length,
                      (i) => AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: _currentPage == i ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _currentPage == i
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).colorScheme.primary.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: () {
                        if (_currentPage < _pages.length - 1) {
                          _pageController.nextPage(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOut,
                          );
                        } else {
                          context.go('/auth/login');
                        }
                      },
                      child: Text(_currentPage == _pages.length - 1 ? 'Get Started' : 'Next'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Show "Continue as Guest" only on last onboarding page
                  if (_currentPage == _pages.length - 1)
                    OutlinedButton.icon(
                      icon: const Icon(Icons.person_outline_rounded, size: 18),
                      label: const Text('Continue as Guest'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 50),
                      ),
                      onPressed: () async {
                        await ref.read(authProvider.notifier).continueAsGuest();
                        if (context.mounted) context.go('/dashboard');
                      },
                    )
                  else
                    TextButton(
                      onPressed: () => context.go('/auth/login'),
                      child: const Text('Already have an account? Sign In'),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
