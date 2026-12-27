import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../widgets/external_link.dart';
import '../widgets/fb/fb.dart';
import 'auth_controller.dart';

/// The first screen users see when signed out: the photo, four swipeable
/// pitches, and the ways in.
class AuthLandingScreen extends ConsumerStatefulWidget {
  const AuthLandingScreen({super.key});

  @override
  ConsumerState<AuthLandingScreen> createState() => _AuthLandingScreenState();
}

class _AuthLandingScreenState extends ConsumerState<AuthLandingScreen> {
  static const List<(String, String)> _slides = <(String, String)>[
    ('Move every\nday.', 'Track every run, walk and workout effortlessly.'),
    ('Know your\nprogress.', 'See beautiful insights and performance trends.'),
    (
      'Compete with\nfriends.',
      'Stay motivated through challenges and territory.'
    ),
    ('Become your\nbest.', 'Build consistency and improve every week.'),
  ];

  Timer? _timer;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!mounted || context.reduceMotion) return;
      // Hold still while Sign in or Sign up covers this screen.
      if (ModalRoute.of(context)?.isCurrent == false) return;
      _show(_page + 1);
    });
  }

  void _show(int page) => setState(() => _page = page % _slides.length);

  void _swipe(DragEndDetails d) {
    final double v = d.primaryVelocity ?? 0;
    if (v == 0) return;
    _show(_page + (v < 0 ? 1 : _slides.length - 1));
    _start();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final FbPalette p = context.fb;
    final (String heading, String caption) = _slides[_page];
    return FbScreen(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            children: <Widget>[
              // The grey-and-red logo: the silver one vanishes on a light page.
              FbHeader(
                leading: Semantics(
                  label: 'FitBox Sports',
                  image: true,
                  // The file is square with wide margins, so cover crops them.
                  child: Image.asset('assets/images/logo_on_light.png',
                      width: 140, height: 56, fit: BoxFit.cover),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                      FbSpace.page, FbSpace.s, FbSpace.page, FbSpace.l),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onHorizontalDragEnd: _swipe,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            FbPhoto(
                              'assets/hero/onboard1.png',
                              height: 300,
                              alignment: const Alignment(0, -0.4),
                              overlays: <Widget>[
                                Positioned(
                                  left: 16,
                                  top: 16,
                                  child: FbTag('0${_page + 1} — 04',
                                      style: FbTagStyle.ink),
                                ),
                              ],
                            ),
                            const SizedBox(height: FbSpace.m),
                            Row(
                              children: <Widget>[
                                for (int i = 0;
                                    i < _slides.length;
                                    i++) ...<Widget>[
                                  if (i > 0) const SizedBox(width: 6),
                                  Expanded(
                                    child: Container(
                                      height: 3,
                                      color: i == _page ? p.text : p.line,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: FbSpace.m),
                            FbFitText(heading,
                                style: FbText.headline(54, color: p.text)),
                            const SizedBox(height: FbSpace.m),
                            Text(caption,
                                style:
                                    FbText.body(size: 16, color: p.muted)),
                          ],
                        ),
                      ),
                      const SizedBox(height: FbSpace.m),
                      FbButton(
                        style: FbButtonStyle.ink,
                        label: 'Create account',
                        onPressed: () => context.push('/signup'),
                      ),
                      const SizedBox(height: FbSpace.m),
                      FbButton(
                        style: FbButtonStyle.ghost,
                        label: 'Sign in',
                        onPressed: () => context.push('/signin'),
                      ),
                      const SizedBox(height: FbSpace.s),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          FbLink('Continue as guest', onTap: () {
                            HapticFeedback.selectionClick();
                            ref.read(guestModeProvider.notifier).enter();
                            context.go('/home');
                          }),
                          // Continuing accepts these, so both have to open.
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              _legal(context, 'Terms', AppConfig.termsUrl),
                              const FbLabel('·'),
                              _legal(context, 'Privacy',
                                  AppConfig.privacyPolicyUrl),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _legal(BuildContext context, String label, String url) => Semantics(
        link: true,
        child: InkWell(
          onTap: () => openExternalUrl(context, url),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
                minHeight: FbSize.tap, minWidth: FbSize.tap),
            child: Center(
                widthFactor: 1, heightFactor: 1, child: FbLabel(label)),
          ),
        ),
      );
}
