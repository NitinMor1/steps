import 'package:flutter/material.dart';

import '../../app/app_theme.dart';
import '../../app/home_ui.dart';

/// App-wide shimmer effect matching the Light Frosted Airy & Emerald-Teal UI
/// (and automatically adapting if dark theme is active).
class AppShimmer extends StatefulWidget {
  final Widget child;
  final bool enabled;
  final bool mintTint;
  final Duration duration;

  const AppShimmer({
    super.key,
    required this.child,
    this.enabled = true,
    this.mintTint = false,
    this.duration = const Duration(milliseconds: 1350),
  });

  @override
  State<AppShimmer> createState() => _AppShimmerState();
}

class _AppShimmerState extends State<AppShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    if (widget.enabled) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant AppShimmer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.enabled && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.enabled && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = isDark
        ? AppTheme.charcoalElevated
        : (widget.mintTint ? const Color(0xFFD9F3E6) : const Color(0xFFE4ECF2));
    final highlightColor = isDark
        ? const Color(0xFF2B4033)
        : (widget.mintTint ? const Color(0xFFF3FCF7) : const Color(0xFFF9FBFD));

    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final slide = _controller.value * 2.6 - 1.3;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment(-1.0 + slide, -0.25),
              end: Alignment(0.2 + slide, 0.25),
              colors: [
                baseColor,
                highlightColor,
                baseColor,
              ],
              stops: const [0.1, 0.5, 0.9],
              tileMode: TileMode.clamp,
            ).createShader(bounds);
          },
          child: child,
        );
      },
    );
  }
}

/// Basic rounded rectangular skeleton block.
class ShimmerBox extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;
  final Color? color;

  const ShimmerBox({
    super.key,
    this.width,
    required this.height,
    this.radius = 12,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color ??
            (isDark ? AppTheme.charcoalElevated : const Color(0xFFE4ECF2)),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// Circular skeleton placeholder for avatars & icon badges.
class ShimmerCircle extends StatelessWidget {
  final double size;
  final Color? color;

  const ShimmerCircle({
    super.key,
    required this.size,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color ??
            (isDark ? AppTheme.charcoalElevated : const Color(0xFFE4ECF2)),
        shape: BoxShape.circle,
      ),
    );
  }
}

/// Frosted white card matching [HomeUi.cardDecoration] with shimmered content.
class ShimmerFrostedCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  const ShimmerFrostedCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = 24,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: isDark
          ? BoxDecoration(
              color: AppTheme.surfaceDark,
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(color: AppTheme.borderDark),
            )
          : HomeUi.cardDecoration(radius: radius),
      child: AppShimmer(child: child),
    );
  }
}

// ---------------------------------------------------------------------------
// Screen & Section Skeletons matching each screen's layout
// ---------------------------------------------------------------------------

/// Splash screen emerald-mint shimmer bar.
class SplashShimmerBar extends StatelessWidget {
  const SplashShimmerBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 136,
      height: 6,
      decoration: BoxDecoration(
        color: HomeUi.mintBg,
        borderRadius: BorderRadius.circular(999),
      ),
      clipBehavior: Clip.antiAlias,
      child: const AppShimmer(
        mintTint: true,
        child: ShimmerBox(
          width: 136,
          height: 6,
          radius: 999,
          color: Color(0xFF9BE7C4),
        ),
      ),
    );
  }
}

/// Dashboard 7-Day Activity card skeleton.
class WeeklyChartShimmer extends StatelessWidget {
  const WeeklyChartShimmer({super.key});

  static const _barHeights = [68.0, 96.0, 54.0, 112.0, 82.0, 102.0, 64.0];

  @override
  Widget build(BuildContext context) {
    return ShimmerFrostedCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const ShimmerBox(width: 34, height: 34, radius: 11),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerBox(width: 112, height: 14, radius: 6),
                    SizedBox(height: 6),
                    ShimmerBox(width: 145, height: 10, radius: 5),
                  ],
                ),
              ),
              const ShimmerBox(width: 78, height: 26, radius: 14),
            ],
          ),
          const SizedBox(height: 14),
          const ShimmerBox(width: double.infinity, height: 42, radius: 14),
          const SizedBox(height: 18),
          SizedBox(
            height: 124,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(7, (i) {
                return Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    ShimmerBox(
                      width: 22,
                      height: _barHeights[i],
                      radius: 8,
                    ),
                    const SizedBox(height: 8),
                    const ShimmerBox(width: 24, height: 9, radius: 4),
                  ],
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

/// Activity screen 2-column summary strip skeleton.
class ActivityStatsGridShimmer extends StatelessWidget {
  const ActivityStatsGridShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: ShimmerFrostedCard(
            radius: 18,
            padding: const EdgeInsets.all(16),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShimmerBox(width: 76, height: 10, radius: 5),
                SizedBox(height: 10),
                ShimmerBox(width: 96, height: 22, radius: 7),
                SizedBox(height: 8),
                ShimmerBox(width: 84, height: 10, radius: 5),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: ShimmerFrostedCard(
            radius: 18,
            padding: const EdgeInsets.all(16),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShimmerBox(width: 64, height: 10, radius: 5),
                SizedBox(height: 10),
                ShimmerBox(width: 88, height: 22, radius: 7),
                SizedBox(height: 8),
                ShimmerBox(width: 92, height: 10, radius: 5),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Activity screen bar-chart placeholder inside the chart card.
class ActivityChartShimmer extends StatelessWidget {
  const ActivityChartShimmer({super.key});

  static const _heights = [64.0, 108.0, 82.0, 128.0, 94.0, 118.0, 72.0];

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: List.generate(7, (i) {
            return Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                ShimmerBox(width: 22, height: _heights[i], radius: 8),
                const SizedBox(height: 8),
                const ShimmerBox(width: 24, height: 9, radius: 4),
              ],
            );
          }),
        ),
      ),
    );
  }
}

/// Activity screen daily log rows skeleton.
class ActivityDailyLogShimmer extends StatelessWidget {
  final int itemCount;
  const ActivityDailyLogShimmer({super.key, this.itemCount = 4});

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          children: List.generate(itemCount, (i) {
            return Padding(
              padding: EdgeInsets.only(bottom: i == itemCount - 1 ? 0 : 14),
              child: const Row(
                children: [
                  ShimmerBox(width: 42, height: 42, radius: 12),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ShimmerBox(width: 118, height: 13, radius: 6),
                        SizedBox(height: 6),
                        ShimmerBox(width: 160, height: 10, radius: 5),
                      ],
                    ),
                  ),
                  SizedBox(width: 10),
                  ShimmerBox(width: 58, height: 22, radius: 10),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }
}

/// Challenges screen card list skeleton.
class ChallengesListShimmer extends StatelessWidget {
  final int itemCount;
  const ChallengesListShimmer({super.key, this.itemCount = 4});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(itemCount, (i) {
        return Padding(
          padding: EdgeInsets.only(bottom: i == itemCount - 1 ? 0 : 12),
          child: ShimmerFrostedCard(
            radius: 20,
            padding: const EdgeInsets.all(16),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ShimmerCircle(size: 42),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ShimmerBox(width: 150, height: 14, radius: 6),
                          SizedBox(height: 6),
                          ShimmerBox(width: 200, height: 10, radius: 5),
                        ],
                      ),
                    ),
                    SizedBox(width: 8),
                    ShimmerBox(width: 56, height: 24, radius: 12),
                  ],
                ),
                SizedBox(height: 14),
                ShimmerBox(width: double.infinity, height: 8, radius: 6),
                SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    ShimmerBox(width: 90, height: 10, radius: 5),
                    ShimmerBox(width: 48, height: 10, radius: 5),
                  ],
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}

/// Community Battles tab skeleton.
class BattlesTabShimmer extends StatelessWidget {
  const BattlesTabShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 120),
      children: [
        AppShimmer(
          child: Row(
            children: const [
              ShimmerBox(width: 86, height: 34, radius: 17),
              SizedBox(width: 8),
              ShimmerBox(width: 108, height: 34, radius: 17),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ShimmerFrostedCard(
          radius: 22,
          padding: const EdgeInsets.all(18),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  ShimmerBox(width: 130, height: 14, radius: 6),
                  ShimmerBox(width: 68, height: 22, radius: 11),
                ],
              ),
              SizedBox(height: 16),
              Row(
                children: [
                  ShimmerCircle(size: 46),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ShimmerBox(width: 115, height: 13, radius: 6),
                        SizedBox(height: 6),
                        ShimmerBox(width: 84, height: 10, radius: 5),
                      ],
                    ),
                  ),
                  ShimmerBox(width: 72, height: 20, radius: 8),
                ],
              ),
              SizedBox(height: 16),
              ShimmerBox(width: double.infinity, height: 10, radius: 6),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const UserRowsShimmer(itemCount: 3),
      ],
    );
  }
}

/// Community Leaderboard skeleton.
class LeaderboardShimmer extends StatelessWidget {
  const LeaderboardShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ShimmerFrostedCard(
          radius: 22,
          padding: const EdgeInsets.all(18),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: const [
              Column(
                children: [
                  ShimmerCircle(size: 46),
                  SizedBox(height: 8),
                  ShimmerBox(width: 58, height: 11, radius: 5),
                  SizedBox(height: 6),
                  ShimmerBox(width: 48, height: 42, radius: 10),
                ],
              ),
              Column(
                children: [
                  ShimmerCircle(size: 56),
                  SizedBox(height: 8),
                  ShimmerBox(width: 66, height: 12, radius: 5),
                  SizedBox(height: 6),
                  ShimmerBox(width: 54, height: 60, radius: 10),
                ],
              ),
              Column(
                children: [
                  ShimmerCircle(size: 46),
                  SizedBox(height: 8),
                  ShimmerBox(width: 58, height: 11, radius: 5),
                  SizedBox(height: 6),
                  ShimmerBox(width: 48, height: 34, radius: 10),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const UserRowsShimmer(itemCount: 5),
      ],
    );
  }
}

/// Community Groups list skeleton.
class GroupsListShimmer extends StatelessWidget {
  const GroupsListShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(2, (i) {
        return Padding(
          padding: EdgeInsets.only(bottom: i == 1 ? 0 : 12),
          child: ShimmerFrostedCard(
            radius: 20,
            padding: const EdgeInsets.all(16),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ShimmerBox(width: 44, height: 44, radius: 14),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ShimmerBox(width: 136, height: 14, radius: 6),
                          SizedBox(height: 6),
                          ShimmerBox(width: 96, height: 10, radius: 5),
                        ],
                      ),
                    ),
                    ShimmerBox(width: 68, height: 26, radius: 12),
                  ],
                ),
                SizedBox(height: 12),
                ShimmerBox(width: double.infinity, height: 36, radius: 12),
              ],
            ),
          ),
        );
      }),
    );
  }
}

/// Community Friends progress cards skeleton.
class FriendsListShimmer extends StatelessWidget {
  const FriendsListShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return const UserRowsShimmer(itemCount: 3);
  }
}

/// Reusable user/member/friend row skeleton list.
class UserRowsShimmer extends StatelessWidget {
  final int itemCount;
  const UserRowsShimmer({super.key, this.itemCount = 4});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(itemCount, (i) {
        return Padding(
          padding: EdgeInsets.only(bottom: i == itemCount - 1 ? 0 : 10),
          child: ShimmerFrostedCard(
            radius: 18,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: const Row(
              children: [
                ShimmerCircle(size: 42),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShimmerBox(width: 128, height: 13, radius: 6),
                      SizedBox(height: 6),
                      ShimmerBox(width: 168, height: 10, radius: 5),
                    ],
                  ),
                ),
                SizedBox(width: 10),
                ShimmerBox(width: 62, height: 26, radius: 13),
              ],
            ),
          ),
        );
      }),
    );
  }
}

/// Profile screen full-page skeleton.
class ProfileScreenShimmer extends StatelessWidget {
  const ProfileScreenShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 132),
      children: [
        ShimmerFrostedCard(
          radius: 24,
          padding: const EdgeInsets.all(18),
          child: const Row(
            children: [
              ShimmerCircle(size: 64),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerBox(width: 148, height: 18, radius: 7),
                    SizedBox(height: 8),
                    ShimmerBox(width: 112, height: 12, radius: 6),
                    SizedBox(height: 8),
                    ShimmerBox(width: 86, height: 22, radius: 11),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const AppShimmer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShimmerBox(width: 136, height: 16, radius: 6),
              SizedBox(height: 6),
              ShimmerBox(width: 210, height: 11, radius: 5),
            ],
          ),
        ),
        const SizedBox(height: 14),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.12,
          children: List.generate(6, (_) {
            return ShimmerFrostedCard(
              radius: 20,
              padding: const EdgeInsets.all(14),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      ShimmerBox(width: 32, height: 32, radius: 10),
                      ShimmerBox(width: 22, height: 22, radius: 7),
                    ],
                  ),
                  ShimmerBox(width: 72, height: 22, radius: 7),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShimmerBox(width: 96, height: 11, radius: 5),
                      SizedBox(height: 5),
                      ShimmerBox(width: 64, height: 9, radius: 4),
                    ],
                  ),
                ],
              ),
            );
          }),
        ),
        const SizedBox(height: 24),
        ShimmerFrostedCard(
          radius: 22,
          padding: const EdgeInsets.all(18),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShimmerBox(width: 120, height: 14, radius: 6),
              SizedBox(height: 10),
              ShimmerBox(width: double.infinity, height: 10, radius: 5),
            ],
          ),
        ),
      ],
    );
  }
}

/// Profile badges grid skeleton.
class BadgesGridShimmer extends StatelessWidget {
  const BadgesGridShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: List.generate(3, (i) {
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: i == 2 ? 0 : 10),
                child: const Column(
                  children: [
                    ShimmerCircle(size: 52),
                    SizedBox(height: 8),
                    ShimmerBox(width: 68, height: 10, radius: 5),
                  ],
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

/// Edit Profile screen skeleton.
class EditProfileShimmer extends StatelessWidget {
  const EditProfileShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      children: [
        const Center(
          child: AppShimmer(child: ShimmerCircle(size: 84)),
        ),
        const SizedBox(height: 20),
        ShimmerFrostedCard(
          radius: 22,
          padding: const EdgeInsets.all(18),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShimmerBox(width: 110, height: 12, radius: 5),
              SizedBox(height: 10),
              ShimmerBox(width: double.infinity, height: 48, radius: 14),
              SizedBox(height: 16),
              ShimmerBox(width: 96, height: 12, radius: 5),
              SizedBox(height: 10),
              ShimmerBox(width: double.infinity, height: 48, radius: 14),
              SizedBox(height: 16),
              ShimmerBox(width: 124, height: 12, radius: 5),
              SizedBox(height: 10),
              ShimmerBox(width: double.infinity, height: 48, radius: 14),
            ],
          ),
        ),
        const SizedBox(height: 18),
        ShimmerFrostedCard(
          radius: 22,
          padding: const EdgeInsets.all(18),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShimmerBox(width: 132, height: 12, radius: 5),
              SizedBox(height: 10),
              ShimmerBox(width: double.infinity, height: 48, radius: 14),
              SizedBox(height: 16),
              ShimmerBox(width: double.infinity, height: 48, radius: 24),
            ],
          ),
        ),
      ],
    );
  }
}

/// BMI Details screen full-page skeleton.
class BmiDetailsShimmer extends StatelessWidget {
  const BmiDetailsShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 112),
      children: [
        ShimmerFrostedCard(
          radius: 24,
          padding: const EdgeInsets.all(20),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  ShimmerBox(width: 110, height: 13, radius: 6),
                  ShimmerBox(width: 82, height: 24, radius: 12),
                ],
              ),
              SizedBox(height: 14),
              ShimmerBox(width: 96, height: 38, radius: 10),
              SizedBox(height: 12),
              ShimmerBox(width: 220, height: 12, radius: 5),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ShimmerFrostedCard(
          radius: 22,
          padding: const EdgeInsets.all(18),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShimmerBox(width: 140, height: 13, radius: 6),
              SizedBox(height: 14),
              ShimmerBox(width: double.infinity, height: 16, radius: 8),
              SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  ShimmerBox(width: 60, height: 10, radius: 5),
                  ShimmerBox(width: 60, height: 10, radius: 5),
                  ShimmerBox(width: 60, height: 10, radius: 5),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        ShimmerFrostedCard(
          radius: 22,
          padding: const EdgeInsets.all(18),
          child: const BmiChartShimmer(),
        ),
      ],
    );
  }
}

/// BMI Details progress chart skeleton.
class BmiChartShimmer extends StatelessWidget {
  const BmiChartShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: SizedBox(
        height: 190,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const ShimmerBox(width: double.infinity, height: 1, radius: 1),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const [
                ShimmerBox(width: 28, height: 84, radius: 8),
                ShimmerBox(width: 28, height: 102, radius: 8),
                ShimmerBox(width: 28, height: 92, radius: 8),
                ShimmerBox(width: 28, height: 118, radius: 8),
                ShimmerBox(width: 28, height: 108, radius: 8),
                ShimmerBox(width: 28, height: 126, radius: 8),
              ],
            ),
            const ShimmerBox(width: double.infinity, height: 10, radius: 5),
          ],
        ),
      ),
    );
  }
}
