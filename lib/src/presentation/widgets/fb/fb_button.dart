import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';
import 'fb_icon.dart';

enum FbButtonStyle {
  /// The primary action.
  primary,

  /// Inverse of the page: ink on light screens, bone on dark ones.
  ink,

  /// Outlined.
  ghost,
}

/// Pill button, at least 58 high, with a 44 circle holding an arrow.
class FbButton extends StatelessWidget {
  const FbButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.style = FbButtonStyle.primary,
    this.icon = FbIcons.arrowRight,
    this.loading = false,
  });

  final String label;

  /// Null disables the button.
  final VoidCallback? onPressed;
  final FbButtonStyle style;
  final FbIcons icon;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final FbPalette p = context.fb;
    final (Color bg, Color fg, Color circle, Color arrow) = switch (style) {
      FbButtonStyle.primary => (FbColors.accent, FbColors.onAccent, FbColors.ink, FbColors.bone),
      FbButtonStyle.ink => (p.text, p.bg, FbColors.accent, FbColors.onAccent),
      FbButtonStyle.ghost => (p.bg, p.text, p.card, p.text),
    };
    final bool enabled = onPressed != null && !loading;

    return Semantics(
      button: true,
      enabled: enabled,
      child: Opacity(
        opacity: onPressed == null ? 0.5 : 1,
        child: Material(
          color: bg,
          shape: StadiumBorder(
            side: BorderSide(
                color: style == FbButtonStyle.ghost ? p.line : bg),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? onPressed : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: FbSize.button),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 6, 6, 6),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        label,
                        style: FbText.body(
                            size: 17, weight: FontWeight.w600, color: fg),
                      ),
                    ),
                    const SizedBox(width: FbSpace.m),
                    Container(
                      width: FbSize.buttonCircle,
                      height: FbSize.buttonCircle,
                      alignment: Alignment.center,
                      decoration:
                          BoxDecoration(color: circle, shape: BoxShape.circle),
                      child: loading
                          ? SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: arrow),
                            )
                          : FbIcon(icon, color: arrow),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Round button for headers and map overlays. Drawn at 44, touched at 48.
class FbIconButton extends StatelessWidget {
  const FbIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.color,
    this.background,
    this.size = FbSize.iconButton,
  });

  final FbIcons icon;

  /// Read out by screen readers.
  final String label;
  final VoidCallback? onPressed;
  final Color? color;
  final Color? background;
  final double size;

  @override
  Widget build(BuildContext context) {
    final FbPalette p = context.fb;
    final double touch = size < FbSize.tap ? FbSize.tap : size;
    return Semantics(
      button: true,
      label: label,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: InkResponse(
          onTap: onPressed,
          radius: touch / 2,
          child: SizedBox.square(
            dimension: touch,
            child: Center(
              child: Container(
                width: size,
                height: size,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: background ?? p.card,
                  shape: BoxShape.circle,
                  border: Border.all(color: background ?? p.line),
                ),
                child: FbIcon(icon, color: color ?? p.text, size: size * 0.43),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Underlined text link with a full-size touch target.
class FbLink extends StatelessWidget {
  const FbLink(this.label, {super.key, required this.onTap, this.color});

  final String label;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final Color c = color ?? context.fb.text;
    return Semantics(
      link: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
              minHeight: FbSize.tap, minWidth: FbSize.tap),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              label,
              style: FbText.body(weight: FontWeight.w500, color: c).copyWith(
                decoration: TextDecoration.underline,
                decorationColor: c.withValues(alpha: 0.35),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
