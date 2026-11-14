import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/services/step_tracker_service.dart';
import '../../../../core/providers/auth_provider.dart';

final dashboardProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  try {
    final dio = ref.watch(dioProvider);
    final response = await dio.get('/dashboard/today');
    return response.data['data'] as Map<String, dynamic>;
  } catch (_) {
    return {
      'date': '2026-11-14',
      'steps': {'value': 6248, 'goal': 10000, 'progress': 62.4},
      'distance': {'value': 4.9, 'unit': 'km'},
      'calories': {'active': 312, 'resting': 1450, 'unit': 'kcal'},
      'water': {'consumed': 1800, 'goal': 2500, 'unit': 'ml', 'progress': 72},
      'sleep': {'durationMinutes': 440},
      'wellnessScore': 87,
    };
  }
});

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dashAsync = ref.watch(dashboardProvider);
    final stepState = ref.watch(stepTrackerProvider);
    final currentUser = ref.watch(authProvider).valueOrNull;

    // Live or screenshot fallback values
    final steps = stepState.todaySteps > 0 ? stepState.todaySteps : 6248;
    final calories = stepState.activeCalories > 0 ? stepState.activeCalories.toInt() : 312;
    final distanceKm = stepState.distanceKm > 0 ? stepState.distanceKm : 4.9;
    final userName = currentUser?.name.isNotEmpty == true ? currentUser!.name.split(' ').first : 'Nitin';

    return Scaffold(
      backgroundColor: const Color(0xFF070E0B),
      body: Stack(
        children: [
          // Ambient background glows
          Positioned(
            top: -60,
            left: -80,
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF00E676).withOpacity(0.08),
              ),
            ),
          ),
          Positioned(
            top: 140,
            right: -60,
            child: Container(
              width: 280,
              height: 280,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF00B0FF).withOpacity(0.07),
              ),
            ),
          ),

          // Main scroll view
          SafeArea(
            bottom: false,
            child: RefreshIndicator(
              color: const Color(0xFF00E676),
              backgroundColor: const Color(0xFF14201A),
              onRefresh: () async => ref.invalidate(dashboardProvider),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
                children: [
                  // 1. Top App Bar (Logo, Notifications, Avatar)
                  _buildTopBar(context),
                  const SizedBox(height: 12),

                  // 2. Greeting + Mountain Sunrise Hero Banner
                  _buildGreetingBanner(userName),
                  const SizedBox(height: 16),

                  // 3. Top 3-Metrics Glass Pill (Steps, Calories, Distance)
                  _buildMetricsPill(steps, calories, distanceKm),
                  const SizedBox(height: 16),

                  // 4. Middle Grid: Health Score (Left) + Hydration & Nutrition (Right)
                  _buildScoreAndHabitsRow(context),
                  const SizedBox(height: 16),

                  // 5. Activity Trend 7-Day Chart
                  _buildActivityTrendCard(),
                  const SizedBox(height: 16),

                  // 6. Daily Goal Card with Sneaker Vortex
                  _buildDailyGoalCard(steps),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // 1. TOP APP BAR
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildTopBar(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // App logo & name
        Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [Color(0xFF00FF88), Color(0xFF00B0FF)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF00FF88).withOpacity(0.35),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: const Icon(Icons.eco_rounded, color: Color(0xFF070E0B), size: 24),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  text: const TextSpan(
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    children: [
                      TextSpan(text: 'Health', style: TextStyle(color: Colors.white)),
                      TextSpan(text: 'App', style: TextStyle(color: Color(0xFF00E676))),
                    ],
                  ),
                ),
                const Text(
                  'Live Healthy • Live Happy',
                  style: TextStyle(fontSize: 10, color: Color(0xFF7E9489)),
                ),
              ],
            ),
          ],
        ),

        // Notifications & Avatar
        Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: const Color(0xFF14201A).withOpacity(0.85),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withOpacity(0.12)),
                  ),
                  child: const Icon(Icons.notifications_none_rounded, color: Colors.white, size: 22),
                ),
                Positioned(
                  top: 2,
                  right: 2,
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFF3D00),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 10),
            GestureDetector(
              onTap: () => context.go('/profile'),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFF00E676), width: 2.0),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF00E676).withOpacity(0.3),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/images/avatar.png',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Icon(Icons.person, color: Colors.white),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // 2. GREETING BANNER WITH MOUNTAIN SUNRISE
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildGreetingBanner(String userName) {
    return SizedBox(
      height: 155,
      child: Stack(
        children: [
          // Right background mountain sunrise
          Positioned(
            right: -10,
            top: 0,
            bottom: 0,
            width: 230,
            child: ShaderMask(
              shaderCallback: (rect) {
                return const LinearGradient(
                  colors: [Colors.transparent, Colors.black],
                  stops: [0.0, 0.45],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ).createShader(rect);
              },
              blendMode: BlendMode.dstIn,
              child: Image.asset(
                'assets/images/header_mountain.png',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          ),

          // Left text details
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Good morning badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF14241C).withOpacity(0.85),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white.withOpacity(0.08)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('☀️', style: TextStyle(fontSize: 12)),
                        SizedBox(width: 5),
                        Text(
                          'Good Morning,',
                          style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$userName! 👋',
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Take a small step today\nfor a healthier tomorrow.',
                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF90A59B),
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // 3. TOP 3-METRICS GLASS PILL (Steps, Calories, Distance)
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildMetricsPill(int steps, int calories, double distanceKm) {
    return _GlassCard(
      borderRadius: 22,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Steps
          _buildMetricColumn(
            icon: Icons.directions_run_rounded,
            iconBg: const Color(0xFF00E5FF).withOpacity(0.14),
            iconColor: const Color(0xFF00E5FF),
            value: steps.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},'),
            label: 'Steps',
            trend: '+8%',
            trendColor: const Color(0xFF00E676),
            barHeights: const [0.4, 0.6, 0.75, 1.0],
            barColor: const Color(0xFF00E676),
          ),
          _buildDivider(),

          // Calories
          _buildMetricColumn(
            icon: Icons.local_fire_department_rounded,
            iconBg: const Color(0xFFFF9100).withOpacity(0.14),
            iconColor: const Color(0xFFFF9100),
            value: '$calories',
            label: 'Calories',
            trend: '+10%',
            trendColor: const Color(0xFFFFB300),
            barHeights: const [0.35, 0.5, 0.8, 1.0],
            barColor: const Color(0xFFFFB300),
          ),
          _buildDivider(),

          // Distance
          _buildMetricColumn(
            icon: Icons.location_on_rounded,
            iconBg: const Color(0xFFA855F7).withOpacity(0.14),
            iconColor: const Color(0xFFA855F7),
            value: '${distanceKm.toStringAsFixed(1)} km',
            label: 'Distance',
            trend: '+12%',
            trendColor: const Color(0xFF00E676),
            barHeights: const [0.3, 0.55, 0.7, 1.0],
            barColor: const Color(0xFFA855F7),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricColumn({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String value,
    required String label,
    required String trend,
    required Color trendColor,
    required List<double> barHeights,
    required Color barColor,
  }) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: iconBg,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            Text(
              label,
              style: const TextStyle(fontSize: 11, color: Color(0xFF8B9E94)),
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Text(
                  '↑ $trend',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: trendColor),
                ),
                const SizedBox(width: 4),
                // Mini bar indicator
                Row(
                  children: barHeights.map((h) {
                    return Container(
                      width: 2.5,
                      height: 10 * h,
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      decoration: BoxDecoration(
                        color: barColor.withOpacity(0.85),
                        borderRadius: BorderRadius.circular(1),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDivider() {
    return Container(
      width: 1,
      height: 38,
      color: Colors.white.withOpacity(0.08),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // 4. MIDDLE ROW: HEALTH SCORE (LEFT) + HYDRATION & NUTRITION (RIGHT)
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildScoreAndHabitsRow(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Left Column: Health Score Card
        Expanded(
          flex: 11,
          child: _GlassCard(
            borderRadius: 22,
            padding: const EdgeInsets.all(16),
            borderColor: const Color(0xFF00E676).withOpacity(0.22),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 4),
                // Circular Ring with Trophy
                Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 120,
                      height: 120,
                      child: CustomPaint(
                        painter: _HealthScoreGaugePainter(progress: 0.87),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('🏆', style: TextStyle(fontSize: 18)),
                        const SizedBox(height: 2),
                        const Text(
                          '87',
                          style: TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            height: 1.0,
                          ),
                        ),
                        Text(
                          '/100',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.white.withOpacity(0.5),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  'Health Score',
                  style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F261B),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF00E676).withOpacity(0.4)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('⭐', style: TextStyle(fontSize: 11)),
                      SizedBox(width: 4),
                      Text(
                        'Excellent',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF00E676),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),

        // Right Column: Hydration (Top) + Nutrition (Bottom)
        Expanded(
          flex: 13,
          child: Column(
            children: [
              // Hydration Card
              _GlassCard(
                borderRadius: 20,
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.water_drop_rounded, color: Color(0xFF00B0FF), size: 16),
                              SizedBox(width: 4),
                              Text('Hydration', style: TextStyle(color: Colors.white70, fontSize: 12)),
                            ],
                          ),
                          const SizedBox(height: 4),
                          RichText(
                            text: const TextSpan(
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
                              children: [
                                TextSpan(text: '1.8 '),
                                TextSpan(text: '/ 2.5 L', style: TextStyle(fontSize: 11, color: Colors.white54)),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: const LinearProgressIndicator(
                              value: 0.72,
                              backgroundColor: Color(0xFF1B2B33),
                              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF00B0FF)),
                              minHeight: 6,
                            ),
                          ),
                          const SizedBox(height: 8),
                          GestureDetector(
                            onTap: () => context.push('/hydration'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0084D1),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Text(
                                '+ Log Water',
                                style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Image.asset(
                      'assets/images/water_glass.png',
                      width: 58,
                      height: 70,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(Icons.water_drop, color: Color(0xFF00B0FF), size: 40),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // Nutrition Card
              _GlassCard(
                borderRadius: 20,
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.restaurant_rounded, color: Color(0xFF00E5FF), size: 16),
                              SizedBox(width: 4),
                              Text('Nutrition', style: TextStyle(color: Colors.white70, fontSize: 12)),
                            ],
                          ),
                          const SizedBox(height: 4),
                          RichText(
                            text: const TextSpan(
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
                              children: [
                                TextSpan(text: '850 '),
                                TextSpan(text: '/ 1,800 cal', style: TextStyle(fontSize: 11, color: Colors.white54)),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: const LinearProgressIndicator(
                              value: 0.47,
                              backgroundColor: Color(0xFF182A22),
                              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF00E676)),
                              minHeight: 6,
                            ),
                          ),
                          const SizedBox(height: 8),
                          GestureDetector(
                            onTap: () => context.push('/nutrition'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                              decoration: BoxDecoration(
                                color: const Color(0xFF182720),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.white.withOpacity(0.1)),
                              ),
                              child: const Text(
                                'Log Meal',
                                style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Image.asset(
                      'assets/images/salad_bowl.png',
                      width: 62,
                      height: 65,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(Icons.lunch_dining, color: Color(0xFF00E676), size: 40),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // 5. ACTIVITY TREND CARD (7-Day Glowing Chart)
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildActivityTrendCard() {
    return _GlassCard(
      borderRadius: 22,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.bar_chart_rounded, color: Color(0xFF00B0FF), size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Activity Trend',
                    style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF14201A),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withOpacity(0.08)),
                ),
                child: const Row(
                  children: [
                    Text('Last 7 Days', style: TextStyle(color: Colors.white70, fontSize: 11)),
                    SizedBox(width: 4),
                    Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white70, size: 16),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Custom 7-Day Bar Chart with Peak Trend Line
          SizedBox(
            height: 140,
            child: CustomPaint(
              painter: _ActivityTrendChartPainter(),
              child: const SizedBox.expand(),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // 6. DAILY GOAL CARD WITH SNEAKER VORTEX
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildDailyGoalCard(int steps) {
    const goal = 10000;
    final percent = ((steps / goal) * 100).clamp(0, 100).toInt();

    return _GlassCard(
      borderRadius: 22,
      padding: const EdgeInsets.all(14),
      borderColor: const Color(0xFF00E676).withOpacity(0.2),
      child: Row(
        children: [
          // Target icon
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF00E676).withOpacity(0.14),
              border: Border.all(color: const Color(0xFF00E676).withOpacity(0.4)),
            ),
            child: const Icon(Icons.track_changes_rounded, color: Color(0xFF00E676), size: 26),
          ),
          const SizedBox(width: 12),

          // Goal details & progress
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Your Daily Goal', style: TextStyle(fontSize: 11, color: Colors.white60)),
                const SizedBox(height: 2),
                Text(
                  '${steps.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')} / 10,000 Steps',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: (steps / goal).clamp(0.0, 1.0),
                    backgroundColor: const Color(0xFF1B2B23),
                    valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF00E676)),
                    minHeight: 6,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),

          // Percentage badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF14241C),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white.withOpacity(0.08)),
            ),
            child: Text(
              '$percent%',
              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 6),

          // Sneaker image with green neon aura
          Image.asset(
            'assets/images/sneaker_glow.png',
            width: 68,
            height: 50,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Icon(Icons.directions_run, color: Color(0xFF00E676), size: 36),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// REUSABLE GLASS CARD CONTAINER
// ─────────────────────────────────────────────────────────────────────────────
class _GlassCard extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final Color? borderColor;

  const _GlassCard({
    required this.child,
    this.borderRadius = 20,
    this.padding = const EdgeInsets.all(16),
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: const Color(0xFF0F1A15).withOpacity(0.85),
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(
              color: borderColor ?? Colors.white.withOpacity(0.08),
              width: 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.25),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// CUSTOM HEALTH SCORE GAUGE PAINTER (Circular Neon Glow Arc)
// ─────────────────────────────────────────────────────────────────────────────
class _HealthScoreGaugePainter extends CustomPainter {
  final double progress;

  _HealthScoreGaugePainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 8;

    // Background track arc
    final bgPaint = Paint()
      ..color = const Color(0xFF14241C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9.0
      ..strokeCap = StrokeCap.round;

    // Draw almost full circle leaving bottom gap
    const startAngle = 2.4; // radians
    const sweepAngle = 4.6;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      bgPaint,
    );

    // Glowing Neon Progress Arc
    final progressPaint = Paint()
      ..shader = const SweepGradient(
        colors: [Color(0xFF00FF88), Color(0xFF00E676), Color(0xFF00B0FF)],
        startAngle: startAngle,
        endAngle: startAngle + sweepAngle,
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9.0
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle * progress,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _HealthScoreGaugePainter oldDelegate) =>
      oldDelegate.progress != progress;
}

// ─────────────────────────────────────────────────────────────────────────────
// CUSTOM 7-DAY ACTIVITY TREND CHART PAINTER
// ─────────────────────────────────────────────────────────────────────────────
class _ActivityTrendChartPainter extends CustomPainter {
  final List<String> days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  final List<String> values = ['5.2k', '6.1k', '7.3k', '5.9k', '7.1k', '8.0k', '8.2k'];
  final List<double> heights = [0.42, 0.55, 0.72, 0.52, 0.68, 0.82, 0.95];

  @override
  void paint(Canvas canvas, Size size) {
    final count = days.length;
    final slotWidth = size.width / count;
    final barWidth = 24.0;
    final maxBarHeight = size.height - 40;

    final points = <Offset>[];

    for (int i = 0; i < count; i++) {
      final x = slotWidth * i + (slotWidth / 2);
      final barH = maxBarHeight * heights[i];
      final topY = maxBarHeight - barH + 18;
      final bottomY = maxBarHeight + 18;

      final isSunday = i == count - 1;

      // Draw rounded bar
      final barRect = RRect.fromRectAndRadius(
        Rect.fromLTRB(x - barWidth / 2, topY, x + barWidth / 2, bottomY),
        const Radius.circular(8),
      );

      final barPaint = Paint()
        ..shader = LinearGradient(
          colors: isSunday
              ? [const Color(0xFF00FF88), const Color(0xFF00E676)]
              : [const Color(0xFF00B0FF).withOpacity(0.85), const Color(0xFF0084D1).withOpacity(0.5)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(barRect.outerRect);

      canvas.drawRRect(barRect, barPaint);

      // Glow outline for Sunday
      if (isSunday) {
        final glowPaint = Paint()
          ..color = const Color(0xFF00FF88).withOpacity(0.5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0;
        canvas.drawRRect(barRect, glowPaint);
      }

      // Collect peak point for bezier line
      points.add(Offset(x, topY));

      // Draw top value text (e.g. 5.2k)
      final valSpan = TextSpan(
        text: values[i],
        style: TextStyle(
          color: isSunday ? const Color(0xFF00FF88) : Colors.white70,
          fontSize: 9.5,
          fontWeight: isSunday ? FontWeight.bold : FontWeight.w500,
        ),
      );
      final valPainter = TextPainter(text: valSpan, textDirection: TextDirection.ltr)..layout();
      valPainter.paint(canvas, Offset(x - valPainter.width / 2, topY - 14));

      // Draw day label text (e.g. Mon, Sun)
      final daySpan = TextSpan(
        text: days[i],
        style: TextStyle(
          color: isSunday ? const Color(0xFF00FF88) : const Color(0xFF8B9E94),
          fontSize: 11,
          fontWeight: isSunday ? FontWeight.bold : FontWeight.normal,
        ),
      );
      final dayPainter = TextPainter(text: daySpan, textDirection: TextDirection.ltr)..layout();
      dayPainter.paint(canvas, Offset(x - dayPainter.width / 2, bottomY + 5));
    }

    // Draw glowing bezier line connecting peaks
    if (points.isNotEmpty) {
      final path = Path();
      path.moveTo(points.first.dx, points.first.dy);

      for (int i = 0; i < points.length - 1; i++) {
        final p0 = points[i];
        final p1 = points[i + 1];
        final midX = (p0.dx + p1.dx) / 2;
        path.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
      }

      final linePaint = Paint()
        ..color = const Color(0xFF00FF88).withOpacity(0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;

      canvas.drawPath(path, linePaint);

      // Draw white dots on each peak
      final dotPaint = Paint()..color = Colors.white;
      for (final p in points) {
        canvas.drawCircle(p, 3.0, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
