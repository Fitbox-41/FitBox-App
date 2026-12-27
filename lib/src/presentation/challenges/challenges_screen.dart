import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/challenge_repository.dart';
import '../../data/models/challenge.dart';
import '../../data/providers.dart';
import '../auth/auth_controller.dart';
import '../widgets/common.dart';
import '../widgets/fb/fb.dart';
import '../widgets/guest_gate.dart';

/// Challenges — admin-created goals (steps / distance) that reward wallet points.
class ChallengesScreen extends ConsumerWidget {
  const ChallengesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(guestModeProvider)) {
      return const FbPage(children: <Widget>[
        GuestGate(
          title: 'Challenges.',
          message:
              'Sign in to take on challenges and earn points for staying active.',
        ),
      ]);
    }

    final AsyncValue<List<Challenge>> async = ref.watch(challengesProvider);
    return FbPage(
      onRefresh: () async => ref.invalidate(challengesProvider),
      children: <Widget>[
        const FbHeadline('Challenges.',
            body: 'Earn points for hitting goals.'),
        const SizedBox(height: FbSpace.xl),
        ...async.when(
          loading: () => const <Widget>[SkeletonCards(count: 2, height: 220)],
          error: (Object e, _) => <Widget>[
            AsyncRetry(
              message: "Couldn't load challenges.",
              onRetry: () => ref.invalidate(challengesProvider),
            ),
          ],
          data: (List<Challenge> list) => <Widget>[
            if (list.isEmpty)
              FbCard(
                child: Text(
                    'No challenges right now. Check back soon for new ways '
                    'to earn points.',
                    style: FbText.body(color: context.fb.muted)),
              ),
            for (final Challenge c in list)
              Padding(
                padding: const EdgeInsets.only(bottom: FbSpace.m),
                child: _ChallengeCard(c, key: ValueKey<String>(c.id)),
              ),
          ],
        ),
      ],
    );
  }
}

class _ChallengeCard extends ConsumerStatefulWidget {
  const _ChallengeCard(this.c, {super.key});
  final Challenge c;
  @override
  ConsumerState<_ChallengeCard> createState() => _ChallengeCardState();
}

class _ChallengeCardState extends ConsumerState<_ChallengeCard> {
  bool _busy = false;

  String _remaining(DateTime deadline) {
    final Duration d = deadline.difference(DateTime.now());
    if (d.isNegative) return 'Ended';
    if (d.inDays >= 1) return '${d.inDays}d ${d.inHours % 24}h left';
    if (d.inHours >= 1) return '${d.inHours}h ${d.inMinutes % 60}m left';
    return '${d.inMinutes}m left';
  }

  Future<void> _join() async {
    setState(() => _busy = true);
    try {
      await ref.read(challengeRepositoryProvider).join(widget.c.id);
      ref.invalidate(challengesProvider);
    } catch (_) {
      _snack("Couldn't join the challenge.");
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _claim() async {
    setState(() => _busy = true);
    try {
      final int awarded =
          await ref.read(challengeRepositoryProvider).claim(widget.c.id);
      ref.invalidate(challengesProvider);
      ref.invalidate(walletProvider);
      _snack('🎉 Reward claimed — +$awarded points!');
    } catch (_) {
      _snack("Couldn't claim — the reward limit may be reached.");
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Leave a challenge. Confirmed first, because the progress made is lost and
  /// rejoining restarts the clock rather than resuming it.
  Future<void> _leave() async {
    final bool ok = await showDialog<bool>(
          context: context,
          builder: (BuildContext ctx) => AlertDialog(
            title: const Text('Exit this challenge?'),
            content: const Text(
                'Your progress so far is lost. You can join again later, but '
                'the time window starts over.'),
            actions: <Widget>[
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Stay in')),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: TextButton.styleFrom(foregroundColor: ctx.fb.danger),
                child: const Text('Exit challenge'),
              ),
            ],
          ),
        ) ??
        false;
    if (!ok) return;
    setState(() => _busy = true);
    try {
      await ref.read(challengeRepositoryProvider).leave(widget.c.id);
      ref.invalidate(challengesProvider);
      _snack('You left the challenge.');
    } catch (_) {
      _snack("Couldn't leave the challenge.");
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(m)));
  }

  @override
  Widget build(BuildContext context) {
    final Challenge c = widget.c;
    final FbPalette p = context.fb;
    final String? left = c.joined && !c.claimed && c.deadline != null
        ? _remaining(c.deadline!)
        : null;
    final List<String> meta = <String>[
      c.joined ? c.progressLabel : '${c.goalLabel} in ${c.durationDays} days',
      if (c.userCap > 0) '${c.rewardedSoFar} of ${c.userCap} claimed',
    ];
    return FbCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              FbTag('+${c.rewardPoints} pts'),
              const Spacer(),
              if (left != null) FbLabel(left),
            ],
          ),
          const SizedBox(height: FbSpace.m),
          FbFitText(c.title, style: FbText.headline(34, color: p.text)),
          if (c.description.isNotEmpty) ...<Widget>[
            const SizedBox(height: FbSpace.s),
            Text(c.description, style: FbText.body(color: p.muted)),
          ],
          const SizedBox(height: FbSpace.m),
          FbLabel(meta.join(' · ')),
          if (c.joined) ...<Widget>[
            const SizedBox(height: FbSpace.m),
            FbTicks(value: c.progressFraction),
          ],
          const SizedBox(height: FbSpace.l),
          _action(c),
          // Leaving is only possible while the reward is unclaimed — after that
          // the join record is the receipt for the points paid.
          if (c.joined && !c.claimed)
            Center(
              child:
                  FbLink('Exit challenge', onTap: _busy ? null : _leave),
            ),
        ],
      ),
    );
  }

  Widget _action(Challenge c) {
    if (c.claimed) return const _Status('Reward claimed');
    if (c.canClaim) {
      return FbButton(
        label: 'Claim +${c.rewardPoints} points',
        loading: _busy,
        onPressed: _busy ? null : _claim,
      );
    }
    if (!c.joined) {
      return FbButton(
        label: 'Join challenge',
        loading: _busy,
        onPressed: _busy ? null : _join,
      );
    }
    if (c.capReached) return const _Status('Reward limit reached');
    return const _Status('In progress');
  }
}

/// A state, drawn like a button that can't be pressed.
class _Status extends StatelessWidget {
  const _Status(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minHeight: FbSize.button),
        alignment: Alignment.center,
        decoration: ShapeDecoration(
          color: context.fb.line,
          shape: const StadiumBorder(),
        ),
        child: Text(label,
            style: FbText.body(size: 17, weight: FontWeight.w600)),
      );
}
