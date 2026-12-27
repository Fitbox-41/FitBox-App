import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';
import 'fb_icon.dart';

/// A tappable row: optional leading widget, title, optional subtitle and
/// trailing widget. A chevron is shown when the row is tappable and has no
/// trailing widget of its own.
class FbListRow extends StatelessWidget {
  const FbListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.divider = true,
    this.titleColor,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool divider;
  final Color? titleColor;

  @override
  Widget build(BuildContext context) {
    final FbPalette p = context.fb;
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(vertical: FbSpace.s),
        decoration: divider
            ? BoxDecoration(
                border: Border(bottom: BorderSide(color: p.line)))
            : null,
        child: Row(
          children: <Widget>[
            if (leading != null) ...<Widget>[
              leading!,
              const SizedBox(width: 14),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(title,
                      style: FbText.body(
                          size: 16,
                          weight: FontWeight.w600,
                          color: titleColor ?? p.text)),
                  if (subtitle != null)
                    Text(subtitle!,
                        style: FbText.body(size: 13, color: p.muted)),
                ],
              ),
            ),
            if (trailing != null) ...<Widget>[
              const SizedBox(width: FbSpace.m),
              trailing!,
            ] else if (onTap != null)
              FbIcon(FbIcons.chevronRight, size: 18, color: p.muted),
          ],
        ),
      ),
    );
  }
}
