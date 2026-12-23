import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/services/step_tracker_service.dart';

class MainShell extends ConsumerWidget {
  final Widget child;
  const MainShell({super.key, required this.child});

  int _currentIndex(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    if (location.startsWith('/community')) return 1;
    if (location.startsWith('/challenges')) return 2;
    if (location.startsWith('/activity')) return 3;
    if (location.startsWith('/profile')) return 4;
    return 0; // dashboard / home
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(stepTrackerProvider);
    final location = GoRouterState.of(context).matchedLocation;
    final hideBottomBar =
        location == '/profile/edit' || location == '/profile/bmi';
    final index = _currentIndex(context);

    return Scaffold(
      extendBody: !hideBottomBar,
      backgroundColor: index == 0 ? const Color(0xFFEDF2F7) : const Color(0xFF0A1014),
      body: child,
      bottomNavigationBar: hideBottomBar
          ? null
          : _FloatingGlassNavBar(
        selectedIndex: index,
        onTap: (i) {
          switch (i) {
            case 0:
              context.go('/dashboard');
              break;
            case 1:
              context.go('/community');
              break;
            case 2:
              context.go('/challenges');
              break;
            case 3:
              context.go('/activity');
              break;
            case 4:
              context.go('/profile');
              break;
          }
        },
      ),
    );
  }
}

class _FloatingGlassNavBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onTap;

  const _FloatingGlassNavBar({
    required this.selectedIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final isLightHome = selectedIndex == 0;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: EdgeInsets.only(
            left: 8,
            right: 8,
            top: 8,
            bottom: bottomPadding > 0 ? bottomPadding : 10,
          ),
          decoration: BoxDecoration(
            color: isLightHome
                ? Colors.white.withOpacity(0.96)
                : const Color(0xFF101920).withOpacity(0.96),
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(22)),
            border: Border(
              top: BorderSide(
                color: isLightHome
                    ? const Color(0xFFE2E8F0)
                    : Colors.white.withOpacity(0.08),
                width: 1,
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: isLightHome
                    ? const Color(0xFF0F172A).withOpacity(0.06)
                    : Colors.black.withOpacity(0.45),
                blurRadius: 20,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _NavItem(
                icon: Icons.home_rounded,
                label: 'Home',
                isSelected: selectedIndex == 0,
                isLightMode: isLightHome,
                onTap: () => onTap(0),
              ),
              _NavItem(
                icon: Icons.groups_rounded,
                label: 'Community',
                isSelected: selectedIndex == 1,
                isLightMode: isLightHome,
                onTap: () => onTap(1),
              ),
              _NavItem(
                icon: Icons.emoji_events_outlined,
                label: 'Challenges',
                isSelected: selectedIndex == 2,
                isLightMode: isLightHome,
                onTap: () => onTap(2),
              ),
              _NavItem(
                icon: Icons.monitor_heart_outlined,
                label: 'Activity',
                isSelected: selectedIndex == 3,
                isLightMode: isLightHome,
                onTap: () => onTap(3),
              ),
              _NavItem(
                icon: Icons.person_rounded,
                label: 'Profile',
                isSelected: selectedIndex == 4,
                isLightMode: isLightHome,
                onTap: () => onTap(4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final bool isLightMode;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.isLightMode,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor =
        isLightMode ? const Color(0xFF059669) : const Color(0xFF2CE59B);
    final inactiveColor =
        isLightMode ? const Color(0xFF64748B) : const Color(0xFF8B9BA8);

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedScale(
                scale: isSelected ? 1.08 : 1.0,
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutBack,
                child: Icon(
                  icon,
                  color: isSelected ? activeColor : inactiveColor,
                  size: 24,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isSelected ? activeColor : inactiveColor,
                  fontSize: 10.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              const SizedBox(height: 6),
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                height: 2.5,
                width: isSelected ? 32 : 0,
                decoration: BoxDecoration(
                  color: isSelected ? activeColor : Colors.transparent,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
