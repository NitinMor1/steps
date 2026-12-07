import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/models/health_profile.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/providers/gamification_provider.dart';
import '../../../../core/providers/health_profile_provider.dart';
import '../../../../core/services/step_tracker_service.dart';

const _pageBg = Color(0xFF181A20);
const _cardBg = Color(0xFF22242D);
const _muted = Color(0xFF9E9EAA);
const _purple = Color(0xFF9B6DFF);

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(healthProfileProvider);
    final stepState = ref.watch(stepTrackerProvider);
    final statsAsync = ref.watch(gamificationStatsProvider);
    final badgesAsync = ref.watch(badgesProvider);
    final user = ref.watch(authProvider).valueOrNull;
    final weekAsync = ref.watch(activityHistoryProvider(7));
    final lifetimeAsync = ref.watch(activityHistoryProvider(3650));

    return Scaffold(
      backgroundColor: _pageBg,
      appBar: AppBar(
        backgroundColor: _pageBg,
        title: const Text('Profile',
            style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          if (profileAsync.valueOrNull != null)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: TextButton.icon(
                onPressed: () => context.push('/profile/edit'),
                icon: const Icon(Icons.edit_outlined, size: 17),
                label: const Text('Edit'),
                style: TextButton.styleFrom(foregroundColor: _purple),
              ),
            ),
        ],
      ),
      body: profileAsync.when(
        loading: () =>
            const Center(child: CircularProgressIndicator(color: _purple)),
        error: (error, _) => _ErrorState(
            message: 'Could not load profile: $error',
            onRetry: () => ref.invalidate(healthProfileProvider)),
        data: (profile) {
          final week = weekAsync.valueOrNull ?? const <ActivityDay>[];
          final lifetime = lifetimeAsync.valueOrNull ?? const <ActivityDay>[];
          final avgSteps = week.isEmpty
              ? stepState.todaySteps
              : (week.fold<int>(0, (sum, day) => sum + day.steps) / week.length)
                  .round();
          final totalDistanceKm =
              lifetime.fold<double>(0, (sum, day) => sum + day.distanceMeters) /
                  1000;
          final averageCalories = week.isEmpty
              ? stepState.activeCalories
              : week.fold<double>(0, (sum, day) => sum + day.calories) /
                  week.length;
          final bmi = profile.heightCm > 0
              ? profile.currentWeightKg /
                  ((profile.heightCm / 100) * (profile.heightCm / 100))
              : 0.0;
          final stats = statsAsync.valueOrNull;

          return RefreshIndicator(
            color: _purple,
            onRefresh: () async {
              ref.invalidate(healthProfileProvider);
              ref.invalidate(gamificationStatsProvider);
              ref.invalidate(badgesProvider);
              ref.invalidate(activityHistoryProvider(7));
              ref.invalidate(activityHistoryProvider(3650));
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 132),
              children: [
                _ProfileHeader(
                    profile: profile, level: stats?.level, title: stats?.title),
                const SizedBox(height: 22),
                const _SectionHeading(
                    title: 'Health overview',
                    subtitle: 'Your latest body and activity metrics'),
                const SizedBox(height: 14),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.12,
                  children: [
                    _ProfileMetric(
                        title: 'Body mass index',
                        value: bmi.toStringAsFixed(1),
                        unit: 'BMI',
                        icon: Icons.monitor_weight_outlined,
                        tint: _purple,
                        onTap: () => context.push('/profile/bmi')),
                    _ProfileMetric(
                        title: 'Current weight',
                        value: profile.currentWeightKg.toStringAsFixed(1),
                        unit: 'kg',
                        icon: Icons.scale_outlined,
                        tint: const Color(0xFF58B7FF)),
                    _ProfileMetric(
                        title: 'Target weight',
                        value: profile.targetWeightKg.toStringAsFixed(1),
                        unit: 'kg',
                        icon: Icons.flag_outlined,
                        tint: const Color(0xFFB892FF)),
                    _ProfileMetric(
                        title: 'Avg. daily steps',
                        value: _format(avgSteps),
                        unit: 'steps · 7 days',
                        icon: Icons.directions_walk_outlined,
                        tint: const Color(0xFF61D6AB),
                        loading: weekAsync.isLoading),
                    _ProfileMetric(
                        title: 'Avg. calories',
                        value: averageCalories.toStringAsFixed(0),
                        unit: 'kcal / day',
                        icon: Icons.local_fire_department_outlined,
                        tint: const Color(0xFFFF9A67),
                        loading: weekAsync.isLoading),
                    _ProfileMetric(
                        title: 'Walking distance',
                        value: totalDistanceKm.toStringAsFixed(1),
                        unit: 'km · logged',
                        icon: Icons.route_outlined,
                        tint: const Color(0xFF58B7FF),
                        loading: lifetimeAsync.isLoading),
                  ],
                ),
                const SizedBox(height: 24),
                _StepGoalCard(goal: stepState.stepGoal),
                const SizedBox(height: 24),
                _AchievementSection(
                    badgesAsync: badgesAsync,
                    level: stats?.level ?? 1,
                    xp: stats?.currentXp ?? 0,
                    nextXp: stats?.nextLevelXp ?? 500,
                    streak: stats?.currentStreak ?? 0),
                if (user?.isGuest == true) ...[
                  const SizedBox(height: 20),
                  _GuestUpgradeCard(onTap: () => context.go('/auth/login')),
                ],
                const SizedBox(height: 20),
                _AccountCard(onLogout: () async {
                  await ref.read(authProvider.notifier).logout();
                  if (context.mounted) context.go('/auth/login');
                }),
              ],
            ),
          );
        },
      ),
    );
  }
}

String _format(int value) => value.toString().replaceAllMapped(
    RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},');

class _ProfileHeader extends StatelessWidget {
  final HealthProfile profile;
  final int? level;
  final String? title;
  const _ProfileHeader({required this.profile, this.level, this.title});

  @override
  Widget build(BuildContext context) {
    final ageGender = [
      if (profile.age != null) '${profile.age} years',
      profile.gender.name[0].toUpperCase() + profile.gender.name.substring(1)
    ].join(' · ');
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            colors: [Color(0xFF30264A), Color(0xFF242630)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: _purple.withOpacity(0.18)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 34,
                backgroundColor: const Color(0xFF41375C),
                backgroundImage: profile.avatarUrl == null
                    ? null
                    : NetworkImage(profile.avatarUrl!),
                child: profile.avatarUrl == null
                    ? const Icon(Icons.person_rounded,
                        color: Colors.white, size: 34)
                    : null,
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(profile.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(ageGender,
                        style: const TextStyle(
                            color: Color(0xFFC0BBCD), fontSize: 13)),
                    if (title != null) ...[
                      const SizedBox(height: 7),
                      Text(title!,
                          style: const TextStyle(
                              color: Color(0xFFB892FF),
                              fontSize: 12,
                              fontWeight: FontWeight.w600)),
                    ],
                  ],
                ),
              ),
              if (level != null) _LevelPill(level: level!),
            ],
          ),
          const SizedBox(height: 20),
          const Divider(color: Colors.white12, height: 1),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                  child: _HeaderDatum(
                      label: 'HEIGHT',
                      value: profile.shortFormattedHeight)),
              Expanded(
                  child: _HeaderDatum(
                      label: 'CURRENT',
                      value:
                          '${profile.currentWeightKg.toStringAsFixed(1)} kg')),
              Expanded(
                  child: _HeaderDatum(
                      label: 'TARGET',
                      value:
                          '${profile.targetWeightKg.toStringAsFixed(1)} kg')),
            ],
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _InfoPill(
                    icon: Icons.bolt_rounded,
                    label: profile.activityLevel.label),
                if (profile.waistCm != null)
                  _InfoPill(
                      icon: Icons.straighten_rounded,
                      label: 'Waist ${profile.waistCm!.toStringAsFixed(0)} cm'),
                if (profile.bodyFatPercent != null)
                  _InfoPill(
                      icon: Icons.pie_chart_outline,
                      label:
                          'Body fat ${profile.bodyFatPercent!.toStringAsFixed(1)}%'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LevelPill extends StatelessWidget {
  final int level;
  const _LevelPill({required this.level});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
            color: const Color(0xFF3B3152),
            borderRadius: BorderRadius.circular(12)),
        child: Text('LV $level',
            style: const TextStyle(
                color: Color(0xFFD8C9FF),
                fontSize: 11,
                fontWeight: FontWeight.w800)),
      );
}

class _HeaderDatum extends StatelessWidget {
  final String label;
  final String value;
  const _HeaderDatum({required this.label, required this.value});
  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  color: _muted,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8)),
          const SizedBox(height: 5),
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700)),
        ],
      );
}

class _InfoPill extends StatelessWidget {
  final IconData icon;
  final String label;
  const _InfoPill({required this.icon, required this.label});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.07),
            borderRadius: BorderRadius.circular(12)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 14, color: const Color(0xFFC9B4FF)),
          const SizedBox(width: 6),
          Text(label,
              style: const TextStyle(
                  color: Color(0xFFD8D5E0),
                  fontSize: 11,
                  fontWeight: FontWeight.w500))
        ]),
      );
}

class _SectionHeading extends StatelessWidget {
  final String title;
  final String? subtitle;
  const _SectionHeading({required this.title, this.subtitle});
  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700)),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle!,
                style: const TextStyle(color: _muted, fontSize: 12)),
          ],
        ],
      );
}

class _ProfileMetric extends StatelessWidget {
  final String title;
  final String value;
  final String unit;
  final IconData icon;
  final Color tint;
  final bool loading;
  final VoidCallback? onTap;
  const _ProfileMetric(
      {required this.title,
      required this.value,
      required this.unit,
      required this.icon,
      required this.tint,
      this.loading = false,
      this.onTap});

  @override
  Widget build(BuildContext context) => Material(
        color: _cardBg,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withOpacity(0.055))),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(children: [
                  Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                          color: tint.withOpacity(0.14),
                          borderRadius: BorderRadius.circular(11)),
                      child: Icon(icon, color: tint, size: 18)),
                  const Spacer(),
                  if (onTap != null)
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: tint.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(Icons.arrow_outward_rounded,
                          color: tint, size: 14),
                    )
                ]),
                const SizedBox(height: 6),
                if (loading)
                  const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: _purple))
                else
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(value,
                        maxLines: 1,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.6)),
                  ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Color(0xFFDBD9E1),
                            fontSize: 11,
                            fontWeight: FontWeight.w600)),
                    Text(unit,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: _muted, fontSize: 10)),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
}

class _StepGoalCard extends ConsumerWidget {
  final int goal;
  const _StepGoalCard({required this.goal});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estKm = (goal * 0.74 / 1000).toStringAsFixed(1);
    final estKcal = (goal * 0.04).round();
    const presets = [5000, 8000, 10000, 12000, 15000];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF282438), Color(0xFF21232C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _purple.withOpacity(0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: _purple.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.directions_walk_rounded,
                    color: Color(0xFFC4A8FF), size: 21),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Daily step target',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700)),
                    SizedBox(height: 2),
                    Text('Personalize your daily movement goal',
                        style: TextStyle(color: _muted, fontSize: 11.5)),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFF61D6AB).withOpacity(0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text('~$estKm km · $estKcal kcal',
                    style: const TextStyle(
                        color: Color(0xFF61D6AB),
                        fontSize: 11,
                        fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              _StepperButton(
                icon: Icons.remove_rounded,
                onTap: () => ref
                    .read(stepTrackerProvider.notifier)
                    .setStepGoal((goal - 500).clamp(4000, 20000)),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(_format(goal),
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.8)),
                    const Text('steps / day',
                        style: TextStyle(
                            color: Color(0xFFB892FF),
                            fontSize: 11,
                            fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
              _StepperButton(
                icon: Icons.add_rounded,
                onTap: () => ref
                    .read(stepTrackerProvider.notifier)
                    .setStepGoal((goal + 500).clamp(4000, 20000)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: _purple,
              inactiveTrackColor: Colors.white12,
              thumbColor: Colors.white,
              overlayColor: _purple.withOpacity(0.22),
              trackHeight: 5,
            ),
            child: Slider(
              value: goal.toDouble().clamp(4000, 20000),
              min: 4000,
              max: 20000,
              divisions: 32,
              onChanged: (value) => ref
                  .read(stepTrackerProvider.notifier)
                  .setStepGoal(value.round()),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: presets.map((preset) {
              final selected = goal == preset;
              return GestureDetector(
                onTap: () =>
                    ref.read(stepTrackerProvider.notifier).setStepGoal(preset),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                  decoration: BoxDecoration(
                    color: selected
                        ? _purple
                        : Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: selected ? _purple : Colors.white10,
                    ),
                  ),
                  child: Text(
                    '${preset ~/ 1000}K',
                    style: TextStyle(
                      color: selected ? Colors.white : _muted,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _StepperButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white.withOpacity(0.07),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            width: 42,
            height: 42,
            child: Icon(icon, color: Colors.white, size: 20),
          ),
        ),
      );
}

class _AchievementSection extends StatelessWidget {
  final AsyncValue<List<dynamic>> badgesAsync;
  final int level;
  final int xp;
  final int nextXp;
  final int streak;
  const _AchievementSection(
      {required this.badgesAsync,
      required this.level,
      required this.xp,
      required this.nextXp,
      required this.streak});

  @override
  Widget build(BuildContext context) {
    final progress = nextXp <= 0 ? 0.0 : (xp / nextXp).clamp(0.0, 1.0);
    final progressPct = (progress * 100).round();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF252436), Color(0xFF1F212A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.amber.withOpacity(0.16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.amber.withOpacity(0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.emoji_events_rounded,
                  color: Colors.amber.shade300, size: 21),
            ),
            const SizedBox(width: 12),
            const Expanded(
                child: _SectionHeading(
                    title: 'Achievements',
                    subtitle: 'Live XP, streak & badge milestones')),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: _purple.withOpacity(0.18),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text('$progressPct% to LV ${level + 1}',
                  style: const TextStyle(
                      color: Color(0xFFD8C9FF),
                      fontSize: 11,
                      fontWeight: FontWeight.w700)),
            ),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
                child: _AchievementStat(
              label: 'LEVEL',
              value: '$level',
              icon: Icons.bolt_rounded,
              tint: _purple,
            )),
            const SizedBox(width: 10),
            Expanded(
                child: _AchievementStat(
              label: 'STREAK',
              value: '$streak d',
              icon: Icons.local_fire_department_rounded,
              tint: const Color(0xFFFF9A67),
            )),
            const SizedBox(width: 10),
            Expanded(
                child: _AchievementStat(
              label: 'XP',
              value: '$xp / $nextXp',
              icon: Icons.auto_awesome_rounded,
              tint: const Color(0xFF61D6AB),
            )),
          ]),
          const SizedBox(height: 14),
          ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 7,
                  backgroundColor: Colors.white10,
                  valueColor: const AlwaysStoppedAnimation(_purple))),
          const SizedBox(height: 18),
          badgesAsync.when(
            loading: () => const Center(
                child: Padding(
                    padding: EdgeInsets.all(20),
                    child: CircularProgressIndicator(color: _purple))),
            error: (error, _) => const _InlineState(
                message: 'Achievements could not be loaded.',
                icon: Icons.cloud_off_outlined),
            data: (badges) {
              if (badges.isEmpty)
                return const _InlineState(
                    message: 'Your first milestone is waiting.',
                    icon: Icons.emoji_events_outlined);
              final unlocked =
                  badges.where((badge) => badge.unlocked == true).length;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Expanded(
                        child: Text('Badge collection',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w700))),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.06),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text('$unlocked / ${badges.length} unlocked',
                          style: const TextStyle(
                              color: Color(0xFFC4A8FF),
                              fontSize: 11,
                              fontWeight: FontWeight.w600)),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 122,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: badges.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 10),
                      itemBuilder: (context, index) {
                        final badge = badges[index];
                        final isUnlocked = badge.unlocked == true;
                        return InkWell(
                          onTap: () =>
                              _showBadgeDetails(context, badge, isUnlocked),
                          borderRadius: BorderRadius.circular(18),
                          child: Container(
                            width: 110,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                                gradient: isUnlocked
                                    ? const LinearGradient(
                                        colors: [
                                          Color(0xFF392D56),
                                          Color(0xFF282538)
                                        ],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      )
                                    : null,
                                color: isUnlocked
                                    ? null
                                    : const Color(0xFF262831),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                    color: isUnlocked
                                        ? _purple.withOpacity(0.45)
                                        : Colors.white10)),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: isUnlocked
                                        ? _purple.withOpacity(0.22)
                                        : Colors.white.withOpacity(0.05),
                                  ),
                                  child: Icon(
                                      isUnlocked
                                          ? _badgeIcon(badge.icon)
                                          : Icons.lock_outline_rounded,
                                      color: isUnlocked
                                          ? const Color(0xFFD8C9FF)
                                          : Colors.white38,
                                      size: 22),
                                ),
                                const SizedBox(height: 9),
                                Text(badge.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                        color: isUnlocked
                                            ? Colors.white
                                            : Colors.white54,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600)),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _AchievementStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color tint;
  const _AchievementStat({
    required this.label,
    required this.value,
    required this.icon,
    required this.tint,
  });
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.04),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withOpacity(0.05)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: tint, size: 13),
                const SizedBox(width: 4),
                Text(label,
                    style: const TextStyle(
                        color: _muted,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.7)),
              ],
            ),
            const SizedBox(height: 5),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value,
                  maxLines: 1,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      );
}

void _showBadgeDetails(BuildContext context, dynamic badge, bool unlocked) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: const Color(0xFF252630),
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (context) => Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 36),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(unlocked ? _badgeIcon(badge.icon) : Icons.lock_outline_rounded,
            color: unlocked ? const Color(0xFFC4A8FF) : Colors.white38,
            size: 38),
        const SizedBox(height: 12),
        Text(badge.name,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Text(badge.description,
            textAlign: TextAlign.center,
            style: const TextStyle(color: _muted, fontSize: 13, height: 1.4)),
        const SizedBox(height: 14),
        Text(unlocked ? 'Unlocked' : 'Not unlocked yet',
            style: TextStyle(
                color: unlocked ? const Color(0xFFB892FF) : Colors.white54,
                fontWeight: FontWeight.w600)),
      ]),
    ),
  );
}

IconData _badgeIcon(String name) => switch (name) {
      'directions_walk' => Icons.directions_walk_rounded,
      'local_fire_department' => Icons.local_fire_department_rounded,
      'bedtime' => Icons.nightlight_round,
      'emoji_events' => Icons.emoji_events_rounded,
      'bolt' => Icons.bolt_rounded,
      _ => Icons.military_tech_rounded,
    };

class _GuestUpgradeCard extends StatelessWidget {
  final VoidCallback onTap;
  const _GuestUpgradeCard({required this.onTap});
  @override
  Widget build(BuildContext context) => Material(
        color: const Color(0xFF29253A),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(18),
            child: const Padding(
                padding: EdgeInsets.all(16),
                child: Row(children: [
                  Icon(Icons.cloud_upload_outlined, color: _purple),
                  SizedBox(width: 12),
                  Expanded(
                      child: Text('Create an account to sync your progress',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 13))),
                  Icon(Icons.arrow_forward_ios_rounded,
                      color: Colors.white54, size: 15)
                ]))),
      );
}

class _AccountCard extends StatelessWidget {
  final VoidCallback onLogout;
  const _AccountCard({required this.onLogout});
  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
            color: _cardBg, borderRadius: BorderRadius.circular(18)),
        child: ListTile(
            leading: const Icon(Icons.logout_rounded, color: Color(0xFFFF7777)),
            title: const Text('Log out',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w600)),
            trailing: const Icon(Icons.chevron_right_rounded, color: _muted),
            onTap: onLogout),
      );
}

class _InlineState extends StatelessWidget {
  final String message;
  final IconData icon;
  const _InlineState({required this.message, required this.icon});
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon, color: _muted, size: 18),
        const SizedBox(width: 8),
        Flexible(
            child: Text(message,
                style: const TextStyle(color: _muted, fontSize: 12)))
      ]));
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorState({required this.message, required this.onRetry});
  @override
  Widget build(BuildContext context) => Center(
      child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 12),
            TextButton(onPressed: onRetry, child: const Text('Try again'))
          ])));
}
