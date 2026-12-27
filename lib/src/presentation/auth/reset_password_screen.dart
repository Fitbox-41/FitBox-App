import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../services/api_client.dart';
import '../widgets/fb/fb.dart';
import 'auth_controller.dart';
import 'auth_widgets.dart';

class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

enum _Step { form, done }

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _emailKey = GlobalKey<FormState>();
  final _resetKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _otp = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();

  _Step _step = _Step.form;
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    _otp.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _error(Object e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(messageFromError(e))));
  }

  Future<void> _sendCode() async {
    if (!_emailKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await ref
          .read(authControllerProvider.notifier)
          .requestPasswordReset(_email.text.trim());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('We emailed you a reset code.')),
      );
    } catch (e) {
      _error(e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _reset() async {
    final bool emailOk = _emailKey.currentState!.validate();
    final bool codeOk = _resetKey.currentState!.validate();
    if (!emailOk || !codeOk) return;
    setState(() => _loading = true);
    try {
      await ref.read(authControllerProvider.notifier).confirmPasswordReset(
            email: _email.text.trim(),
            otp: _otp.text.trim(),
            newPassword: _next.text,
          );
      if (mounted) setState(() => _step = _Step.done); // show success + CTA
    } catch (e) {
      _error(e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_step == _Step.done) {
      return AuthFrame(
        eyebrow: 'Account',
        children: <Widget>[
          const FbHeadline('Password\nreset.',
              size: 52,
              body: 'Your password has been updated. '
                  'Sign in with your new password.'),
          const SizedBox(height: FbSpace.xl),
          FbButton(
            style: FbButtonStyle.ink,
            label: 'Back to login',
            onPressed: () => context.go('/login'),
          ),
        ],
      );
    }

    return AuthFrame(
      eyebrow: 'Account',
      children: <Widget>[
        const FbHeadline('Reset\npassword.', size: 52),
        const SizedBox(height: FbSpace.xl),
        _stepTitle('Step 1', 'Get a code'),
        Form(
          key: _emailKey,
          child: FbField(
            label: 'Email',
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            validator: validateEmail,
          ),
        ),
        const SizedBox(height: FbSpace.m),
        FbButton(
          style: FbButtonStyle.ghost,
          label: 'Send code',
          loading: _loading,
          onPressed: _loading ? null : _sendCode,
        ),
        const SizedBox(height: FbSpace.xl),
        _stepTitle('Step 2', 'Choose a new password'),
        Form(
          key: _resetKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              FbField(
                label: '6-digit code',
                controller: _otp,
                keyboardType: TextInputType.number,
                autofillHints: const <String>[AutofillHints.oneTimeCode],
                validator: (String? v) => (v ?? '').trim().length != 6
                    ? 'Enter the 6-digit code'
                    : null,
              ),
              const SizedBox(height: FbSpace.m),
              FbField(
                label: 'New password',
                controller: _next,
                obscure: true,
                validator: (String? v) => (v == null || v.length < 6)
                    ? 'At least 6 characters'
                    : null,
              ),
              const SizedBox(height: FbSpace.m),
              FbField(
                label: 'Confirm new password',
                controller: _confirm,
                obscure: true,
                validator: (String? v) =>
                    v != _next.text ? 'Passwords do not match' : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: FbSpace.xl),
        FbButton(
          style: FbButtonStyle.ink,
          label: 'Reset password',
          onPressed: _loading ? null : _reset,
        ),
      ],
    );
  }

  Widget _stepTitle(String step, String title) => Padding(
        padding: const EdgeInsets.only(bottom: FbSpace.m),
        child: Row(
          children: <Widget>[
            FbTag(step, style: FbTagStyle.outline),
            const SizedBox(width: FbSpace.s),
            Expanded(
              child: Text(title,
                  style: FbText.body(size: 17, weight: FontWeight.w600)),
            ),
          ],
        ),
      );
}
