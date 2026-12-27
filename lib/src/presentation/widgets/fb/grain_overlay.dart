import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';

/// Film grain over a whole screen: a small noise tile repeated at low opacity.
/// It never takes touches and repaints on its own layer.
class GrainOverlay extends StatelessWidget {
  const GrainOverlay({super.key});

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: RepaintBoundary(
          child: DecoratedBox(
            decoration: BoxDecoration(
              image: DecorationImage(
                image: const AssetImage('assets/textures/grain.png'),
                repeat: ImageRepeat.repeat,
                // Applied while drawing, which avoids an offscreen layer.
                opacity: context.fb.grainOpacity,
              ),
            ),
            child: const SizedBox.expand(),
          ),
        ),
      );
}
