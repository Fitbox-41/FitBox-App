import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/models/wallet.dart';
import '../../data/points_config_repository.dart';
import '../../data/providers.dart';
import '../auth/auth_controller.dart';
import '../widgets/common.dart';
import '../widgets/fb/fb.dart';
import '../widgets/guest_gate.dart';

class WalletScreen extends ConsumerWidget {
  const WalletScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(guestModeProvider)) {
      return const FbPage(children: <Widget>[
        GuestGate(
          title: 'Your wallet.',
          message: 'Sign in to view your points balance, earn rewards for '
              'staying active, and spend them at checkout.',
        ),
      ]);
    }

    final AsyncValue<WalletData> wallet = ref.watch(walletProvider);
    return FbPage(
      onRefresh: () async => ref.refresh(walletProvider.future),
      children: <Widget>[
        const FbHeadline('Earned.'),
        const SizedBox(height: FbSpace.l),
        ...wallet.when(
          loading: () => const <Widget>[
            SkeletonCards(count: 1, height: 220),
            SkeletonCards(count: 4),
          ],
          error: (Object e, _) => <Widget>[
            AsyncRetry(
              message: "Couldn't load your wallet.",
              onRetry: () => ref.invalidate(walletProvider),
            ),
          ],
          data: (WalletData w) => <Widget>[
            _BalanceCard(points: w.balance),
            const SizedBox(height: FbSpace.xl),
            const FbLabel('Recent activity'),
            const SizedBox(height: FbSpace.s),
            const Wrap(
              spacing: FbSpace.s,
              children: <Widget>[
                FbTag('Credit',
                    style: FbTagStyle.outline, dot: FbColors.accent),
                FbTag('Debit',
                    style: FbTagStyle.outline, dot: FbColors.coral),
              ],
            ),
            const SizedBox(height: FbSpace.s),
            if (w.transactions.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: FbSpace.l),
                child: Text(
                    'No transactions yet. Get active to start earning points.',
                    style: FbText.body(color: context.fb.muted)),
              )
            else
              for (final WalletTransaction t in w.transactions) _TxRow(t),
          ],
        ),
        const SizedBox(height: FbSpace.m),
        const _PointsTermsLink(),
      ],
    );
  }
}

class _BalanceCard extends ConsumerWidget {
  const _BalanceCard({required this.points});

  final int points;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PointsConfig? config = ref.watch(pointsConfigProvider).value;
    // Only quote a rupee value the server actually sent: the built-in fallback
    // may be out of date.
    final double? rupees =
        config == null || identical(config, PointsConfig.fallback)
            ? null
            : points * config.pointValueInr;
    return FbCard(
      color: FbColors.accent,
      radius: FbRadius.media,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Expanded(
                  child: FbLabel('Points balance', color: FbColors.onAccent)),
              if (rupees != null)
                FbTag(
                    '= ₹${rupees.toStringAsFixed(rupees == rupees.roundToDouble() ? 0 : 2)}',
                    style: FbTagStyle.ink),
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
                Text(NumberFormat.decimalPattern().format(points),
                    style: FbText.stat(96, color: FbColors.onAccent)),
                const SizedBox(width: FbSpace.s),
                Text('pts', style: FbText.stat(28, color: FbColors.onAccent)),
              ],
            ),
          ),
          const SizedBox(height: FbSpace.l),
          // Both earning routes, in the order a user meets them: every run
          // pays, and the weekly contest pays the best on top.
          Text(
              'Earn points on every run. Claim the most ground to win the week.',
              style: FbText.body(size: 14, color: FbColors.onAccent)),
        ],
      ),
    );
  }
}

class _TxRow extends StatelessWidget {
  const _TxRow(this.tx);

  final WalletTransaction tx;

  @override
  Widget build(BuildContext context) {
    final FbPalette p = context.fb;
    return FbListRow(
      leading: Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: tx.isCredit ? FbColors.accent : FbColors.coral,
          shape: BoxShape.circle,
        ),
        child: FbIcon(tx.isCredit ? FbIcons.arrowDown : FbIcons.arrowUp,
            color: tx.isCredit ? FbColors.onAccent : FbColors.ink),
      ),
      title: tx.description.isEmpty ? 'Transaction' : tx.description,
      subtitle: DateFormat('d MMM, h:mm a').format(tx.date),
      trailing: Text('${tx.isCredit ? '+' : '−'}${tx.amount}',
          style:
              FbText.stat(24, color: tx.isCredit ? p.text : p.danger)),
    );
  }
}

/// Opens the points terms.
///
/// The clauses come from the backend (`GET /api/config/points`), which writes
/// them from the rate and redemption limit an admin configured, so the
/// published numbers never drift from what checkout applies.
class _PointsTermsLink extends ConsumerWidget {
  const _PointsTermsLink();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PointsConfig config =
        ref.watch(pointsConfigProvider).value ?? PointsConfig.fallback;
    // The first line is a fact about the app itself, so it does not wait on
    // the server's wording.
    final String terms = <String>[
      'No purchase or payment is needed to earn points or to take part in the '
          'weekly competition.',
      ...config.terms,
    ].map((String t) => '• $t').join('\n\n');
    return Center(
      child: FbLink(
        'How points work · Terms',
        onTap: () => showDialog<void>(
          context: context,
          builder: (BuildContext ctx) => AlertDialog(
            title: const Text('FitBox Points — Terms'),
            content: SingleChildScrollView(
              child: Text(terms,
                  style: FbText.body(size: 14, color: ctx.fb.muted)),
            ),
            actions: <Widget>[
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Got it')),
            ],
          ),
        ),
      ),
    );
  }
}
