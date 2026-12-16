import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../services/api_client.dart';
import '../auth/auth_controller.dart';
import '../widgets/fb/fb.dart';

class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await ref.read(authControllerProvider.notifier).changePassword(
            currentPassword: _current.text,
            newPassword: _next.text,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password updated.')),
      );
      context.pop();
    } catch (e) {
      if (!mounted) return;
      final msg = e is Exception && e.toString().startsWith('Exception: ')
          ? e.toString().substring('Exception: '.length)
          : messageFromError(e);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FbPage(
      children: <Widget>[
        const FbHeadline('Password.', eyebrow: 'Security'),
        const SizedBox(height: FbSpace.xl),
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              FbField(
                label: 'Current password',
                controller: _current,
                obscure: true,
                helper: 'Leave blank if you signed in with Google and '
                    'haven\u2019t set one.',
              ),
              const SizedBox(height: FbSpace.m),
              FbField(
                label: 'New password',
                controller: _next,
                obscure: true,
                hint: 'At least 6 characters',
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
          label: 'Save password',
          loading: _loading,
          onPressed: _loading ? null : _submit,
        ),
      ],
    );
  }
}
