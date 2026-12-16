import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/util/pace.dart';
import '../../data/models/run_activity.dart';
import '../../data/recorded_runs.dart';
import '../widgets/fb/fb.dart';
import '../widgets/route_thumbnail.dart';

enum _Filter { all, runs, walks }

/// Saved runs carry no type, so a walk is told apart by pace: 12:00 /km
/// (5 km/h) or slower. A run with no distance counts as a run.
bool isWalk(RunActivity r) => r.paceMinPerKm >= 12;

class ActivityScreen extends ConsumerStatefulWidget {
  const ActivityScreen({super.key});

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen> {
  /// First day of the chosen month; null means whatever month it is now.
  DateTime? _chosen;
  _Filter _filter = _Filter.all;

  static DateTime _monthOf(DateTime d) => DateTime(d.year, d.month);

  Future<void> _pickMonth(List<RunActivity> runs, DateTime selected) async {
    final DateTime thisMonth = _monthOf(DateTime.now());
    final List<DateTime> months = <DateTime>{
      thisMonth,
      ...runs.map((RunActivity r) => _monthOf(r.date)),
    }.toList()
      ..sort((DateTime a, DateTime b) => b.compareTo(a));

    final DateTime? picked = await showModalBottomSheet<DateTime>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      builder: (BuildContext ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(
              FbSpace.page, 0, FbSpace.page, FbSpace.l),
          children: <Widget>[
            for (final DateTime m in months)
              FbListRow(
                title: DateFormat('MMMM yyyy').format(m),
                trailing: m == selected
                    ? const FbIcon(FbIcons.check)
                    : const SizedBox.shrink(),
                onTap: () => Navigator.of(ctx).pop(m),
              ),
          ],
        ),
      ),
    );
    if (picked != null && mounted) {
      setState(() => _chosen = picked == thisMonth ? null : picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final FbPalette p = context.fb;
    final List<RunActivity> all = ref.watch(recordedRunsProvider);
    final DateTime month = _chosen ?? _monthOf(DateTime.now());
    final List<RunActivity> inMonth = all
        .where((RunActivity r) => _monthOf(r.date) == month)
        .toList();
    final List<RunActivity> shown = inMonth
        .where((RunActivity r) => switch (_filter) {
              _Filter.all => true,
              _Filter.runs => !isWalk(r),
              _Filter.walks => isWalk(r),
            })
        .toList();

    final double km =
        inMonth.fold(0, (double a, RunActivity r) => a + r.distanceKm);
    final int minutes =
        inMonth.fold(0, (int a, RunActivity r) => a + r.duration.inMinutes);
    final String monthName = DateFormat('MMMM').format(month);

    return FbScreen(
      safeBottom: false,
      child: Column(
        children: <Widget>[
          FbHeader(
            actions: <Widget>[
              Semantics(
                button: true,
                hint: 'Choose a month',
                child: InkWell(
                  onTap: () => _pickMonth(all, month),
                  customBorder: const StadiumBorder(),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: FbSize.tap),
                    child: Center(
                      widthFactor: 1,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 9),
                        decoration: ShapeDecoration(
                          color: p.card,
                          shape: StadiumBorder(
                              side: BorderSide(color: p.line)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(monthName,
                                style: FbText.body(
                                    size: 14, weight: FontWeight.w600)),
                            const SizedBox(width: 6),
                            const FbIcon(FbIcons.chevronDown, size: 16),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          Expanded(
            child: RefreshIndicator(
              // Also pushes up any run that never reached the backend, so a
              // pull is how you recover the points and territory a flaky
              // connection cost you.
              onRefresh: () async {
                await ref
                    .read(recordedRunsProvider.notifier)
                    .retryPendingSyncs();
                ref.invalidate(recordedRunsProvider);
              },
              child: ListView(
                padding: EdgeInsets.fromLTRB(FbSpace.page, FbSpace.s,
                    FbSpace.page,
                    MediaQuery.paddingOf(context).bottom + FbSpace.l),
                children: <Widget>[
                  const FbHeadline('History.'),
                  const SizedBox(height: FbSpace.l),
                  FbStatGrid(
                    valueSize: 30,
                    stats: <FbStat>[
                      FbStat(_chosen == null ? 'This month' : monthName,
                          '${km.toStringAsFixed(km < 10 ? 1 : 0)} km'),
                      FbStat('Time',
                          '${(minutes / 60).toStringAsFixed(minutes < 600 ? 1 : 0)} h'),
                      FbStat('Runs', '${inMonth.length}'),
                    ],
                  ),
                  const SizedBox(height: FbSpace.l),
                  _WeekChart(runs: all),
                  const SizedBox(height: FbSpace.m),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: <Widget>[
                        _pill('All activity', _Filter.all),
                        _pill('Runs', _Filter.runs),
                        _pill('Walks', _Filter.walks),
                      ],
                    ),
                  ),
                  if (shown.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: FbSpace.m),
                      child: FbCard(
                        child: Text(
                          all.isEmpty
                              ? 'No runs yet. Start one from Home.'
                              : 'Nothing here for $monthName.',
                          style: FbText.body(color: p.muted),
                        ),
                      ),
                    )
                  else
                    for (final RunActivity r in shown)
                      FbListRow(
                        leading: RouteThumbnail(route: r.route),
                        title: r.title,
                        subtitle: '${DateFormat('d MMM').format(r.date)} · '
                            '${formatPace(r.paceMinPerKm)} /km',
                        trailing: Text(
                            '${r.distanceKm.toStringAsFixed(1)} km',
                            style: FbText.stat(22, color: p.text)),
                        onTap: () => context.push('/run-summary', extra: r),
                      ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pill(String label, _Filter value) {
    final FbPalette p = context.fb;
    final bool on = _filter == value;
    return Padding(
      padding: const EdgeInsets.only(right: FbSpace.s),
      child: Semantics(
        button: true,
        selected: on,
        child: InkWell(
          onTap: () => setState(() => _filter = value),
          customBorder: const StadiumBorder(),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: FbSize.tap),
            child: Center(
              widthFactor: 1,
              child: Container(
                constraints: const BoxConstraints(minHeight: 40),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: ShapeDecoration(
                  color: on ? FbColors.accent : p.card,
                  shape: StadiumBorder(
                      side: BorderSide(color: on ? FbColors.accent : p.line)),
                ),
                child: Text(label,
                    style: FbText.body(
                        size: 14,
                        weight: FontWeight.w600,
                        color: on ? FbColors.onAccent : p.text)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Distance on each of the last seven days, today highlighted.
class _WeekChart extends StatelessWidget {
  const _WeekChart({required this.runs});

  final List<RunActivity> runs;

  @override
  Widget build(BuildContext context) {
    final FbPalette p = context.fb;
    final DateTime now = DateTime.now();
    final List<DateTime> days = <DateTime>[
      for (int i = 6; i >= 0; i--) DateTime(now.year, now.month, now.day - i),
    ];
    final List<double> km = <double>[
      for (final DateTime d in days)
        runs
            .where((RunActivity r) =>
                r.date.year == d.year &&
                r.date.month == d.month &&
                r.date.day == d.day)
            .fold(0.0, (double a, RunActivity r) => a + r.distanceKm),
    ];
    final double top = km.fold(0.0, (double a, double b) => a > b ? a : b);
    final double total = km.fold(0.0, (double a, double b) => a + b);

    return Semantics(
      label: 'Last seven days, ${total.toStringAsFixed(1)} kilometres',
      excludeSemantics: true,
      child: FbCard(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: <Widget>[
            Row(
              children: <Widget>[
                const Expanded(child: FbLabel('This week')),
                Text('${total.toStringAsFixed(1)} km',
                    style:
                        FbText.body(size: 14, weight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                for (int i = 0; i < days.length; i++) ...<Widget>[
                  if (i > 0) const SizedBox(width: FbSpace.s),
                  Expanded(
                    child: Column(
                      children: <Widget>[
                        SizedBox(
                          height: 84,
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: Container(
                              height: km[i] <= 0 || top <= 0
                                  ? 6
                                  : 8 + 76 * km[i] / top,
                              decoration: BoxDecoration(
                                color: km[i] <= 0
                                    ? p.line
                                    : i == days.length - 1
                                        ? FbColors.accent
                                        : p.idle,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: FbSpace.s),
                        FbLabel(DateFormat('EEEEE').format(days[i])),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
