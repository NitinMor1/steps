import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/models/user_model.dart';
import '../../../../core/providers/theme_provider.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/widgets/health_card.dart';
import '../../../../app/app_theme.dart';

final persistentNotificationProvider =
    StateNotifierProvider<PersistentNotificationNotifier, bool>((ref) {
  return PersistentNotificationNotifier();
});

class PersistentNotificationNotifier extends StateNotifier<bool> {
  PersistentNotificationNotifier() : super(true) {
    _load();
  }

  Future<void> _load() async {
    state = await NotificationService().isPersistentNotificationEnabled();
  }

  Future<void> toggle(bool value) async {
    state = value;
    await NotificationService().setPersistentNotificationEnabled(value);
  }
}

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(themeModeProvider);
    final authState = ref.watch(authProvider);
    final user = authState.valueOrNull;
    final isGuest = user?.isGuest ?? true;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile & Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [

          // ── 🔔 Guest banner — save your data ───────────────────────────
          if (isGuest) ...[
            _GuestSignInBanner(onSignIn: () => context.go('/auth/login')),
            const SizedBox(height: 16),
          ],

          // ── Avatar + name ──────────────────────────────────────────────
          Center(
            child: Column(
              children: [
                _buildAvatar(user),
                const SizedBox(height: 10),
                Text(
                  user?.name ?? 'Guest',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
                if (user?.email != null)
                  Text(
                    user!.email!,
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6)),
                  ),
                if (isGuest)
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.orange.withOpacity(0.4)),
                    ),
                    child: const Text(
                      '👤 Guest Mode',
                      style: TextStyle(fontSize: 12, color: Colors.orange, fontWeight: FontWeight.w600),
                    ),
                  )
                else
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryGreen.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.verified_rounded, size: 14, color: AppTheme.primaryGreen),
                        const SizedBox(width: 4),
                        Text(
                          _authModeLabel(user?.authMode),
                          style: const TextStyle(fontSize: 12, color: AppTheme.primaryGreen, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ── Theme toggle ───────────────────────────────────────────────
          HealthCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Theme Mode', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                    ButtonSegment(value: ThemeMode.system, label: Text('Auto')),
                    ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                  ],
                  selected: {theme},
                  onSelectionChanged: (s) => ref.read(themeModeProvider.notifier).setTheme(s.first),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ── Notification Bar & Live Tracking Settings ────────────────────
          HealthCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Live Tracking & Notifications', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryGreen.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.notifications_active_rounded, color: AppTheme.primaryGreen, size: 22),
                  ),
                  title: const Text('Live Status in Notification Bar', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                  subtitle: const Text('Show live steps, calories & distance on lock screen (ON by default)', style: TextStyle(fontSize: 12)),
                  value: ref.watch(persistentNotificationProvider),
                  onChanged: (val) => ref.read(persistentNotificationProvider.notifier).toggle(val),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ── Settings list ──────────────────────────────────────────────
          HealthCard(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.flag_outlined),
                  title: const Text('Daily Goals'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {},
                ),
                ListTile(
                  leading: const Icon(Icons.notifications_outlined),
                  title: const Text('Smart Reminders'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {},
                ),
                ListTile(
                  leading: const Icon(Icons.devices_outlined),
                  title: const Text('Connected Platforms'),
                  subtitle: const Text('Health Connect / HealthKit'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {},
                ),
                ListTile(
                  leading: const Icon(Icons.security_outlined),
                  title: const Text('Privacy & Data Control'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {},
                ),
                const Divider(height: 1),
                // Show sign-in option in settings if guest, else sign-out
                if (isGuest)
                  ListTile(
                    leading: const Icon(Icons.login_rounded, color: AppTheme.primaryGreen),
                    title: const Text('Sign In / Create Account', style: TextStyle(color: AppTheme.primaryGreen)),
                    subtitle: const Text('Save & sync your health records'),
                    onTap: () => context.go('/auth/login'),
                  )
                else
                  ListTile(
                    leading: const Icon(Icons.logout_rounded, color: Colors.red),
                    title: const Text('Sign Out', style: TextStyle(color: Colors.red)),
                    onTap: () async {
                      await ref.read(authProvider.notifier).logout();
                      if (context.mounted) context.go('/auth/login');
                    },
                  ),
              ],
            ),
          ),

          // ── Guest data info ────────────────────────────────────────────
          if (isGuest) ...[
            const SizedBox(height: 12),
            HealthCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.storage_rounded, size: 18, color: Colors.grey),
                      const SizedBox(width: 8),
                      const Text('Local Data Storage', style: TextStyle(fontWeight: FontWeight.w600)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Your health data is saved locally on this device. Sign in to back it up to the cloud and access it from any device.',
                    style: TextStyle(
                      fontSize: 13,
                      color: Theme.of(context).colorScheme.onSurface.withOpacity(0.65),
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildAvatar(AppUser? user) {
    if (user?.avatarUrl != null) {
      return CircleAvatar(
        radius: 40,
        backgroundImage: NetworkImage(user!.avatarUrl!),
      );
    }
    if (user?.authMode == AuthMode.google) {
      return CircleAvatar(
        radius: 40,
        backgroundColor: Colors.blue.shade100,
        child: const Icon(Icons.person_rounded, size: 40, color: Colors.blue),
      );
    }
    return CircleAvatar(
      radius: 40,
      backgroundColor: user?.isGuest == true ? Colors.orange.shade100 : AppTheme.primaryGreen.withOpacity(0.15),
      child: Icon(
        user?.isGuest == true ? Icons.person_outline_rounded : Icons.person_rounded,
        size: 40,
        color: user?.isGuest == true ? Colors.orange : AppTheme.primaryGreen,
      ),
    );
  }

  String _authModeLabel(AuthMode? mode) {
    return switch (mode) {
      AuthMode.google => '✓ Google Account',
      AuthMode.email => '✓ Email Account',
      AuthMode.apple => '✓ Apple Account',
      _ => '✓ Signed In',
    };
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Guest sign-in banner
// ─────────────────────────────────────────────────────────────────────────────
class _GuestSignInBanner extends StatelessWidget {
  final VoidCallback onSignIn;
  const _GuestSignInBanner({required this.onSignIn});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppTheme.primaryGreen.withOpacity(0.85), AppTheme.primaryGreen],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_upload_outlined, color: Colors.white, size: 32),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Save Your Progress!',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Sign in to backup your health data & access it on any device.',
                  style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          TextButton(
            onPressed: onSignIn,
            style: TextButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppTheme.primaryGreen,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Sign In', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          ),
        ],
      ),
    );
  }
}
