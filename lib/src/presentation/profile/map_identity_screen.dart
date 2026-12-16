import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/map_identity_repository.dart';
import '../../data/territory_repository.dart';
import '../widgets/common.dart';
import '../widgets/fb/fb.dart';

/// Choose the name and tag shown on your territory.
///
/// The owner asked for players to be identifiable on the map by something they
/// choose, not by whatever name the shop account was opened with.
class MapIdentityScreen extends ConsumerStatefulWidget {
  const MapIdentityScreen({super.key});

  @override
  ConsumerState<MapIdentityScreen> createState() => _MapIdentityScreenState();
}

class _MapIdentityScreenState extends ConsumerState<MapIdentityScreen> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _tag = TextEditingController();
  bool _loaded = false;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _tag.dispose();
    super.dispose();
  }

  Future<void> _save(MapIdentity current) async {
    setState(() => _saving = true);
    try {
      await ref.read(mapIdentityRepositoryProvider).save(
            displayName: _name.text.trim(),
            tag: _tag.text.trim(),
          );
      ref.invalidate(mapIdentityProvider);
      // The map caches the denormalised name, so make it refetch rather than
      // showing the old one until the next run.
      ref.invalidate(territoriesProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Saved — this is how you appear on the map.')),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_messageFor(e))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Surface the server's own wording when it rejects something, rather than a
  /// generic failure — it explains exactly which characters are allowed.
  String _messageFor(Object e) {
    if (e is DioException) {
      final Object? data = e.response?.data;
      if (data is Map && data['message'] is String) {
        return data['message'] as String;
      }
    }
    return 'Could not save. Check your connection and try again.';
  }

  @override
  Widget build(BuildContext context) {
    final FbPalette p = context.fb;
    final AsyncValue<MapIdentity> async = ref.watch(mapIdentityProvider);

    return FbPage(
      children: <Widget>[
        const FbHeadline('Map name\n& tag.', eyebrow: 'Profile'),
        const SizedBox(height: FbSpace.xl),
        ...async.when(
          loading: () => const <Widget>[SkeletonCards(count: 3)],
          error: (Object e, _) => <Widget>[
            AsyncRetry(
              message: 'Could not load your profile.',
              onRetry: () => ref.invalidate(mapIdentityProvider),
            ),
          ],
          data: (MapIdentity id) {
            if (!_loaded) {
              _loaded = true;
              _name.text = id.displayName;
              _tag.text = id.tag;
            }
            final String shown = _name.text.trim().isEmpty
                ? id.accountName
                : _name.text.trim();
            return <Widget>[
              const FbLabel('Preview'),
              const SizedBox(height: FbSpace.s),
              _Preview(
                name: _name.text.trim().isEmpty
                    ? id.effectiveName
                    : _name.text.trim(),
                initialFrom: shown,
                tag: _tag.text.trim(),
              ),
              const SizedBox(height: FbSpace.l),
              FbField(
                label: 'Display name',
                controller: _name,
                maxLength: 24,
                hint: id.accountName.isEmpty ? 'Runner' : id.accountName,
                helper: 'Leave empty to use your account name.',
                textInputAction: TextInputAction.next,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: FbSpace.m),
              FbField(
                label: 'Tag (optional)',
                controller: _tag,
                maxLength: 12,
                helper: 'A badge beside your name on the map.',
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: FbSpace.xl),
              FbButton(
                label: 'Save',
                loading: _saving,
                onPressed: _saving ? null : () => _save(id),
              ),
              const SizedBox(height: FbSpace.m),
              Text('This is what other players see on the map.',
                  style: FbText.body(size: 13, color: p.muted)),
            ];
          },
        ),
      ],
    );
  }
}

/// The pill other players will see, on a patch of map.
class _Preview extends StatelessWidget {
  const _Preview({
    required this.name,
    required this.initialFrom,
    required this.tag,
  });

  final String name;
  final String initialFrom;
  final String tag;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minHeight: 150),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(FbSpace.l),
        decoration: BoxDecoration(
          color: FbColors.ink,
          borderRadius: BorderRadius.circular(FbRadius.card),
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(6, 6, 14, 6),
          decoration: const ShapeDecoration(
            color: FbColors.bone,
            shape: StadiumBorder(),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              FbAvatar(
                  name: initialFrom.trim().isEmpty ? 'R' : initialFrom,
                  size: 36),
              const SizedBox(width: FbSpace.s),
              Flexible(
                child: Text(name,
                    overflow: TextOverflow.ellipsis,
                    style: FbText.body(
                        size: 16,
                        weight: FontWeight.w600,
                        color: FbColors.ink)),
              ),
              if (tag.isNotEmpty) ...<Widget>[
                const SizedBox(width: FbSpace.s),
                Flexible(child: FbTag(tag)),
              ],
            ],
          ),
        ),
      );
}
