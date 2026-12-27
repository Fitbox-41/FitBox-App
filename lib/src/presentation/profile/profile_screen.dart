import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/fitness_stats.dart';
import '../../data/models/app_user.dart';
import '../../data/providers.dart';
import '../auth/auth_controller.dart';
import '../widgets/fb/fb.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FbPalette p = context.fb;
    final AppUser? user = ref.watch(authControllerProvider).user;
    final bool guest = ref.watch(guestModeProvider);
    final FitnessStats stats = ref.watch(fitnessStatsProvider);
    final int? points =
        user == null ? null : ref.watch(walletProvider).value?.balance;
    final String name =
        user?.name.isNotEmpty == true ? user!.name : 'Athlete';

    Widget row(FbIcons icon, String label, String route, {Widget? trailing}) =>
        FbListRow(
          leading: FbIcon(icon, size: 22, color: p.muted),
          title: label,
          trailing: trailing,
          onTap: () => context.push(route),
        );

    return FbScreen(
      safeBottom: false,
      child: Column(
        children: <Widget>[
          FbHeader(
            actions: <Widget>[
              FbIconButton(
                icon: FbIcons.settings,
                label: 'Settings',
                onPressed: () => context.push('/settings'),
              ),
            ],
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(FbSpace.page, FbSpace.m,
                  FbSpace.page,
                  MediaQuery.paddingOf(context).bottom + FbSpace.l),
              children: <Widget>[
                Row(
                  children: <Widget>[
                    FbAvatar(name: name, size: 72),
                    const SizedBox(width: FbSpace.l),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Semantics(
                            header: true,
                            child: FbFitText(name,
                                style: FbText.headline(34, color: p.text)),
                          ),
                          const SizedBox(height: FbSpace.xs),
                          Text(user?.email ?? 'Not signed in',
                              style:
                                  FbText.body(size: 14, color: p.muted)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: FbSpace.page),
                FbCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const FbLabel('Today'),
                      const SizedBox(height: FbSpace.m),
                      FbStatGrid(stats: <FbStat>[
                        FbStat('Km', stats.distanceKm.toStringAsFixed(1)),
                        FbStat('Kcal', '${stats.caloriesKcal}'),
                        FbStat('Active', '${stats.activeMinutes} min'),
                      ]),
                    ],
                  ),
                ),
                const SizedBox(height: FbSpace.s),
                row(FbIcons.trophy, 'Leaderboard', '/leaderboard'),
                row(
                  FbIcons.wallet,
                  'Earned',
                  '/wallet',
                  trailing: points == null
                      ? null
                      : Text('$points pts',
                          style: FbText.label(size: 12, color: FbColors.accent)),
                ),
                row(FbIcons.pin, 'Map name & tag', '/map-identity'),
                if (!guest)
                  row(FbIcons.lock, 'Set / change password',
                      '/change-password'),
                row(FbIcons.settings, 'Settings', '/settings'),
                row(FbIcons.bell, 'Notifications', '/notifications'),
                const SizedBox(height: FbSpace.l),
                if (guest)
                  FbCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Text('You\u2019re browsing as a guest',
                            style: FbText.body(
                                size: 18, weight: FontWeight.w600)),
                        const SizedBox(height: FbSpace.xs),
                        Text(
                            'Sign in to save your runs, earn points and sync '
                            'across your devices.',
                            style: FbText.body(size: 14, color: p.muted)),
                        const SizedBox(height: FbSpace.l),
                        FbButton(
                          label: 'Sign in',
                          onPressed: () => context.push('/signin'),
                        ),
                        Center(
                          child: FbLink('Create an account',
                              onTap: () => context.push('/signup')),
                        ),
                      ],
                    ),
                  )
                else
                  Center(
                    child: FbLink('Log out',
                        color: p.danger,
                        onTap: () => _confirmLogout(context, ref)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will need to log in again to continue.'),
        actions: <Widget>[
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Log out')),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(authControllerProvider.notifier).logout();
    }
  }
}
