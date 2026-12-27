import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';

class FbCard extends StatelessWidget {
  const FbCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(FbSpace.page),
    this.color,
    this.borderColor,
    this.radius = FbRadius.card,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  /// Defaults to the card surface. A custom colour drops the hairline unless
  /// [borderColor] is given.
  final Color? color;
  final Color? borderColor;
  final double radius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final FbPalette p = context.fb;
    final Widget body = Padding(padding: padding, child: child);
    return Material(
      color: color ?? p.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: BorderSide(color: borderColor ?? color ?? p.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null ? body : InkWell(onTap: onTap, child: body),
    );
  }
}
