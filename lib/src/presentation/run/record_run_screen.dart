import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';

import '../../core/util/pace.dart';
import '../../data/models/run_result.dart';
import '../../data/recorded_runs.dart';
import '../../data/run_session.dart';
import '../widgets/fb/fb.dart';
import '../widgets/live_run_map.dart';
import 'location_gate.dart';

/// Live run recording. A per-second timer + the device step sensor drive the
/// metrics; GPS + the live map arrive with the Maps key. Everything shown here
/// is recorded in-app by the user — never synced from a health app.
class RecordRunScreen extends ConsumerStatefulWidget {
  const RecordRunScreen({super.key});

  @override
  ConsumerState<RecordRunScreen> createState() => _RecordRunScreenState();
}

class _RecordRunScreenState extends ConsumerState<RecordRunScreen>
    with WidgetsBindingObserver {
  int? _countdown = 3; // 3-2-1 before the session starts
  Timer? _countdownTimer;

  /// Null until checked. Anything but ready holds the countdown.
  LocationAccess? _access;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkAccess();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Back from the settings screen.
    if (state == AppLifecycleState.resumed &&
        _access != LocationAccess.ready) {
      _checkAccess();
    }
  }

  Future<void> _checkAccess() async {
    final LocationAccess access = await checkLocationAccess();
    if (!mounted || _access == LocationAccess.ready) return;
    access == LocationAccess.ready
        ? _startCountdown()
        : setState(() => _access = access);
  }

  Future<void> _allowLocation() async {
    try {
      await Geolocator.requestPermission();
    } catch (_) {/* the re-check below shows where things stand */}
    await _checkAccess();
  }

  void _startCountdown() {
    setState(() => _access = LocationAccess.ready);
    HapticFeedback.mediumImpact();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (Timer t) {
      if (!mounted) return;
      final int next = (_countdown ?? 1) - 1;
      if (next <= 0) {
        t.cancel();
        setState(() => _countdown = null);
        HapticFeedback.heavyImpact();
        ref.read(runSessionProvider.notifier).start();
      } else {
        setState(() => _countdown = next);
        HapticFeedback.selectionClick();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _countdownTimer?.cancel();
    super.dispose();
  }

  String _fmt(Duration d) {
    final int m = d.inMinutes % 60;
    final int s = d.inSeconds % 60;
    final String mm = m.toString().padLeft(2, '0');
    final String ss = s.toString().padLeft(2, '0');
    return d.inHours > 0 ? '${d.inHours}:$mm:$ss' : '$mm:$ss';
  }

  /// Ends the run and **saves it**, with no "save or discard?" dialog.
  ///
  /// A run is minutes of the user's effort, and the dialog put Discard one
  /// stray tap away from destroying it. Stopping now always keeps the run; the
  /// summary screen offers to discard it, which is the safe way round — the
  /// worst case is an unwanted run in the history, not a lost one.
  Future<void> _stop() async {
    HapticFeedback.mediumImpact();
    final run = ref.read(runSessionProvider.notifier).finish();
    // Store locally first — that's fast, and it's what History reads, so the
    // run is never lost even if the upload fails.
    await ref.read(recordedRunsProvider.notifier).addRun(run);
    // Upload in the background: the server saves the run, claims the territory
    // its route covered and credits the distance points. The summary opens
    // straight away and fills those in when this lands, so finishing a run
    // never waits on the network.
    final Future<RunSyncResult?> sync =
        ref.read(recordedRunsProvider.notifier).syncRun(run);
    if (mounted) {
      context.pushReplacement('/run-summary',
          extra: RunResult(run: run, sync: sync));
    }
  }

  void _close() {
    ref.read(runSessionProvider.notifier).discard();
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final FbPalette p = context.fb;
    final RunSession s = ref.watch(runSessionProvider);
    final bool paused = s.status == RunStatus.paused;
    final Size screen = MediaQuery.sizeOf(context);
    final RunSessionController session =
        ref.read(runSessionProvider.notifier);

    if (_access == null) return const FbScreen(child: SizedBox.shrink());
    if (_access != LocationAccess.ready) {
      return FbScreen(
        child: LocationGate(
          access: _access!,
          onAllow: _allowLocation,
          onSkip: _startCountdown,
          // The deep link opens this screen with nothing underneath.
          onClose: () => context.canPop() ? context.pop() : context.go('/home'),
        ),
      );
    }

    return FbScreen(
      safeTop: false,
      safeBottom: false,
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: LiveRunMap(
              route: s.route,
              follow: true,
              padding: EdgeInsets.only(bottom: screen.height * 0.5),
            ),
          ),
          Positioned(
            top: MediaQuery.paddingOf(context).top + FbSpace.s,
            left: FbSpace.l,
            right: FbSpace.l,
            child: Row(
              children: <Widget>[
                FbTag(
                  paused ? 'Paused' : 'Recording',
                  dot: paused ? FbColors.lilac : FbColors.onAccent,
                ),
                const Spacer(),
                FbIconButton(
                  icon: FbIcons.close,
                  label: 'Discard run',
                  onPressed: _close,
                ),
              ],
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: screen.height * 0.72),
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: p.bg,
                  borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(32)),
                ),
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                      FbSpace.xl,
                      FbSpace.xl,
                      FbSpace.xl,
                      FbSpace.l + MediaQuery.paddingOf(context).bottom),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          const Expanded(child: FbLabel('Time')),
                          FbLabel(
                            s.route.isEmpty
                                ? 'Run · waiting for GPS'
                                : 'Run · GPS on',
                            color: FbColors.accent,
                          ),
                        ],
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(_fmt(s.elapsed),
                            style: FbText.stat(96, color: p.text)),
                      ),
                      const SizedBox(height: FbSpace.m),
                      Divider(color: p.line),
                      const SizedBox(height: FbSpace.l),
                      FbStatGrid(columns: 2, valueSize: 32, stats: <FbStat>[
                        FbStat('Distance km', s.distanceKm.toStringAsFixed(2)),
                        FbStat('Pace /km', formatPace(s.paceMinPerKm)),
                        FbStat('Steps', '${s.steps}'),
                        FbStat('Kcal', '${s.calories}'),
                      ]),
                      const SizedBox(height: FbSpace.xl),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          FbIconButton(
                            size: 76,
                            icon: paused ? FbIcons.play : FbIcons.pause,
                            label: paused ? 'Resume run' : 'Pause run',
                            onPressed: () {
                              HapticFeedback.mediumImpact();
                              paused ? session.resume() : session.pause();
                            },
                          ),
                          const SizedBox(width: FbSpace.xl),
                          FbIconButton(
                            size: 76,
                            icon: FbIcons.stop,
                            label: 'Finish run',
                            background: FbColors.accent,
                            color: FbColors.onAccent,
                            onPressed: _stop,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (_countdown != null)
            Positioned.fill(
              child: _Countdown(count: _countdown!, onCancel: _close),
            ),
        ],
      ),
    );
  }
}

/// The 3-2-1 over the map before recording starts.
class _Countdown extends StatelessWidget {
  const _Countdown({required this.count, required this.onCancel});

  final int count;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: FbColors.ink.withValues(alpha: 0.78),
        child: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              const Spacer(),
              const FbLabel('Get ready', color: FbColors.accent),
              Flexible(
                flex: 6,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Semantics(
                    liveRegion: true,
                    child: Text('$count',
                        style: FbText.stat(260, color: FbColors.accent)),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: FbSpace.l),
                child: Text('Recording starts in a moment',
                    textAlign: TextAlign.center,
                    style: FbText.body(size: 16, color: FbColors.bone)),
              ),
              const Spacer(),
              FbLink('Cancel', color: FbColors.bone, onTap: onCancel),
              const SizedBox(height: FbSpace.l),
            ],
          ),
        ),
      );
}
