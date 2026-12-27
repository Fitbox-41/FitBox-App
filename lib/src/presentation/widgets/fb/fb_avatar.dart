import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';

/// Photo if there is one, otherwise the first letter of the name.
class FbAvatar extends StatelessWidget {
  const FbAvatar({
    super.key,
    required this.name,
    this.photoUrl,
    this.size = 44,
    this.color = FbColors.accent,
  });

  final String name;
  final String? photoUrl;
  final double size;

  /// Red for the signed-in user, lilac for everyone else.
  final Color color;

  @override
  Widget build(BuildContext context) {
    final String trimmed = name.trim();
    final Widget letter = Container(
      width: size,
      height: size,
      color: color,
      alignment: Alignment.center,
      child: Text(
        trimmed.isEmpty ? '?' : trimmed.characters.first.toUpperCase(),
        textScaler: TextScaler.noScaling,
        style: FbText.body(
            size: size * 0.42,
            weight: FontWeight.w600,
            color: color == FbColors.accent
                ? FbColors.onAccent
                : FbColors.ink),
      ),
    );
    return ClipOval(
      child: (photoUrl ?? '').isEmpty
          ? letter
          : Image.network(
              photoUrl!,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => letter,
            ),
    );
  }
}
