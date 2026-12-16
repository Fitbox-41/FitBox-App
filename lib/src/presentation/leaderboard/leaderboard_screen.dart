import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/models/territory.dart';
import '../../data/territory_repository.dart';
import '../auth/auth_controller.dart';
import '../widgets/common.dart';
import '../widgets/fb/fb.dart';

class _Entry {
  const _Entry(this.rank, this.name, this.sqm, this.photoUrl,
      {this.me = false});
  final int rank;
  final String name;
  final double sqm;
  final String? photoUrl;
  final bool me;

  String get area => sqm < 100000
      ? '${NumberFormat.decimalPattern().format(sqm.round())} m²'
      : '${(sqm / 1000000).toStringAsFixed(2)} km²';
}

/// Live leaderboard ranked by territory claimed this week, from the shared map.
class LeaderboardScreen extends ConsumerWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String? myId = ref.watch(authControllerProvider).user?.id;
    final AsyncValue<TerritorySnapshot> async =
        ref.watch(weeklyStandingsProvider);

    return FbPage(
      onRefresh: () async => ref.invalidate(weeklyStandingsProvider),
      children: <Widget>[
        const FbHeadline('Leaderboard.',
            eyebrow: 'Ground claimed this week · top 20 win'),
        const SizedBox(height: FbSpace.xl),
        ...async.when(
          loading: () => const <Widget>[SkeletonCards(count: 6, height: 60)],
          error: (Object e, _) => <Widget>[
            AsyncRetry(
              message: "Couldn't load the leaderboard.",
              onRetry: () => ref.invalidate(weeklyStandingsProvider),
            ),
          ],
          data: (TerritorySnapshot snap) {
            final List<TerritoryArea> sorted = <TerritoryArea>[...snap.areas]
              ..sort((TerritoryArea a, TerritoryArea b) =>
                  b.area.compareTo(a.area));
            final List<_Entry> entries = <_Entry>[
              for (int i = 0; i < sorted.length; i++)
                _Entry(i + 1, sorted[i].userName, sorted[i].area,
                    sorted[i].photoUrl,
                    me: sorted[i].userId == myId),
            ];

            if (entries.isEmpty) {
              return <Widget>[
                FbCard(
                  child: Text(
                      'No territory claimed yet. Run a loop around an area to '
                      'claim your first territory and top the board.',
                      style: FbText.body(color: context.fb.muted)),
                ),
              ];
            }

            return <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Expanded(
                    child: entries.length > 1
                        ? _Podium(entries[1], height: 96)
                        : const SizedBox.shrink(),
                  ),
                  const SizedBox(width: FbSpace.s),
                  Expanded(child: _Podium(entries[0], height: 130)),
                  const SizedBox(width: FbSpace.s),
                  Expanded(
                    child: entries.length > 2
                        ? _Podium(entries[2], height: 72)
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
              const SizedBox(height: FbSpace.l),
              for (final _Entry e in entries.skip(3)) _Row(e),
            ];
          },
        ),
      ],
    );
  }
}

class _Podium extends StatelessWidget {
  const _Podium(this.entry, {required this.height});

  final _Entry entry;
  final double height;

  @override
  Widget build(BuildContext context) {
    final FbPalette p = context.fb;
    final bool first = entry.rank == 1;
    return MergeSemantics(
      child: Column(
        children: <Widget>[
          FbAvatar(
            name: entry.name,
            photoUrl: entry.photoUrl,
            size: first ? 52 : 44,
            color: entry.me || first ? FbColors.accent : FbColors.lilac,
          ),
          const SizedBox(height: FbSpace.s),
          Text(entry.me ? '${entry.name} (you)' : entry.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: FbText.body(size: 14, weight: FontWeight.w600)),
          Text(entry.area, style: FbText.body(size: 12, color: p.muted)),
          const SizedBox(height: FbSpace.s),
          Container(
            height: height,
            width: double.infinity,
            alignment: Alignment.topCenter,
            padding: const EdgeInsets.only(top: FbSpace.m),
            decoration: BoxDecoration(
              color: first ? FbColors.accent : p.card,
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(FbRadius.row)),
              border: Border.all(color: first ? FbColors.accent : p.line),
            ),
            child: Text('${entry.rank}',
                style: FbText.stat(30,
                    color: first ? FbColors.onAccent : p.text)),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.entry);

  final _Entry entry;

  @override
  Widget build(BuildContext context) {
    final FbPalette p = context.fb;
    return MergeSemantics(
      child: Container(
        constraints: const BoxConstraints(minHeight: 60),
        margin: const EdgeInsets.only(bottom: FbSpace.s),
        padding: const EdgeInsets.symmetric(
            horizontal: FbSpace.l, vertical: FbSpace.s),
        decoration: BoxDecoration(
          color: entry.me ? p.ownRow : p.card,
          borderRadius: BorderRadius.circular(FbRadius.row),
          border: Border.all(
              color: entry.me ? FbColors.accent : p.line,
              width: entry.me ? 1.5 : 1),
        ),
        child: Row(
          children: <Widget>[
            FbLabel(entry.rank.toString().padLeft(2, '0'), size: 12),
            const SizedBox(width: FbSpace.m),
            FbAvatar(
              name: entry.name,
              photoUrl: entry.photoUrl,
              size: 36,
              color: entry.me ? FbColors.accent : FbColors.lilac,
            ),
            const SizedBox(width: FbSpace.m),
            Expanded(
              child: Text(entry.me ? '${entry.name} (you)' : entry.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: FbText.body(weight: FontWeight.w600)),
            ),
            const SizedBox(width: FbSpace.s),
            Text(entry.area,
                style: FbText.body(size: 14, weight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
