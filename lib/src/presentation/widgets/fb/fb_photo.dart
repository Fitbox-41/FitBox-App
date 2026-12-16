import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';

/// A rounded black-and-white photo with optional [Positioned] overlays.
class FbPhoto extends StatelessWidget {
  const FbPhoto(
    this.asset, {
    super.key,
    required this.height,
    this.overlays = const <Widget>[],
    this.alignment = Alignment.center,
  });

  final String asset;
  final double height;
  final List<Widget> overlays;
  final Alignment alignment;

  static const ColorFilter _greyscale = ColorFilter.matrix(<double>[
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0,
    0.2126, 0.7152, 0.0722, 0, 0,
    0, 0, 0, 1, 0,
  ]);

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(FbRadius.media),
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              ColorFiltered(
                colorFilter: _greyscale,
                child: Image.asset(asset,
                    fit: BoxFit.cover,
                    alignment: alignment,
                    cacheWidth: 1080),
              ),
              ...overlays,
            ],
          ),
        ),
      );
}
