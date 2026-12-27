import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/util/pace.dart';
import '../../data/models/run_activity.dart';
import '../../data/models/run_result.dart';
import '../../data/recorded_runs.dart';
import '../widgets/fb/fb.dart';
import '../widgets/live_run_map.dart';
import 'share_run_sheet.dart';

/// Post-run summary — the celebratory moment. Hero headline + framed route +
/// headline metrics, with share + delete actions.
///
/// Opened immediately after a run finishes, before the upload completes: [sync]
/// is that in-flight upload, and the territory banner resolves itself when it
/// lands. Leaving the screen after a run goes to History, where the saved run
/// is waiting at the top.
class RunSummaryScreen extends ConsumerWidget {
  const RunSummaryScreen({
    super.key,
    this.run,
    this.claimedAreaSqm,
    this.sync,
  });

  final RunActivity? run;

  /// Territory area (sqm) already known for this run, if any.
  final double? claimedAreaSqm;

  /// The in-flight upload for a just-finished run (null when reopening a past
  /// run from History).
  final Future<RunSyncResult?>? sync;

  bool get _justFinished => sync != null;

  String _duration(Duration d) {
    final String ss = (d.inSeconds % 60).toString().padLeft(2, '0');
    final String mm = (d.inMinutes % 60).toString().padLeft(2, '0');
    return d.inHours > 0 ? '${d.inHours}:$mm:$ss' : '$mm:$ss';
  }

  Future<void> _confirmDelete(
      BuildContext context, WidgetRef ref, RunActivity r) async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Delete run?'),
        content: const Text('This removes the run from your history.'),
        actions: <Widget>[
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: FbColors.coral),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(recordedRunsProvider.notifier).removeRun(r.id);
      if (context.mounted) context.go('/home');
    }
  }

  /// The red card: what happened to the land, then what was saved.
  Widget _claimCard(
    BuildContext context, {
    required String label,
    required Widget value,
  }) {
    final int steps = run?.steps ?? 0;
    return FbCard(
      color: FbColors.accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          FbLabel(label, color: FbColors.onAccent),
          const SizedBox(height: FbSpace.xs),
          value,
          const SizedBox(height: FbSpace.s),
          Text(
              'Run saved · ${NumberFormat.decimalPattern().format(steps)} steps',
              style: FbText.body(size: 14, color: FbColors.onAccent)),
        ],
      ),
    );
  }

  Widget _claimed(BuildContext context, double sqm) => _claimCard(
        context,
        label: 'Territory claimed',
        value: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            '+${sqm < 100000 ? '${NumberFormat.decimalPattern().format(sqm.round())} m²' : '${(sqm / 1e6).toStringAsFixed(2)} km²'}',
            style: FbText.stat(44, color: FbColors.onAccent),
          ),
        ),
      );

  /// Nothing claimed (or not yet) — say why instead of failing silently.
  Widget _message(BuildContext context, String label, String message) =>
      _claimCard(
        context,
        label: label,
        value: Text(message,
            style: FbText.body(
                size: 17, weight: FontWeight.w600, color: FbColors.onAccent)),
      );

  /// Resolves the in-flight upload into the right card.
  Widget _territorySection(BuildContext context, RunSyncResult? r, bool done) {
    if (!_justFinished) {
      final double sqm = claimedAreaSqm ?? 0;
      return sqm > 0
          ? _claimed(context, sqm)
          : _message(context, 'Saved run', 'This run is in your history.');
    }
    if (!done) {
      return _message(context, 'Territory', 'Claiming your land…');
    }
    if (r == null) {
      return _message(context, 'No territory claimed',
          'Saved on your phone. We\'ll claim your land when you\'re back online.');
    }
    if (r.claimedAreaSqm > 0) return _claimed(context, r.claimedAreaSqm);
    return _message(
        context,
        'No territory claimed',
        r.territoryMessage ??
            'This run didn\'t cover enough ground to claim land.');
  }

  void _share(BuildContext context) => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => ShareRunSheet(run: run!)),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FbPalette p = context.fb;
    final String title = run?.title ?? 'Central Park Loop';
    final double km = run?.distanceKm ?? 5.24;
    final double pace = run?.paceMinPerKm ?? 5.38;
    final Duration dur =
        run?.duration ?? const Duration(minutes: 28, seconds: 15);
    final int steps = run?.steps ?? 0;
    final int calories = run?.caloriesKcal ?? 310;
    final bool hasRoute = (run?.route.length ?? 0) >= 2;

    void back() {
      if (_justFinished || !context.canPop()) {
        context.go('/activity');
      } else {
        context.pop();
      }
    }

    // After finishing a run, every way out of this screen (back button, gesture,
    // Done) goes to History with the new run at the top — that's where the user
    // expects to land once the run is saved.
    return PopScope(
      canPop: !_justFinished,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (!didPop && context.mounted) context.go('/activity');
      },
      child: FbScreen(
        child: Column(
          children: <Widget>[
            FbHeader(
              onBack: back,
              title: 'Run summary',
              actions: <Widget>[
                if (run != null)
                  FbIconButton(
                    icon: FbIcons.share,
                    label: 'Share run',
                    onPressed: () => _share(context),
                  ),
              ],
            ),
            Expanded(
              child: FutureBuilder<RunSyncResult?>(
                future: sync,
                builder:
                    (BuildContext c, AsyncSnapshot<RunSyncResult?> snap) {
                  final bool done =
                      snap.connectionState == ConnectionState.done;
                  final int points = snap.data?.pointsAwarded ?? 0;
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(FbSpace.page,
                        FbSpace.m, FbSpace.page, FbSpace.xl),
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: FbLabel(run == null
                                ? ''
                                : DateFormat('EEE d MMM · HH:mm')
                                    .format(run!.date)),
                          ),
                          if (_justFinished) const FbTag('Great run'),
                        ],
                      ),
                      const SizedBox(height: FbSpace.s),
                      Semantics(
                        header: true,
                        child: FbFitText('$title.',
                            style: FbText.headline(60, color: p.text)),
                      ),
                      const SizedBox(height: FbSpace.l),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(FbRadius.card),
                        child: SizedBox(
                          height: 210,
                          child: hasRoute
                              ? LiveRunMap(
                                  route: run!.route,
                                  interactive: false,
                                  showMyLocation: false,
                                )
                              : const ColoredBox(
                                  color: FbColors.ink,
                                  child: Center(
                                    child: FbLabel('No GPS route',
                                        color: FbColors.bone),
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: FbSpace.m),
                      _territorySection(context, snap.data, done),
                      const SizedBox(height: FbSpace.page),
                      FbStatGrid(valueSize: 28, stats: <FbStat>[
                        FbStat('Distance', km.toStringAsFixed(2)),
                        FbStat('Avg pace', formatPace(pace)),
                        FbStat('Duration', _duration(dur)),
                        FbStat('Steps',
                            NumberFormat.decimalPattern().format(steps)),
                        FbStat('Calories', '$calories'),
                        if (points > 0) FbStat('Points', '+$points'),
                      ]),
                      const SizedBox(height: FbSpace.xl),
                      FbButton(
                        style: FbButtonStyle.ink,
                        label: 'Share',
                        icon: FbIcons.share,
                        onPressed:
                            run == null ? null : () => _share(context),
                      ),
                      if (_justFinished) ...<Widget>[
                        const SizedBox(height: FbSpace.m),
                        FbButton(
                          style: FbButtonStyle.ghost,
                          label: 'Done — see my runs',
                          onPressed: () => context.go('/activity'),
                        ),
                      ],
                      const SizedBox(height: FbSpace.s),
                      // Stopping a run saves it outright, so for a run that has
                      // just finished this is the discard choice.
                      Center(
                        child: FbLink(
                          _justFinished ? 'Discard this run' : 'Delete run',
                          color: p.danger,
                          onTap: run == null
                              ? null
                              : () => _confirmDelete(context, ref, run!),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
