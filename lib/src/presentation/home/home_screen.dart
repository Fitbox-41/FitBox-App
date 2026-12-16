import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/config/app_config.dart';
import '../../core/util/season.dart';
import '../../data/challenge_repository.dart';
import '../../data/models/challenge.dart';
import '../../data/models/fitness_stats.dart';
import '../../data/notifications_repository.dart';
import '../../data/providers.dart';
import '../../data/recorded_runs.dart';
import '../../data/step_goal.dart';
import '../../data/territory_repository.dart';
import '../auth/auth_controller.dart';
import '../widgets/external_link.dart';
import '../widgets/fb/fb.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FitnessStats s = ref.watch(fitnessStatsProvider);
    final String? name = ref.watch(authControllerProvider).user?.name;
    final String greeting =
        (name != null && name.isNotEmpty) ? name.split(' ').first : 'athlete';
    final bool signedIn = name != null;

    // Watched here so Challenges is already loaded by the time it's tapped: the
    // backend is serverless and the first fetch is slow.
    final List<Challenge> challenges =
        ref.watch(challengesProvider).value ?? const <Challenge>[];
    final int open = challenges
        .where((Challenge c) => !c.claimed && !c.capReached)
        .length;
    final int? points =
        signedIn ? ref.watch(walletProvider).value?.balance : null;

    // Ticker: only what there is real data for.
    final AppNotification? territoryNews = signedIn
        ? ref
            .watch(notificationsProvider)
            .value
            ?.items
            .where((AppNotification n) => n.type == 'territory' && !n.read)
            .firstOrNull
        : null;
    final String? season = seasonCountdown(
        ref.watch(territoriesProvider).value?.seasonEndsAt);
    final Challenge? live =
        challenges.where((Challenge c) => !c.claimed && !c.capReached).firstOrNull;
    final List<String> ticker = <String>[
      if (territoryNews != null && territoryNews.title.isNotEmpty)
        territoryNews.title,
      if (season != null) 'Season ends in $season',
      if (live != null) '${live.title} is live',
    ];

    final EdgeInsets page = const EdgeInsets.symmetric(horizontal: FbSpace.page);

    return FbScreen(
      safeBottom: false,
      child: Column(
        children: <Widget>[
          FbHeader(
            actions: <Widget>[
              FbIconButton(
                icon: FbIcons.bell,
                label: 'Notifications',
                onPressed: () => context.push('/notifications'),
              ),
            ],
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async => ref.invalidate(recordedRunsProvider),
              child: ListView(
                padding: EdgeInsets.only(
                  top: FbSpace.xs,
                  bottom: MediaQuery.paddingOf(context).bottom + FbSpace.l,
                ),
                children: <Widget>[
                  Padding(
                    padding: page,
                    child: FbHeadline(
                      'Hi, $greeting.',
                      eyebrow: DateFormat('EEE d MMM').format(DateTime.now()),
                      size: 48,
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (ticker.isNotEmpty) FbMarquee(items: ticker),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                        FbSpace.page, FbSpace.l, FbSpace.page, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        _StepsCard(stats: s),
                        const SizedBox(height: FbSpace.m),
                        FbButton(
                          label: 'Start a run',
                          onPressed: () => context.push('/record-run'),
                        ),
                        const SizedBox(height: FbSpace.m),
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Expanded(
                                child: _NavCard(
                                  icon: FbIcons.trophy,
                                  iconColor: context.fb.lilacText,
                                  title: 'Challenges',
                                  subtitle: open > 0
                                      ? '$open open · earn points'
                                      : 'Earn points for goals',
                                  onTap: () => context.push('/challenges'),
                                ),
                              ),
                              const SizedBox(width: FbSpace.m),
                              // Opened over the app so spending points never
                              // means leaving FitBox.
                              Expanded(
                                child: _NavCard(
                                  icon: FbIcons.bag,
                                  iconColor: context.fb.limeText,
                                  title: 'FitBox Shop',
                                  subtitle: (points ?? 0) > 0
                                      ? 'Spend $points points'
                                      : 'Spend your points',
                                  onTap: () => openInAppBrowser(
                                      context, AppConfig.shopUrl),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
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
}

class _NavCard extends StatelessWidget {
  const _NavCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final FbIcons icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final FbPalette p = context.fb;
    return FbCard(
      onTap: onTap,
      padding: const EdgeInsets.all(FbSpace.l),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Row(
              children: <Widget>[
                FbIcon(icon, size: 22, color: iconColor),
                const Spacer(),
                FbIcon(FbIcons.arrowRight, size: 18, color: p.muted),
              ],
            ),
            const SizedBox(height: FbSpace.l),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title,
                    style: FbText.body(size: 17, weight: FontWeight.w600)),
                Text(subtitle, style: FbText.body(size: 13, color: p.muted)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Today's steps against the daily goal. Tapping it sets the goal.
class _StepsCard extends ConsumerWidget {
  const _StepsCard({required this.stats});

  final FitnessStats stats;

  Future<void> _editGoal(BuildContext context, WidgetRef ref) async {
    int value = stats.stepGoal;
    final int? chosen = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      // Above the shell, or the dock covers the sheet's button.
      useRootNavigator: true,
      builder: (BuildContext ctx) => StatefulBuilder(
        builder: (BuildContext ctx, void Function(void Function()) setLocal) {
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(FbSpace.xl, FbSpace.s, FbSpace.xl,
                FbSpace.xl + MediaQuery.viewInsetsOf(ctx).bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const FbHeadline('Daily step goal.',
                    size: 30, body: 'Pick what a good day looks like for you.'),
                const SizedBox(height: FbSpace.l),
                Center(
                  child: Text(NumberFormat.decimalPattern().format(value),
                      style: FbText.stat(44, color: ctx.fb.text)),
                ),
                Slider(
                  value: value.clamp(2000, 30000).toDouble(),
                  min: 2000,
                  max: 30000,
                  divisions: 28, // 1,000-step steps
                  onChanged: (double v) =>
                      setLocal(() => value = (v / 1000).round() * 1000),
                ),
                const SizedBox(height: FbSpace.s),
                FbButton(
                  label: 'Set goal',
                  onPressed: () => Navigator.of(ctx).pop(value),
                ),
              ],
            ),
          );
        },
      ),
    );
    if (chosen != null) await ref.read(stepGoalProvider.notifier).set(chosen);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final NumberFormat fmt = NumberFormat.decimalPattern();
    final FbPalette p = context.fb;
    return Semantics(
      button: true,
      hint: 'Sets your daily step goal',
      child: FbCard(
        onTap: () => _editGoal(context, ref),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Expanded(child: FbLabel('Today’s steps')),
                FbTag('${(stats.stepProgress * 100).round()}%'),
              ],
            ),
            const SizedBox(height: FbSpace.m),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: <Widget>[
                  Text(fmt.format(stats.steps),
                      style: FbText.stat(72, color: p.text)),
                  const SizedBox(width: 10),
                  Text('/ ${fmt.format(stats.stepGoal)}',
                      style: FbText.body(size: 16, color: p.muted)),
                ],
              ),
            ),
            const SizedBox(height: FbSpace.l),
            FbTicks(value: stats.stepProgress),
            const SizedBox(height: 18),
            Divider(color: p.line),
            const SizedBox(height: FbSpace.l),
            FbStatGrid(stats: <FbStat>[
              FbStat('Kcal', '${stats.caloriesKcal}'),
              FbStat('Km', stats.distanceKm.toStringAsFixed(1)),
              FbStat('Mins', '${stats.activeMinutes}'),
            ]),
          ],
        ),
      ),
    );
  }
}
