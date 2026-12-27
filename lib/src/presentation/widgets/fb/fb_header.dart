import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';
import 'fb_button.dart';
import 'fb_icon.dart';
import 'fb_tag.dart';

/// The red dot and "fitbox".
class FbWordmark extends StatelessWidget {
  const FbWordmark({super.key, this.size = 22, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'FitBox',
        excludeSemantics: true,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: size * 0.95,
              height: size * 0.95,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                  color: FbColors.accent, shape: BoxShape.circle),
              child: Container(
                width: size * 0.36,
                height: size * 0.36,
                decoration: const BoxDecoration(
                    color: FbColors.ink, shape: BoxShape.circle),
              ),
            ),
            SizedBox(width: size * 0.32),
            Text(
              'fitbox',
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontFamily: FbText.sans,
                fontSize: size,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.06 * size,
                color: color ?? context.fb.text,
              ),
            ),
          ],
        ),
      );
}

/// The 64-high top row: a back button (or the wordmark) and trailing actions.
class FbHeader extends StatelessWidget {
  const FbHeader({
    super.key,
    this.onBack,
    this.title,
    this.leading,
    this.actions = const <Widget>[],
  });

  /// Shows a back button when set; the wordmark otherwise.
  final VoidCallback? onBack;

  /// Small label beside the back button.
  final String? title;
  final List<Widget> actions;

  /// Replaces the wordmark when there is no back button.
  final Widget? leading;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(minHeight: FbSize.header - FbSpace.s),
          child: Row(
            children: <Widget>[
              if (onBack != null)
                FbIconButton(
                    icon: FbIcons.arrowLeft, label: 'Back', onPressed: onBack)
              else
                leading ??
                    const Padding(
                      padding: EdgeInsets.only(left: 2),
                      child: FbWordmark(),
                    ),
              const SizedBox(width: FbSpace.s),
              Expanded(
                child: title == null
                    ? const SizedBox.shrink()
                    : FbLabel(title!),
              ),
              ...actions,
            ],
          ),
        ),
      );
}

/// Screen headline with an optional mono eyebrow above and body text below.
class FbHeadline extends StatelessWidget {
  const FbHeadline(
    this.text, {
    super.key,
    this.eyebrow,
    this.body,
    this.size = 46,
  });

  final String text;
  final String? eyebrow;
  final String? body;
  final double size;

  @override
  Widget build(BuildContext context) {
    final FbPalette p = context.fb;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (eyebrow != null) ...<Widget>[
          FbLabel(eyebrow!),
          const SizedBox(height: 6),
        ],
        Semantics(
          header: true,
          child: FbFitText(text, style: FbText.headline(size, color: p.text)),
        ),
        if (body != null) ...<Widget>[
          const SizedBox(height: FbSpace.m),
          Text(body!, style: FbText.body(size: 16, color: p.muted)),
        ],
      ],
    );
  }
}

/// Display text that shrinks, rather than breaking a word in two, when large
/// text settings or a narrow screen leave no room for its longest word.
class FbFitText extends StatelessWidget {
  const FbFitText(this.text, {super.key, required this.style, this.textAlign});

  final String text;
  final TextStyle style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (BuildContext context, BoxConstraints box) {
          final TextScaler scaler = MediaQuery.textScalerOf(context);
          final TextPainter painter = TextPainter(
            text: TextSpan(
              text: text.split(RegExp(r'\s+')).join('\n'),
              style: DefaultTextStyle.of(context).style.merge(style),
            ),
            textDirection: Directionality.of(context),
            textScaler: scaler,
          )..layout();
          final double widest = painter.width;
          painter.dispose();
          final double fit =
              widest > box.maxWidth ? box.maxWidth / widest : 1;
          return Text(
            text,
            textAlign: textAlign,
            style: style,
            textScaler: fit < 1
                ? TextScaler.linear(
                    scaler.scale(style.fontSize!) / style.fontSize! * fit * 0.98)
                : scaler,
          );
        },
      );
}
