import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'fb/fb.dart';

/// Google sign-in pill with the real multi-colour "G". (Web uses the official
/// rendered GIS button instead.)
class GoogleButton extends StatelessWidget {
  const GoogleButton({
    super.key,
    required this.onPressed,
    this.enabled = true,
    this.compact = false,
  });

  final VoidCallback onPressed;
  final bool enabled;

  /// Just "Google", for when it shares the row with another button.
  final bool compact;

  @override
  Widget build(BuildContext context) => _SocialPill(
        onPressed: enabled ? onPressed : null,
        icon:
            SvgPicture.asset('assets/icons/google_g.svg', width: 20, height: 20),
        label: compact ? 'Google' : 'Continue with Google',
      );
}

class AppleButton extends StatelessWidget {
  const AppleButton({super.key, required this.onPressed, this.enabled = true});

  final VoidCallback onPressed;
  final bool enabled;

  @override
  Widget build(BuildContext context) => _SocialPill(
        onPressed: enabled ? onPressed : null,
        icon: SvgPicture.asset(
          'assets/icons/apple_logo.svg',
          width: 18,
          height: 18,
          colorFilter: ColorFilter.mode(context.fb.text, BlendMode.srcIn),
        ),
        label: 'Apple',
      );
}

class _SocialPill extends StatelessWidget {
  const _SocialPill({
    required this.onPressed,
    required this.icon,
    required this.label,
  });

  final VoidCallback? onPressed;
  final Widget icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final FbPalette p = context.fb;
    return Material(
      color: p.card,
      shape: StadiumBorder(side: BorderSide(color: p.line)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                onPressed!();
              },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: FbSpace.m),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                icon,
                const SizedBox(width: 10),
                Flexible(
                  child: Text(label,
                      style: FbText.body(
                          weight: FontWeight.w600, color: p.text)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
