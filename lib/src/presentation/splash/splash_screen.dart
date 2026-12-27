import 'package:flutter/material.dart';

import '../widgets/fb/fb.dart';

/// Shown briefly on start while the app checks for an existing session.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return FbScreen(
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Center(
            child: FbSpinBadge(
              text: 'RUN · CLAIM · EARN · REPEAT · ',
              color: context.fb.muted,
              child: const FbWordmark(size: 30),
            ),
          ),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 48,
            child: Center(child: FbLabel('Loading your ground')),
          ),
        ],
      ),
    );
  }
}
