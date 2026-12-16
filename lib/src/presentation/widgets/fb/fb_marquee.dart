import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';

/// Red ticker that scrolls its items in an endless loop. It holds still when
/// the system asks for reduced motion.
class FbMarquee extends StatefulWidget {
  const FbMarquee({super.key, required this.items});

  final List<String> items;

  @override
  State<FbMarquee> createState() => _FbMarqueeState();
}

class _FbMarqueeState extends State<FbMarquee>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: FbMotion.marquee);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.reduceMotion) {
      _c.stop();
      _c.value = 0;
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
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox.shrink();
    final TextStyle style = FbText.label(size: 12, color: FbColors.onAccent);
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final String run = '${widget.items.join(' · ').toUpperCase()} · ';
    const double gap = 28;

    final TextPainter painter = TextPainter(
      text: TextSpan(text: run, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final double width = painter.width + gap;
    final double height = painter.height + 20;
    painter.dispose();

    return Semantics(
      label: widget.items.join('. '),
      excludeSemantics: true,
      child: RepaintBoundary(
        child: Container(
          height: height < 36 ? 36 : height,
          color: FbColors.accent,
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints box) {
              // Enough copies to stay full while one scrolls off.
              final int copies = (box.maxWidth / width).ceil() + 1;
              return ClipRect(
                child: OverflowBox(
                  alignment: Alignment.centerLeft,
                  maxWidth: double.infinity,
                  child: AnimatedBuilder(
                    animation: _c,
                    builder: (BuildContext context, Widget? child) =>
                        Transform.translate(
                      offset: Offset(-_c.value * width, 0),
                      child: child,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        for (int i = 0; i < copies; i++)
                          SizedBox(
                            width: width,
                            child: Text(run,
                                style: style, maxLines: 1, softWrap: false),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
