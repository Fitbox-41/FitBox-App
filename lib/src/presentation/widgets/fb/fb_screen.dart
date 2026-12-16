import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import 'grain_overlay.dart';

/// The frame every screen sits in: page colour, matching status bar icons and
/// the grain.
class FbScreen extends StatelessWidget {
  const FbScreen({
    super.key,
    required this.child,
    this.safeTop = true,
    this.safeBottom = true,
    this.resizeToAvoidBottomInset = true,
  });

  final Widget child;
  final bool safeTop;
  final bool safeBottom;
  final bool resizeToAvoidBottomInset;

  @override
  Widget build(BuildContext context) {
    final FbPalette p = context.fb;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.overlayStyle(p),
      child: Scaffold(
        backgroundColor: p.bg,
        resizeToAvoidBottomInset: resizeToAvoidBottomInset,
        body: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            SafeArea(top: safeTop, bottom: safeBottom, child: child),
            const GrainOverlay(),
          ],
        ),
      ),
    );
  }
}
