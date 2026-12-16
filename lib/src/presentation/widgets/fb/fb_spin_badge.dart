import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';

/// Text set around a circle with [child] in the middle. When [spin] is true the
/// ring turns once every 20 seconds, unless reduced motion is on.
class FbSpinBadge extends StatefulWidget {
  const FbSpinBadge({
    super.key,
    required this.text,
    required this.child,
    this.size = 200,
    this.spin = true,
    this.color,
    this.background,
  });

  final String text;
  final Widget child;
  final double size;
  final bool spin;
  final Color? color;
  final Color? background;

  @override
  State<FbSpinBadge> createState() => _FbSpinBadgeState();
}

class _FbSpinBadgeState extends State<FbSpinBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: FbMotion.spin);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(FbSpinBadge old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (!widget.spin || context.reduceMotion) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
            color: widget.background, shape: BoxShape.circle),
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            RepaintBoundary(
              child: RotationTransition(
                turns: _c,
                child: CustomPaint(
                  size: Size.square(widget.size),
                  painter: _RingPainter(
                      widget.text, widget.color ?? context.fb.text),
                ),
              ),
            ),
            // Kept inside the text ring.
            SizedBox(
              width: widget.size * 0.66,
              child: FittedBox(fit: BoxFit.scaleDown, child: widget.child),
            ),
          ],
        ),
      );
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.text, this.color);

  final String text;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (text.isEmpty) return;
    // Proportions from the design: 9-unit type in a 100-unit circle.
    final TextStyle style =
        FbText.label(size: size.width * 0.09, color: color);
    final double radius = size.width * 0.42;
    final double step = 2 * math.pi / text.characters.length;
    canvas.translate(size.width / 2, size.height / 2);
    for (final String char in text.characters) {
      final TextPainter p = TextPainter(
        text: TextSpan(text: char, style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      p.paint(canvas, Offset(-p.width / 2, -radius - p.height / 2));
      p.dispose();
      canvas.rotate(step);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.text != text || old.color != color;
}
