import 'package:flutter/material.dart';

import 'fb/fb.dart';

/// Shown when an async provider fails, with a retry action.
class AsyncRetry extends StatelessWidget {
  const AsyncRetry({super.key, required this.onRetry, this.message});

  final VoidCallback onRetry;
  final String? message;

  @override
  Widget build(BuildContext context) => FbCard(
        child: Column(
          children: <Widget>[
            Text(
              message ?? 'Something went wrong.',
              textAlign: TextAlign.center,
              style: FbText.body(color: context.fb.muted),
            ),
            const SizedBox(height: FbSpace.s),
            FbLink('Retry', onTap: onRetry),
          ],
        ),
      );
}

/// Still placeholder cards while a list loads.
class SkeletonCards extends StatelessWidget {
  const SkeletonCards({super.key, this.count = 4, this.height = 76});

  final int count;
  final double height;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Loading',
        child: Column(
          children: <Widget>[
            for (int i = 0; i < count; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: FbSpace.m),
                child: SizedBox(
                  height: height,
                  width: double.infinity,
                  child: const FbCard(child: SizedBox.shrink()),
                ),
              ),
          ],
        ),
      );
}
