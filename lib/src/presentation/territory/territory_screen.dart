import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/util/season.dart';
import '../../data/models/territory.dart';
import '../../data/territory_repository.dart';
import '../auth/auth_controller.dart';
import '../widgets/fb/fb.dart';
import '../widgets/live_run_map.dart';

String _fmtArea(double sqm) {
  if (sqm <= 0) return '0 m²';
  if (sqm < 100000) return '${NumberFormat.decimalPattern().format(sqm.round())} m²';
  return '${(sqm / 1000000).toStringAsFixed(2)} km²';
}

String _grouped(int v) => NumberFormat.decimalPattern().format(v);

/// The shared Territory map — a full-screen live map showing every user's
/// captured territory (yours red, rivals lilac) plus your location. Run a loop
/// to claim the area you enclose; overlaps are taken from whoever held them.
class TerritoryScreen extends ConsumerWidget {
  const TerritoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FbPalette p = context.fb;
    final String? myId = ref.watch(authControllerProvider).user?.id;
    final AsyncValue<TerritorySnapshot> async = ref.watch(territoriesProvider);
    final TerritorySnapshot? snap = async.asData?.value;
    final List<TerritoryArea> list = snap?.areas ?? const <TerritoryArea>[];
    final TerritoryView view = ref.watch(territoryViewProvider);

    final Iterable<TerritoryArea> mine =
        list.where((TerritoryArea t) => t.userId == myId);
    final double myArea =
        mine.fold(0.0, (double a, TerritoryArea t) => a + t.area);
    // Land you hold in separate places — every run in a new area adds one.
    final int myRegions =
        mine.fold(0, (int a, TerritoryArea t) => a + t.polygons.length);
    final List<TerritoryArea> ranked = <TerritoryArea>[...list]
      ..sort((TerritoryArea a, TerritoryArea b) => b.area.compareTo(a.area));
    final int myIndex =
        myId == null ? -1 : ranked.indexWhere((t) => t.userId == myId);

    // The rival to chase: whoever is one place above you, or the next one down
    // when you lead. None if nobody else holds land.
    final TerritoryArea? rival = myIndex > 0
        ? ranked[myIndex - 1]
        : ranked.where((TerritoryArea t) => t.userId != myId).firstOrNull;

    final DateTime? endsAt = snap?.seasonEndsAt;
    final String? countdown = seasonCountdown(endsAt);
    final String? season = endsAt == null
        ? null
        : countdown == null
            ? 'Season · deciding the prize'
            : 'Season · prize in $countdown';

    final double bottomInset = MediaQuery.paddingOf(context).bottom;

    void open(TerritoryArea t) =>
        _showOwner(context, t, isMine: t.userId == myId);

    return FbScreen(
      safeTop: false,
      safeBottom: false,
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: LiveRunMap(
              territories: list,
              currentUserId: myId,
              padding: EdgeInsets.only(
                top: MediaQuery.paddingOf(context).top + 100,
                bottom: bottomInset + 250,
              ),
              // Tapping a patch of land says who holds it and what they ran to
              // get it — otherwise the map is anonymous colour.
              onTerritoryTap: open,
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                  FbSpace.l, FbSpace.s, FbSpace.l, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: FbSegmented<TerritoryView>(
                          options: const <TerritoryView, String>{
                            TerritoryView.lifetime: 'All time',
                            TerritoryView.week: 'This week',
                          },
                          selected: view,
                          onChanged: (TerritoryView v) => ref
                              .read(territoryViewProvider.notifier)
                              .show(v),
                        ),
                      ),
                      const SizedBox(width: FbSpace.s),
                      FbIconButton(
                        icon: FbIcons.refresh,
                        label: 'Refresh',
                        onPressed: () => ref.invalidate(territoriesProvider),
                      ),
                    ],
                  ),
                  const SizedBox(height: FbSpace.s),
                  const Wrap(
                    spacing: FbSpace.s,
                    children: <Widget>[
                      FbTag('You',
                          style: FbTagStyle.outline, dot: FbColors.accent),
                      FbTag('Rivals',
                          style: FbTagStyle.outline, dot: FbColors.lilac),
                    ],
                  ),
                  if (async.isLoading)
                    const Padding(
                      padding: EdgeInsets.only(top: FbSpace.l),
                      child: Center(
                        child: SizedBox.square(
                            dimension: 22,
                            child: CircularProgressIndicator(strokeWidth: 2)),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Positioned(
            left: FbSpace.m,
            right: FbSpace.m,
            bottom: bottomInset + FbSpace.m,
            child: ConstrainedBox(
              // Leaves the switch reachable with very large text.
              constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.6),
              child: SingleChildScrollView(
                reverse: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (rival != null) ...<Widget>[
                      _RivalCard(area: rival, onTap: () => open(rival)),
                      const SizedBox(height: FbSpace.s),
                    ],
                    FbCard(
                      color: p.sheet,
                      borderColor: p.line,
                      radius: FbRadius.sheet,
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          if (season != null || myIndex >= 0)
                            Row(
                              children: <Widget>[
                                Expanded(child: FbLabel(season ?? 'Season')),
                                if (myIndex >= 0)
                                  FbTag('Rank #${myIndex + 1}'),
                              ],
                            ),
                          const SizedBox(height: FbSpace.m),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: <Widget>[
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      view == TerritoryView.week
                                          ? 'Claimed this week'
                                          : 'Your territory',
                                      style: FbText.body(
                                          size: 13, color: p.muted),
                                    ),
                                    const SizedBox(height: FbSpace.xs),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: Text(_fmtArea(myArea),
                                          style: FbText.stat(48,
                                              color: FbColors.accent)),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: FbSpace.m),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: <Widget>[
                                  const FbLabel('Regions'),
                                  const SizedBox(height: FbSpace.xs),
                                  Text('$myRegions',
                                      style: FbText.stat(24, color: p.text)),
                                ],
                              ),
                            ],
                          ),
                          if (ranked.isNotEmpty)
                            FbListRow(
                              title: 'Who holds this map',
                              divider: false,
                              onTap: () => _showOwners(context, ranked, myId),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  FbTag('${ranked.length}',
                                      style: FbTagStyle.outline),
                                  const SizedBox(width: FbSpace.s),
                                  FbIcon(FbIcons.chevronRight,
                                      size: 18, color: p.muted),
                                ],
                              ),
                            ),
                          const SizedBox(height: FbSpace.s),
                          FbButton(
                            label: 'Run to claim territory',
                            onPressed: () => context.push('/record-run'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RivalCard extends StatelessWidget {
  const _RivalCard({required this.area, required this.onTap});

  final TerritoryArea area;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FbCard(
      onTap: onTap,
      radius: FbRadius.row,
      padding: const EdgeInsets.symmetric(horizontal: FbSpace.m),
      child: FbListRow(
        title: area.userName,
        subtitle: area.rank > 0
            ? '${_fmtArea(area.area)} · #${area.rank}'
            : _fmtArea(area.area),
        divider: false,
        leading: FbAvatar(
            name: area.userName,
            photoUrl: area.photoUrl,
            size: 40,
            color: FbColors.lilac),
        trailing: const FbIcon(FbIcons.arrowRight, size: 18),
      ),
    );
  }
}

/// Everyone holding land on the map, ranked.
void _showOwners(
    BuildContext context, List<TerritoryArea> ranked, String? myId) {
  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (BuildContext ctx) => SafeArea(
      child: ConstrainedBox(
        constraints:
            BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.7),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(
              FbSpace.page, 0, FbSpace.page, FbSpace.l),
          children: <Widget>[
            const FbLabel('Who holds this map'),
            for (final TerritoryArea t in ranked.take(20))
              FbListRow(
                leading: FbAvatar(
                  name: t.userName,
                  photoUrl: t.photoUrl,
                  size: 36,
                  color: t.userId == myId ? FbColors.accent : FbColors.lilac,
                ),
                title: t.userId == myId ? '${t.userName} (you)' : t.userName,
                subtitle: '${t.distanceKm.toStringAsFixed(1)} km · '
                    '${_grouped(t.steps)} steps',
                trailing: Text('#${t.rank}  ${_fmtArea(t.area)}',
                    style: FbText.label(color: ctx.fb.text)),
                onTap: () => _showOwner(ctx, t, isMine: t.userId == myId),
              ),
          ],
        ),
      ),
    ),
  );
}

/// Owner card for a tapped territory: who holds it, their rank, and the running
/// behind it. Everything shown comes from the server so it matches the
/// leaderboard exactly.
void _showOwner(BuildContext context, TerritoryArea t, {required bool isMine}) {
  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (BuildContext ctx) {
      final FbPalette p = ctx.fb;
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
              FbSpace.page, 0, FbSpace.page, FbSpace.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  FbAvatar(
                    name: t.userName,
                    photoUrl: t.photoUrl,
                    size: 52,
                    color: isMine ? FbColors.accent : FbColors.lilac,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(isMine ? '${t.userName} (you)' : t.userName,
                            style: FbText.body(
                                size: 20, weight: FontWeight.w600)),
                        const SizedBox(height: FbSpace.xs),
                        Wrap(
                          spacing: FbSpace.s,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            FbLabel(
                                t.rank > 0 ? 'Rank #${t.rank}' : 'Unranked'),
                            if (t.tag.isNotEmpty)
                              FbTag(t.tag, style: FbTagStyle.outline),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: FbSpace.l),
              Text(_fmtArea(t.area), style: FbText.stat(40, color: p.text)),
              const SizedBox(height: FbSpace.l),
              FbStatGrid(columns: 2, stats: <FbStat>[
                FbStat('Distance', '${t.distanceKm.toStringAsFixed(1)} km'),
                FbStat('Steps', _grouped(t.steps)),
                FbStat('Runs', '${t.runs}'),
                FbStat('Regions', '${t.polygons.length}'),
              ]),
              const SizedBox(height: FbSpace.l),
              Text(
                isMine
                    ? 'Your land stays on the map until a rival runs over it.'
                    : 'Run over this ground to take part of it.',
                style: FbText.body(size: 13, color: p.muted),
              ),
            ],
          ),
        ),
      );
    },
  );
}
