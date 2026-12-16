import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/theme_mode_controller.dart';
import '../../services/reminder_service.dart';
import '../auth/auth_controller.dart';
import '../widgets/external_link.dart';
import '../widgets/fb/fb.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  String _version = '';

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((PackageInfo info) {
      if (mounted) setState(() => _version = 'v${info.version}');
    }).catchError((_) {/* leave blank rather than show a wrong number */});
  }

  Future<void> _showAbout(BuildContext context) async {
    showAboutDialog(
      context: context,
      applicationName: 'FitBox',
      applicationVersion: _version,
      applicationLegalese: '© ${DateTime.now().year} FitBox Sports, Jalandhar, Punjab, India',
      children: <Widget>[
        const SizedBox(height: 12),
        const Text(
          'Track your runs, claim territory and earn rewards you can spend on '
          'FitBox Sports gym equipment.',
        ),
        const SizedBox(height: 12),
        Text('Support: ${AppConfig.supportEmail}'),
      ],
    );
  }

  /// Two deliberate steps: a dialog that says exactly what goes, and a typed
  /// confirmation. Account deletion is irreversible and sits one tap from
  /// "About", so a single "Are you sure?" is too easy to nod through.
  Future<void> _confirmDelete() async {
    final bool sure = await _askToDelete() ?? false;
    if (!sure || !mounted) return;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    try {
      await ref.read(authControllerProvider.notifier).deleteAccount();
      // The router sends us to the sign-in screen the moment auth state flips;
      // just close the spinner.
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not delete your account. Nothing was removed — '
            'check your connection and try again.',
          ),
        ),
      );
    }
  }

  Future<bool?> _askToDelete() {
    final TextEditingController typed = TextEditingController();
    return showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => StatefulBuilder(
        builder: (BuildContext ctx, void Function(void Function()) setLocal) {
          final bool ready = typed.text.trim().toUpperCase() == 'DELETE';
          return AlertDialog(
            title: const Text('Delete account?'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'This permanently deletes your FitBox account and everything '
                  'in it: your runs, the territory you hold, your points and '
                  'their history, and your notifications.\n\n'
                  'It cannot be undone, and it signs you out of the shop too.',
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: typed,
                  autofocus: true,
                  textCapitalization: TextCapitalization.characters,
                  onChanged: (_) => setLocal(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Type DELETE to confirm',
                  ),
                ),
              ],
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: ready ? () => Navigator.of(ctx).pop(true) : null,
                style: TextButton.styleFrom(foregroundColor: ctx.fb.danger),
                child: const Text('Delete for ever'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final FbPalette p = context.fb;
    final bool signedIn = ref.watch(authControllerProvider).user != null;

    Widget link(String title, VoidCallback onTap, {String? trailing}) =>
        FbListRow(
          title: title,
          onTap: onTap,
          trailing: trailing == null || trailing.isEmpty
              ? null
              : FbLabel(trailing),
        );

    return FbPage(
      children: <Widget>[
        const FbHeadline('Settings.'),
        const SizedBox(height: FbSpace.xl),
        const FbLabel('Appearance'),
        const SizedBox(height: FbSpace.s),
        FbSegmented<ThemeMode>(
          options: const <ThemeMode, String>{
            ThemeMode.system: 'System',
            ThemeMode.light: 'Light',
            ThemeMode.dark: 'Dark',
          },
          selected: ref.watch(themeModeProvider),
          onChanged: (ThemeMode m) =>
              ref.read(themeModeProvider.notifier).set(m),
        ),
        const SizedBox(height: FbSpace.xl),
        const FbLabel('Notifications'),
        _ReminderRow(),
        const SizedBox(height: FbSpace.xl),
        const FbLabel('About'),
        link('Privacy Policy',
            () => openExternalUrl(context, AppConfig.privacyPolicyUrl)),
        link('Terms & Conditions',
            () => openExternalUrl(context, AppConfig.termsUrl)),
        link('About FitBox', () => _showAbout(context), trailing: _version),
        // Deleting the account has to be reachable from inside the app, not
        // only from the website — Google Play requires both routes for any
        // app that lets people sign up.
        if (signedIn) ...<Widget>[
          const SizedBox(height: FbSpace.xl),
          const FbLabel('Account'),
          const SizedBox(height: FbSpace.s),
          Align(
            alignment: Alignment.centerLeft,
            child: FbLink('Delete account',
                color: p.danger, onTap: _confirmDelete),
          ),
          Text(
            'Deleting removes your runs, territory, points and notifications '
            'permanently. Past orders are kept as the shop\u2019s records.',
            style: FbText.body(size: 13, color: p.muted),
          ),
        ],
      ],
    );
  }
}

/// The daily workout reminder: a switch plus the time it fires.
///
/// Reads the stored setting rather than starting from a hardcoded `true`, so
/// what the screen shows is what the phone will actually do.
class _ReminderRow extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ({bool enabled, int hour, int minute})? setting =
        ref.watch(reminderSettingProvider).value;
    final bool on = setting?.enabled ?? false;
    final int hour = setting?.hour ?? 18;
    final int minute = setting?.minute ?? 0;
    final String at =
        '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

    Future<void> apply({bool? enabled, TimeOfDay? time}) async {
      await ref.read(reminderServiceProvider).set(
            enabled: enabled ?? on,
            hour: time?.hour ?? hour,
            minute: time?.minute ?? minute,
          );
      ref.invalidate(reminderSettingProvider);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        FbListRow(
          title: 'Workout reminder',
          subtitle: on ? 'Every day at $at' : 'Off',
          trailing: FbToggle(
            label: 'Workout reminder',
            value: on,
            onChanged: (bool v) {
              HapticFeedback.selectionClick();
              apply(enabled: v);
            },
          ),
        ),
        if (on)
          FbLink('Change time ($at)', onTap: () async {
            final TimeOfDay? picked = await showTimePicker(
              context: context,
              initialTime: TimeOfDay(hour: hour, minute: minute),
            );
            if (picked != null) await apply(time: picked);
          }),
      ],
    );
  }
}
