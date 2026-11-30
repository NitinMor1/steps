import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/providers/gamification_provider.dart';
import '../../../../core/services/step_tracker_service.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).valueOrNull;
    final statsAsync = ref.watch(gamificationStatsProvider);
    final badgesAsync = ref.watch(badgesProvider);
    final stepState = ref.watch(stepTrackerProvider);

    final stats = statsAsync.valueOrNull;
    final badges = badgesAsync.valueOrNull ?? [];

    return Scaffold(
      backgroundColor: const Color(0xFF070B0E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF070B0E),
        elevation: 0,
        title: const Text('Fitness Profile', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined, color: Colors.white70),
            onPressed: () => _showSettingsDialog(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Column(
          children: [
            // ── Avatar & Level Card ─────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF14241E), Color(0xFF0F1A15)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFF00E676).withOpacity(0.3)),
              ),
              child: Column(
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 90,
                        height: 90,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFF00E676), width: 3),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF00E676).withOpacity(0.3),
                              blurRadius: 20,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: const CircleAvatar(
                          backgroundColor: Color(0xFF1E2E38),
                          child: Icon(Icons.person, color: Color(0xFF00E676), size: 48),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFAB00),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'LEVEL ${stats?.level ?? 12}',
                            style: const TextStyle(color: Colors.black, fontSize: 10, fontWeight: FontWeight.w900),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    user?.name ?? 'Fitness Champion',
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    stats?.title ?? '10K Warrior • Squad MVP',
                    style: const TextStyle(color: Color(0xFF00E676), fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 16),

                  // XP Bar
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: stats?.xpProgress ?? 0.69,
                      minHeight: 10,
                      backgroundColor: const Color(0xFF1E2E38),
                      valueColor: const AlwaysStoppedAnimation(Color(0xFF00E676)),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${stats?.currentXp ?? 3450} XP', style: const TextStyle(color: Colors.white70, fontSize: 11)),
                      Text('Next: ${stats?.nextLevelXp ?? 5000} XP', style: const TextStyle(color: Colors.white38, fontSize: 11)),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Wallet & Streak Stats
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildProfileStat('🪙 Coins', '${stats?.coins ?? 480}'),
                      _buildProfileStat('🔥 Streak', '${stats?.currentStreak ?? 7} Days'),
                      _buildProfileStat('🏆 Trophies', '6 Won'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ── Avatar Customizer & Outfits ─────────────────────────────────
            _buildAvatarCustomizerCard(context, stats?.coins ?? 480),
            const SizedBox(height: 20),

            // ── Achievement Badge Collection ────────────────────────────────
            _buildBadgeShowcase(badges),
            const SizedBox(height: 20),

            // ── Personal Goals & Settings ───────────────────────────────────
            _buildGoalsCard(context, stepState.stepGoal),
            const SizedBox(height: 20),

            // ── Guest Upgrade Banner (if guest) ───────────────────────────
            if (user?.isGuest == true) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [const Color(0xFF00E676).withOpacity(0.18), const Color(0xFF00B0FF).withOpacity(0.08)],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFF00E676).withOpacity(0.4)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.cloud_upload_outlined, color: Color(0xFF00E676), size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text('Guest Account', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                          SizedBox(height: 2),
                          Text('Sign in to sync your steps, squads & XP across devices.', style: TextStyle(color: Color(0xFF7A8B99), fontSize: 11)),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00E676),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () => context.go('/auth/login'),
                      child: const Text('Upgrade', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 12)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // ── Logout / Account ────────────────────────────────────────────
            ListTile(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              tileColor: const Color(0xFF101920),
              leading: const Icon(Icons.logout_rounded, color: Color(0xFFFF5252)),
              title: const Text('Log Out', style: TextStyle(color: Color(0xFFFF5252), fontWeight: FontWeight.bold)),
              onTap: () async {
                await ref.read(authProvider.notifier).logout();
                if (context.mounted) {
                  context.go('/auth/login');
                }
              },
            ),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileStat(String label, String value) {
    return Column(
      children: [
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(color: Color(0xFF7A8B99), fontSize: 11)),
      ],
    );
  }

  Widget _buildAvatarCustomizerCard(BuildContext context, int coins) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF101920),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: const [
                  Icon(Icons.checkroom_rounded, color: Color(0xFFFFD700), size: 22),
                  SizedBox(width: 8),
                  Text('Avatar Outfits & Gear', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
                ],
              ),
              Text('$coins 🪙 Available', style: const TextStyle(color: Color(0xFFFFD700), fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 6),
          const Text('Unlock unique skins, footwear and glowing profile auras with earned coins.', style: TextStyle(color: Color(0xFF7A8B99), fontSize: 11)),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _buildGearItem('Cyber Runner', 'Equipped', true)),
              const SizedBox(width: 8),
              Expanded(child: _buildGearItem('Gold Visor', 'Equipped', true)),
              const SizedBox(width: 8),
              Expanded(child: _buildGearItem('Neon Aura', '200 🪙', false)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGearItem(String title, String status, bool isEquipped) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: isEquipped ? const Color(0xFF14241E) : const Color(0xFF141E24),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isEquipped ? const Color(0xFF00E676).withOpacity(0.4) : Colors.white10),
      ),
      child: Column(
        children: [
          Icon(Icons.shield_outlined, color: isEquipped ? const Color(0xFF00E676) : Colors.white54, size: 20),
          const SizedBox(height: 6),
          Text(title, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold), maxLines: 1),
          const SizedBox(height: 2),
          Text(status, style: TextStyle(color: isEquipped ? const Color(0xFF00E676) : const Color(0xFFFFD700), fontSize: 10)),
        ],
      ),
    );
  }

  Widget _buildBadgeShowcase(List<dynamic> badges) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF101920),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Achievement Collection', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
          const SizedBox(height: 14),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: badges.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              childAspectRatio: 0.85,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemBuilder: (context, i) {
              final b = badges[i];
              final isUnlocked = b.unlocked;
              return Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isUnlocked ? const Color(0xFF14241E) : const Color(0xFF141E24),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: isUnlocked ? const Color(0xFF00E676).withOpacity(0.3) : Colors.white10),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isUnlocked ? Icons.military_tech : Icons.lock_outline_rounded,
                      color: isUnlocked ? const Color(0xFFFFD700) : Colors.white30,
                      size: 28,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      b.name,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: isUnlocked ? Colors.white : Colors.white38,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildGoalsCard(BuildContext context, int stepGoal) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF101920),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Step Goal & Personal Targets', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Daily Step Target', style: TextStyle(color: Color(0xFF7A8B99), fontSize: 13)),
              Text('$stepGoal steps', style: const TextStyle(color: Color(0xFF00E676), fontWeight: FontWeight.bold, fontSize: 14)),
            ],
          ),
          const SizedBox(height: 8),
          Slider(
            value: stepGoal.toDouble().clamp(4000.0, 20000.0),
            min: 4000,
            max: 20000,
            divisions: 16,
            activeColor: const Color(0xFF00E676),
            inactiveColor: const Color(0xFF1E2E38),
            onChanged: (val) {
              ref.read(stepTrackerProvider.notifier).setStepGoal(val.toInt());
            },
          ),
        ],
      ),
    );
  }

  void _showSettingsDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF101920),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Smart Notification Settings', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              SwitchListTile(
                value: true,
                onChanged: (_) {},
                activeColor: const Color(0xFF00E676),
                title: const Text('Morning Health Briefing (8:00 AM)', style: TextStyle(color: Colors.white, fontSize: 13)),
              ),
              SwitchListTile(
                value: true,
                onChanged: (_) {},
                activeColor: const Color(0xFF00E676),
                title: const Text('Friend Overtake Updates ("Rahul passed you")', style: TextStyle(color: Colors.white, fontSize: 13)),
              ),
              SwitchListTile(
                value: true,
                onChanged: (_) {},
                activeColor: const Color(0xFF00E676),
                title: const Text('Squad Battle Reminders (7:00 PM)', style: TextStyle(color: Colors.white, fontSize: 13)),
              ),
              SwitchListTile(
                value: true,
                onChanged: (_) {},
                activeColor: const Color(0xFF00E676),
                title: const Text('Evening Summary (9:00 PM)', style: TextStyle(color: Colors.white, fontSize: 13)),
              ),
            ],
          ),
        );
      },
    );
  }
}
