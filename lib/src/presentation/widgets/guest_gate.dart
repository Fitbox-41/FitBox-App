import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'fb/fb.dart';

/// Shown in place of account-only content when the user is browsing as a guest.
/// A nudge to sign in — never a dead end.
class GuestGate extends StatelessWidget {
  const GuestGate(
      {super.key, this.icon, required this.title, required this.message});

  /// Unused; removed once every caller has moved to the new design.
  final IconData? icon;

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          FbHeadline(title, body: message),
          const SizedBox(height: FbSpace.xl),
          FbButton(
            label: 'Sign in',
            onPressed: () => context.push('/signin'),
          ),
          const SizedBox(height: FbSpace.s),
          Center(
            child: FbLink('Create an account',
                onTap: () => context.push('/signup')),
          ),
        ],
      );
}
