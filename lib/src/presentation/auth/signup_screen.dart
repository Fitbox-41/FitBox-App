import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../services/api_client.dart';
import '../widgets/fb/fb.dart';
import 'auth_controller.dart';
import 'auth_widgets.dart';

class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

enum _Step { details, verify }

class _SignupScreenState extends ConsumerState<SignupScreen> {
  final _detailsKey = GlobalKey<FormState>();
  final _otpKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _otp = TextEditingController();

  _Step _step = _Step.details;
  bool _loading = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _otp.dispose();
    super.dispose();
  }

  void _showError(Object e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(messageFromError(e))));
  }

  Future<void> _sendCode() async {
    // On a resend the details form is no longer on screen.
    if (!(_detailsKey.currentState?.validate() ?? true)) return;
    setState(() => _loading = true);
    try {
      await ref
          .read(authControllerProvider.notifier)
          .requestSignupOtp(_email.text.trim());
      if (!mounted) return;
      setState(() => _step = _Step.verify);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('We emailed you a 6-digit code.')),
      );
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _google() async {
    setState(() => _loading = true);
    try {
      final bool ok =
          await ref.read(authControllerProvider.notifier).signInWithGoogle();
      if (ok && mounted) context.go('/home');
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createAccount() async {
    if (!_otpKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await ref.read(authControllerProvider.notifier).register(
            name: _name.text.trim(),
            email: _email.text.trim(),
            password: _password.text,
            otp: _otp.text.trim(),
          );
      if (mounted) context.go('/home'); // pushed route — navigate explicitly
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) =>
      _step == _Step.details ? _detailsForm() : _verifyForm();

  Widget _detailsForm() {
    return AuthFrame(
      eyebrow: 'Account',
      children: <Widget>[
        const FbHeadline('Join the\ngame.', size: 52),
        const SizedBox(height: FbSpace.xl),
        AuthSocialRow(enabled: !_loading, onGoogle: _google),
        const SizedBox(height: FbSpace.l),
        Form(
          key: _detailsKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              FbField(
                label: 'Full name',
                controller: _name,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                validator: (String? v) => (v == null || v.trim().isEmpty)
                    ? 'Enter your name'
                    : null,
              ),
              const SizedBox(height: FbSpace.m),
              FbField(
                label: 'Email',
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                validator: validateEmail,
              ),
              const SizedBox(height: FbSpace.m),
              FbField(
                label: 'Password',
                controller: _password,
                obscure: true,
                validator: (String? v) => (v == null || v.length < 6)
                    ? 'At least 6 characters'
                    : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: FbSpace.xl),
        FbButton(
          style: FbButtonStyle.ink,
          label: 'Send verification code',
          loading: _loading,
          onPressed: _loading ? null : _sendCode,
        ),
        const SizedBox(height: FbSpace.s),
        Center(
          child: FbLink('Already have an account? Sign in',
              onTap: _loading ? null : () => context.pop()),
        ),
      ],
    );
  }

  Widget _verifyForm() {
    return AuthFrame(
      eyebrow: 'Verify email',
      children: <Widget>[
        FbHeadline('Check your\ninbox.',
            size: 52,
            body: 'We sent a 6-digit code to ${_email.text.trim()}'),
        const SizedBox(height: FbSpace.xl),
        Form(key: _otpKey, child: AuthCodeField(controller: _otp)),
        const SizedBox(height: FbSpace.xl),
        FbButton(
          style: FbButtonStyle.ink,
          label: 'Create account',
          loading: _loading,
          onPressed: _loading ? null : _createAccount,
        ),
        const SizedBox(height: FbSpace.s),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          children: <Widget>[
            FbLink('Resend code', onTap: _loading ? null : _sendCode),
            FbLink('Change details',
                onTap: _loading
                    ? null
                    : () => setState(() => _step = _Step.details)),
          ],
        ),
      ],
    );
  }
}
