import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../services/api_client.dart';
import '../widgets/fb/fb.dart';
import 'auth_controller.dart';
import 'auth_widgets.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await ref.read(authControllerProvider.notifier).login(
            email: _email.text.trim(),
            password: _password.text,
          );
      // Go straight home — this screen was pushed, so the redirect alone can
      // leave the pushed route on top until a manual back.
      if (mounted) context.go('/home');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(messageFromError(e))),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _google() async {
    setState(() => _loading = true);
    try {
      final bool ok =
          await ref.read(authControllerProvider.notifier).signInWithGoogle();
      if (ok && mounted) context.go('/home'); // cancel → stay here
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(messageFromError(e))),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool signingIn = ref.watch(googleSigningInProvider);
    return AuthFrame(
      eyebrow: 'Account',
      overlay: signingIn
          ? ColoredBox(
              color: context.fb.bg.withValues(alpha: 0.7),
              child: const Center(child: CircularProgressIndicator()),
            )
          : null,
      children: <Widget>[
        const FbHeadline('Welcome\nback.',
            size: 52, body: 'Log in to continue your streak.'),
        const SizedBox(height: FbSpace.xl),
        AuthSocialRow(enabled: !_loading, onGoogle: _google),
        const SizedBox(height: FbSpace.l),
        Form(
          key: _formKey,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                FbField(
                  label: 'Email',
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const <String>[AutofillHints.email],
                  validator: validateEmail,
                ),
                const SizedBox(height: FbSpace.m),
                FbField(
                  label: 'Password',
                  controller: _password,
                  obscure: true,
                  textInputAction: TextInputAction.done,
                  autofillHints: const <String>[AutofillHints.password],
                  onSubmitted: (_) => _submit(),
                  validator: (String? v) => (v == null || v.isEmpty)
                      ? 'Enter your password'
                      : null,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: FbSpace.xl),
        FbButton(
          style: FbButtonStyle.ink,
          label: 'Log in',
          loading: _loading,
          onPressed: _loading ? null : _submit,
        ),
        const SizedBox(height: FbSpace.s),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          children: <Widget>[
            FbLink('Forgot password?',
                onTap: _loading ? null : () => context.push('/reset')),
            FbLink('Sign up',
                onTap: _loading ? null : () => context.push('/signup')),
          ],
        ),
      ],
    );
  }
}
