import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/theme/theme_mode_controller.dart';
import '../widgets/fb/fb.dart';
import 'onboarding_controller.dart';

/// First-run flow: three swipeable steps (welcome, look, permissions).
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _controller = PageController();
  int _page = 0;
  bool _requesting = false;

  static const int _lastPage = 2;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await ref.read(onboardingSeenProvider.notifier).markSeen();
    if (mounted) context.go('/login');
  }

  void _next() {
    HapticFeedback.selectionClick();
    if (_page < _lastPage) {
      _controller.nextPage(
          duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
    }
  }

  void _back() {
    HapticFeedback.selectionClick();
    _controller.previousPage(
        duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
  }

  Future<void> _requestPermissionsAndFinish() async {
    HapticFeedback.mediumImpact();
    setState(() => _requesting = true);
    try {
      await <Permission>[
        Permission.activityRecognition,
        Permission.locationWhenInUse,
        Permission.notification,
      ].request();
    } catch (_) {
      /* never block onboarding on a permission hiccup */
    } finally {
      if (mounted) setState(() => _requesting = false);
      await _finish();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isLast = _page == _lastPage;
    return FbScreen(
      child: Column(
        children: <Widget>[
          FbHeader(
            onBack: _page > 0 ? _back : null,
            actions: <Widget>[
              FbLabel('0${_page + 1} / 03'),
              const SizedBox(width: FbSpace.s),
              FbLink('Skip', onTap: _finish),
            ],
          ),
          Expanded(
            child: PageView(
              controller: _controller,
              onPageChanged: (int i) => setState(() => _page = i),
              children: const <Widget>[
                _WelcomePage(),
                _ThemePage(),
                _PermissionsPage(),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
                FbSpace.page, FbSpace.s, FbSpace.page, 28),
            child: FbButton(
              style: FbButtonStyle.ink,
              label: switch (_page) {
                0 => 'Get started',
                1 => 'Continue',
                _ => 'Allow and continue',
              },
              loading: _requesting,
              onPressed: _requesting
                  ? null
                  : (isLast ? _requestPermissionsAndFinish : _next),
            ),
          ),
        ],
      ),
    );
  }
}

const EdgeInsets _pagePadding =
    EdgeInsets.fromLTRB(FbSpace.page, FbSpace.s, FbSpace.page, FbSpace.s);

/// Step 1: the photo and the pitch.
class _WelcomePage extends StatelessWidget {
  const _WelcomePage();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: _pagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const FbPhoto(
            'assets/hero/onboard1.png',
            height: 340,
            overlays: <Widget>[
              Positioned(
                right: 14,
                bottom: 14,
                child: ExcludeSemantics(
                  child: FbSpinBadge(
                    text: 'RUN · CLAIM · EARN · REPEAT · ',
                    size: 104,
                    spin: false,
                    color: FbColors.ink,
                    background: FbColors.lime,
                    child: FbIcon(FbIcons.arrowRight,
                        size: 26, color: FbColors.ink),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: FbSpace.l),
          FbFitText('Run the city.\nKeep what\nyou claim.',
              style: FbText.headline(46, color: context.fb.text)),
          const SizedBox(height: FbSpace.l),
          Text(
            'Run, capture your city and earn rewards. '
            'Your fitness, turned into a game.',
            style: FbText.body(size: 16, color: context.fb.muted),
          ),
        ],
      ),
    );
  }
}

/// Step 2: theme preference, applied as the user taps.
class _ThemePage extends ConsumerWidget {
  const _ThemePage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeMode mode = ref.watch(themeModeProvider);

    void pick(ThemeMode m) {
      HapticFeedback.selectionClick();
      ref.read(themeModeProvider.notifier).set(m);
    }

    return SingleChildScrollView(
      padding: _pagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const FbHeadline(
            'How should\nFitBox look?',
            body: 'Pick a look. You can change it anytime in Settings.',
          ),
          const SizedBox(height: FbSpace.xl),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  child: _ThemeCard(
                    label: 'Dark',
                    icon: FbIcons.moon,
                    palette: FbPalette.dark,
                    selected: mode == ThemeMode.dark,
                    onTap: () => pick(ThemeMode.dark),
                  ),
                ),
                const SizedBox(width: FbSpace.m),
                Expanded(
                  child: _ThemeCard(
                    label: 'Light',
                    icon: FbIcons.sun,
                    palette: FbPalette.light,
                    selected: mode == ThemeMode.light,
                    onTap: () => pick(ThemeMode.light),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: FbSpace.m),
          FbCard(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
            child: FbListRow(
              title: 'Follow system',
              subtitle: 'Match your phone\u2019s setting',
              divider: false,
              trailing: FbToggle(
                label: 'Follow system',
                value: mode == ThemeMode.system,
                // Turning it off keeps whatever the phone is showing now.
                onChanged: (bool on) => pick(on
                    ? ThemeMode.system
                    : MediaQuery.platformBrightnessOf(context) ==
                            Brightness.dark
                        ? ThemeMode.dark
                        : ThemeMode.light),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A miniature of one of the two looks, drawn in that look's own colours.
class _ThemeCard extends StatelessWidget {
  const _ThemeCard({
    required this.label,
    required this.icon,
    required this.palette,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final FbIcons icon;
  final FbPalette palette;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color background = palette.isDark ? palette.bg : palette.card;

    Widget bar(double width, Color color) => FractionallySizedBox(
          widthFactor: width,
          alignment: Alignment.centerLeft,
          child: Container(
            height: 8,
            margin: const EdgeInsets.only(bottom: 7),
            decoration: BoxDecoration(
                color: color, borderRadius: BorderRadius.circular(4)),
          ),
        );

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(FbRadius.card),
          side: BorderSide(
            color: selected ? context.fb.text : context.fb.line,
            width: selected ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 230),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: FbSize.tag),
                    child: Row(
                      children: <Widget>[
                        FbIcon(icon, size: 22, color: palette.text),
                        const Spacer(),
                        if (selected)
                          const Flexible(flex: 4, child: FbTag('✓ Picked')),
                      ],
                    ),
                  ),
                  const SizedBox(height: FbSpace.xl),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      bar(0.7, palette.isDark ? FbColors.lime : palette.text),
                      bar(0.9, palette.text.withValues(alpha: 0.25)),
                      bar(0.55, palette.text.withValues(alpha: 0.25)),
                      const SizedBox(height: FbSpace.xs),
                      Text(label,
                          style: FbText.body(
                              size: 20,
                              weight: FontWeight.w600,
                              color: palette.text)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Step 3: what each permission is for, shown before the system prompts.
class _PermissionsPage extends StatelessWidget {
  const _PermissionsPage();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: _pagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const FbHeadline(
            'Three quick\npermissions.',
            body: 'They keep your runs tracked. You\u2019re always in control.',
          ),
          const SizedBox(height: FbSpace.xl),
          Divider(height: 1, color: context.fb.line),
          const _PermRow(
            number: '01',
            icon: FbIcons.runner,
            title: 'Motion and fitness',
            body: 'Count steps, distance and pace during a run.',
          ),
          const _PermRow(
            number: '02',
            icon: FbIcons.bell,
            title: 'Notifications',
            body: 'Live run updates and reward alerts.',
          ),
          const _PermRow(
            number: '03',
            icon: FbIcons.pin,
            title: 'Location',
            body: 'Your precise location maps your route and captures '
                'ground while a run is on, even with the screen off or the '
                'app in the background. Other players see the ground you '
                'capture.',
          ),
        ],
      ),
    );
  }
}

class _PermRow extends StatelessWidget {
  const _PermRow({
    required this.number,
    required this.icon,
    required this.title,
    required this.body,
  });

  final String number;
  final FbIcons icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final FbPalette p = context.fb;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: FbSpace.l),
      decoration:
          BoxDecoration(border: Border(bottom: BorderSide(color: p.line))),
      child: Row(
        children: <Widget>[
          FbLabel(number),
          const SizedBox(width: 14),
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: p.card,
              shape: BoxShape.circle,
              border: Border.all(color: p.line),
            ),
            child: FbIcon(icon, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title,
                    style: FbText.body(size: 17, weight: FontWeight.w600)),
                Text(body, style: FbText.body(size: 14, color: p.muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
