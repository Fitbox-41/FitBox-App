import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/notifications_repository.dart';
import '../auth/auth_controller.dart';
import '../widgets/common.dart';
import '../widgets/fb/fb.dart';
import '../widgets/guest_gate.dart';

/// The user's real notification history, written server-side whenever an event
/// is pushed — so it's complete even if push is off or the banner was missed.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  bool _markedRead = false;

  /// Opening the screen is what "seeing" them means, so clear the unread state
  /// once the list has actually loaded — but only once per visit.
  void _markReadOnce(int unread) {
    if (_markedRead || unread == 0) return;
    _markedRead = true;
    ref
        .read(notificationsRepositoryProvider)
        .markRead()
        .then((_) => ref.invalidate(notificationsProvider))
        .catchError((_) {/* not fatal — they stay unread and retry next time */});
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(guestModeProvider)) {
      return const FbPage(children: <Widget>[
        GuestGate(
          title: 'Your alerts live here.',
          message: 'Sign in to get alerts about your territory, rivals and '
              'weekly results.',
        ),
      ]);
    }

    final AsyncValue<NotificationsData> async =
        ref.watch(notificationsProvider);

    return FbPage(
      onRefresh: () async => ref.invalidate(notificationsProvider),
      children: <Widget>[
        const FbHeadline('Notifications.', eyebrow: 'Inbox'),
        const SizedBox(height: FbSpace.l),
        ...async.when(
          loading: () => const <Widget>[SkeletonCards(count: 4)],
          error: (Object e, StackTrace _) => <Widget>[
            AsyncRetry(
              message: 'Could not load notifications.',
              onRetry: () => ref.invalidate(notificationsProvider),
            ),
          ],
          data: (NotificationsData d) {
            _markReadOnce(d.unread);
            return <Widget>[
              if (d.items.isEmpty)
                Text(
                    'You\u2019re all caught up. Alerts about your goals, '
                    'territory and rivals will show up here.',
                    style: FbText.body(color: context.fb.muted))
              else
                for (final AppNotification n in d.items) _NoteRow(note: n),
            ];
          },
        ),
      ],
    );
  }
}

class _NoteRow extends StatelessWidget {
  const _NoteRow({required this.note});

  final AppNotification note;

  @override
  Widget build(BuildContext context) {
    final FbPalette p = context.fb;
    final (FbIcons icon, Color color) = switch (note.type) {
      'territory' => (FbIcons.territory, p.lilacText),
      'season' => (FbIcons.trophy, FbColors.accent),
      'challenge' => (FbIcons.flag, p.text),
      'wallet' => (FbIcons.bag, FbColors.accent),
      _ => (FbIcons.bell, p.text),
    };
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration:
            BoxDecoration(border: Border(bottom: BorderSide(color: p.line))),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: p.card,
                shape: BoxShape.circle,
                border: Border.all(color: p.line),
              ),
              child: FbIcon(icon, color: color),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      if (!note.read)
                        Semantics(
                          label: 'Unread',
                          child: Container(
                            width: 8,
                            height: 8,
                            margin:
                                const EdgeInsets.only(top: 7, right: 8),
                            decoration: const BoxDecoration(
                                color: FbColors.accent, shape: BoxShape.circle),
                          ),
                        ),
                      Expanded(
                        child: Text(note.title,
                            style: FbText.body(
                                size: 16, weight: FontWeight.w600)),
                      ),
                      const SizedBox(width: FbSpace.s),
                      FbLabel(note.relativeTime),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(note.body,
                      style: FbText.body(size: 14, color: p.muted)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
