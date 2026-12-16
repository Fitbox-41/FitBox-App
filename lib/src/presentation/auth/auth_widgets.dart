import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../widgets/fb/fb.dart';
import '../widgets/social_buttons.dart';
import 'google_web_button.dart';

/// Back button and eyebrow over a scrolling, width-capped column: the frame
/// shared by the auth screens.
class AuthFrame extends StatelessWidget {
  const AuthFrame({
    super.key,
    required this.eyebrow,
    required this.children,
    this.overlay,
  });

  final String eyebrow;
  final List<Widget> children;
  final Widget? overlay;

  @override
  Widget build(BuildContext context) => FbScreen(
        child: Stack(
          children: <Widget>[
            Column(
              children: <Widget>[
                FbHeader(
                  onBack: () =>
                      context.canPop() ? context.pop() : context.go('/login'),
                  title: eyebrow,
                ),
                Expanded(
                  child: Center(
                    heightFactor: 1,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(FbSpace.page,
                            FbSpace.m, FbSpace.page, FbSpace.xl),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: children,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (overlay != null) Positioned.fill(child: overlay!),
          ],
        ),
      );
}

/// Google (and, away from Android, Apple) buttons above "or with email".
class AuthSocialRow extends StatelessWidget {
  const AuthSocialRow({
    super.key,
    required this.enabled,
    required this.onGoogle,
  });

  final bool enabled;
  final VoidCallback onGoogle;

  @override
  Widget build(BuildContext context) {
    // Apple sign-in isn't built yet, so Android doesn't show a button for it.
    final bool showApple = defaultTargetPlatform != TargetPlatform.android;
    final Widget google = kIsWeb
        ? Center(child: googleSignInWebButton())
        : GoogleButton(
            enabled: enabled, onPressed: onGoogle, compact: showApple);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (showApple)
          Row(
            children: <Widget>[
              Expanded(child: google),
              const SizedBox(width: FbSpace.m),
              Expanded(
                child: AppleButton(
                  enabled: enabled,
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Sign in with Apple is coming soon.')),
                  ),
                ),
              ),
            ],
          )
        else
          google,
        const SizedBox(height: FbSpace.l),
        Row(
          children: <Widget>[
            const Expanded(child: Divider()),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: FbSpace.m),
              child: const FbLabel('or with email'),
            ),
            const Expanded(child: Divider()),
          ],
        ),
      ],
    );
  }
}

/// Six digit boxes backed by one invisible text field, so paste and SMS/email
/// autofill keep working.
class AuthCodeField extends StatelessWidget {
  const AuthCodeField({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final FbPalette p = context.fb;
    return FormField<String>(
      validator: (_) => controller.text.trim().length != 6
          ? 'Enter the 6-digit code'
          : null,
      builder: (FormFieldState<String> field) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            height: 62,
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                ExcludeSemantics(
                  child: ValueListenableBuilder<TextEditingValue>(
                    valueListenable: controller,
                    builder: (_, TextEditingValue value, _) => Row(
                      children: <Widget>[
                        for (int i = 0; i < 6; i++) ...<Widget>[
                          if (i > 0) const SizedBox(width: FbSpace.s),
                          Expanded(
                            child: Container(
                              height: 62,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: p.card,
                                borderRadius:
                                    BorderRadius.circular(FbRadius.field),
                                border: Border.all(
                                  color: field.hasError
                                      ? p.danger
                                      : i == value.text.length
                                          ? p.text
                                          : p.line,
                                  width: i == value.text.length ? 2 : 1,
                                ),
                              ),
                              child: Text(
                                i < value.text.length ? value.text[i] : '',
                                textScaler: TextScaler.noScaling,
                                style: FbText.stat(26, color: p.text),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                Opacity(
                  opacity: 0,
                  alwaysIncludeSemantics: true,
                  child: TextField(
                    controller: controller,
                    keyboardType: TextInputType.number,
                    autofillHints: const <String>[AutofillHints.oneTimeCode],
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(6),
                    ],
                    showCursor: false,
                    onChanged: (_) {
                      if (field.hasError) field.validate();
                    },
                    decoration:
                        const InputDecoration(labelText: '6-digit code'),
                  ),
                ),
              ],
            ),
          ),
          if (field.hasError)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(field.errorText!,
                  style: FbText.body(size: 13, color: p.danger)),
            ),
        ],
      ),
    );
  }
}

String? validateEmail(String? value) {
  final String v = (value ?? '').trim();
  if (v.isEmpty) return 'Enter your email';
  if (!v.contains('@') || !v.contains('.')) return 'Enter a valid email';
  return null;
}
