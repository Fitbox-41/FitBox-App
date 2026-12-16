import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/tokens.dart';
import 'fb_header.dart';
import 'fb_screen.dart';

/// A pushed screen: back button over a scrolling, width-capped column.
class FbPage extends StatelessWidget {
  const FbPage({
    super.key,
    required this.children,
    this.label,
    this.onRefresh,
  });

  /// Small label beside the back button.
  final String? label;
  final List<Widget> children;
  final RefreshCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    final Widget list = ListView(
      physics: onRefresh == null
          ? null
          : const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
          FbSpace.page, FbSpace.m, FbSpace.page, FbSpace.xl),
      children: children,
    );
    return FbScreen(
      child: Column(
        children: <Widget>[
          FbHeader(
            title: label,
            onBack: () =>
                context.canPop() ? context.pop() : context.go('/home'),
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: onRefresh == null
                    ? list
                    : RefreshIndicator(onRefresh: onRefresh!, child: list),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
