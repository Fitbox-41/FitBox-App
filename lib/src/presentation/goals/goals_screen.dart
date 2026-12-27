import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/models/fitness_stats.dart';
import '../../data/models/run_activity.dart';
import '../../data/models/territory.dart';
import '../../data/providers.dart';
import '../../data/recorded_runs.dart';
import '../../data/territory_repository.dart';
import '../auth/auth_controller.dart';
import '../widgets/fb/fb.dart';

/// Targets and achievements, all computed from the user's own recorded runs —
/// nothing here is illustrative.
class GoalsScreen extends ConsumerWidget {
  const GoalsScreen({super.key});

  // Targets. Distance and runs are per week; the daily step goal is the one the
  // user set by tapping the ring on Home, not a constant — this screen used to
  // declare its own 8,000 while Home showed 10,000, so the two disagreed.
  static const double _weeklyDistanceGoalKm = 20;
  static const int _weeklyRunGoal = 4;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<RunActivity> runs = ref.watch(recordedRunsProvider);
    final FitnessStats stats = ref.watch(fitnessStatsProvider);
    final int todaySteps = stats.steps;
    final int dailyStepGoal = stats.stepGoal;

    // "This week" = the last 7 days, matching the weekly chart on History.
    final DateTime weekStart =
        DateTime.now().subtract(const Duration(days: 6));
    final Iterable<RunActivity> thisWeek = runs.where((RunActivity r) =>
        r.date.isAfter(DateTime(weekStart.year, weekStart.month, weekStart.day)));
    final double weekKm =
        thisWeek.fold(0.0, (double a, RunActivity r) => a + r.distanceKm);
    final int weekRuns = thisWeek.length;

    final double totalKm =
        runs.fold(0.0, (double a, RunActivity r) => a + r.distanceKm);
    final double bestPace = runs
        .where((RunActivity r) => r.paceMinPerKm > 0)
        .fold(double.infinity,
            (double a, RunActivity r) => r.paceMinPerKm < a ? r.paceMinPerKm : a);

    // Territory-based achievements come from the shared map.
    final String? myId = ref.watch(authControllerProvider).user?.id;
    final double myArea = ref.watch(territoriesProvider).maybeWhen(
          data: (TerritorySnapshot s) => s.areas
              .where((TerritoryArea t) => t.userId == myId)
              .fold(0.0, (double a, TerritoryArea t) => a + t.area),
          orElse: () => 0.0,
        );
    final int myRank = ref.watch(territoriesProvider).maybeWhen(
          data: (TerritorySnapshot s) {
            final List<TerritoryArea> ranked = <TerritoryArea>[...s.areas]
              ..sort((TerritoryArea a, TerritoryArea b) =>
                  b.area.compareTo(a.area));
            return ranked.indexWhere((TerritoryArea t) => t.userId == myId) + 1;
          },
          orElse: () => 0,
        );

    final NumberFormat fmt = NumberFormat.decimalPattern();
    return FbScreen(
      safeBottom: false,
      child: Column(
        children: <Widget>[
          const FbHeader(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(recordedRunsProvider);
                ref.invalidate(territoriesProvider);
              },
              child: ListView(
                padding: EdgeInsets.fromLTRB(FbSpace.page, FbSpace.s,
                    FbSpace.page,
                    MediaQuery.paddingOf(context).bottom + FbSpace.l),
                children: <Widget>[
                  const FbHeadline('Goals.'),
                  const SizedBox(height: FbSpace.l),
                  const FbLabel('Targets'),
                  const SizedBox(height: FbSpace.s),
                  _GoalCard(
                    label: 'Daily steps',
                    value:
                        '${fmt.format(todaySteps)} / ${fmt.format(dailyStepGoal)}',
                    progress: (todaySteps / dailyStepGoal).clamp(0.0, 1.0),
                  ),
                  const SizedBox(height: 10),
                  _GoalCard(
                    label: 'Weekly distance',
                    value: '${weekKm.toStringAsFixed(1)} / '
                        '${_weeklyDistanceGoalKm.toStringAsFixed(0)} km',
                    progress:
                        (weekKm / _weeklyDistanceGoalKm).clamp(0.0, 1.0),
                  ),
                  const SizedBox(height: 10),
                  _GoalCard(
                    label: 'Weekly runs',
                    value: '$weekRuns / $_weeklyRunGoal runs',
                    progress: (weekRuns / _weeklyRunGoal).clamp(0.0, 1.0),
                  ),
                  const SizedBox(height: FbSpace.xl),
                  const FbLabel('Achievements'),
                  const SizedBox(height: FbSpace.m),
                  _BadgeGrid(badges: <_Badge>[
                    _Badge(
                        icon: FbIcons.bolt,
                        label: 'First run',
                        unlocked: runs.isNotEmpty),
                    _Badge(
                        icon: FbIcons.flame,
                        label: '3-day streak',
                        unlocked: _longestStreak(runs) >= 3),
                    _Badge(
                        icon: FbIcons.mountain,
                        label: '10 km club',
                        unlocked: totalKm >= 10),
                    _Badge(
                        icon: FbIcons.territory,
                        label: 'Landowner',
                        unlocked: myArea >= 100000), // 0.1 km² held
                    _Badge(
                        icon: FbIcons.speed,
                        label: 'Sub-6 pace',
                        unlocked: bestPace.isFinite && bestPace < 6),
                    _Badge(
                        icon: FbIcons.trophy,
                        label: 'Top of map',
                        unlocked: myRank == 1),
                  ]),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Longest run of consecutive days with at least one recorded run.
  static int _longestStreak(List<RunActivity> runs) {
    if (runs.isEmpty) return 0;
    final Set<int> days = runs
        .map((RunActivity r) =>
            DateTime(r.date.year, r.date.month, r.date.day)
                .millisecondsSinceEpoch ~/
            86400000)
        .toSet();
    final List<int> sorted = days.toList()..sort();
    int best = 1;
    int current = 1;
    for (int i = 1; i < sorted.length; i++) {
      if (sorted[i] == sorted[i - 1] + 1) {
        current += 1;
        if (current > best) best = current;
      } else {
        current = 1;
      }
    }
    return best;
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard(
      {required this.label, required this.value, required this.progress});

  final String label;
  final String value;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final FbPalette p = context.fb;
    return FbCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          FbLabel(label),
          const SizedBox(height: FbSpace.s),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(value, style: FbText.stat(28, color: p.text)),
                ),
              ),
              const SizedBox(width: FbSpace.m),
              Text('${(progress * 100).round()}%',
                  style: FbText.stat(28, color: FbColors.accent)),
            ],
          ),
          const SizedBox(height: FbSpace.m),
          ExcludeSemantics(child: FbTicks(value: progress)),
        ],
      ),
    );
  }
}

class _BadgeGrid extends StatelessWidget {
  const _BadgeGrid({required this.badges});

  final List<_Badge> badges;

  @override
  Widget build(BuildContext context) => Column(
        children: <Widget>[
          for (int row = 0; row < badges.length; row += 3)
            Padding(
              padding: const EdgeInsets.only(bottom: FbSpace.l),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  for (final _Badge b in badges.skip(row).take(3))
                    Expanded(child: b),
                ],
              ),
            ),
        ],
      );
}

class _Badge extends StatelessWidget {
  const _Badge(
      {required this.icon, required this.label, required this.unlocked});

  final FbIcons icon;
  final String label;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    final FbPalette p = context.fb;
    return MergeSemantics(
      child: Semantics(
        value: unlocked ? 'Unlocked' : 'Locked',
        child: Column(
          children: <Widget>[
            CustomPaint(
              foregroundPainter: unlocked ? null : _DashedCircle(p.line),
              child: Container(
                width: 58,
                height: 58,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: unlocked ? FbColors.accent : null,
                ),
                child: FbIcon(icon,
                    size: 24, color: unlocked ? FbColors.onAccent : p.muted),
              ),
            ),
            const SizedBox(height: FbSpace.s),
            Text(label,
                textAlign: TextAlign.center,
                style: FbText.body(
                    size: 12,
                    weight: FontWeight.w500,
                    color: unlocked ? p.text : p.muted)),
          ],
        ),
      ),
    );
  }
}

class _DashedCircle extends CustomPainter {
  const _DashedCircle(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const int dashes = 24;
    const double sweep = 6.283185307179586 / dashes;
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final Rect rect = (Offset.zero & size).deflate(1);
    for (int i = 0; i < dashes; i++) {
      canvas.drawArc(rect, i * sweep, sweep * 0.55, false, paint);
    }
  }

  @override
  bool shouldRepaint(_DashedCircle old) => old.color != color;
}
