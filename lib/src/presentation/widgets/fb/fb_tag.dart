import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';

/// Upper-case mono label.
class FbLabel extends StatelessWidget {
  const FbLabel(this.text, {super.key, this.color, this.size = 11});

  final String text;

  /// Defaults to the muted text colour.
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) => Text(
        text.toUpperCase(),
        style: FbText.label(size: size, color: color ?? context.fb.muted),
      );
}

enum FbTagStyle { accent, lilac, ink, outline }

/// Small pill, at least 24 high.
class FbTag extends StatelessWidget {
  const FbTag(this.text, {super.key, this.style = FbTagStyle.accent, this.dot});

  final String text;
  final FbTagStyle style;

  /// Colour of an optional leading dot.
  final Color? dot;

  @override
  Widget build(BuildContext context) {
    final FbPalette p = context.fb;
    final (Color bg, Color fg, Color border) = switch (style) {
      FbTagStyle.accent => (FbColors.accent, FbColors.onAccent, FbColors.accent),
      FbTagStyle.lilac => (FbColors.lilac, FbColors.ink, FbColors.lilac),
      FbTagStyle.ink => (FbColors.ink, FbColors.bone, FbColors.ink),
      FbTagStyle.outline => (p.card, p.text, p.line),
    };
    return Container(
      constraints: const BoxConstraints(minHeight: FbSize.tag),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(FbSize.tag / 2),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (dot != null) ...<Widget>[
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(text.toUpperCase(),
                overflow: TextOverflow.ellipsis,
                style: FbText.label(color: fg)),
          ),
        ],
      ),
    );
  }
}
