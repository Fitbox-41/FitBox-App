import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/models/geo_point.dart';
import 'fb/fb.dart';

/// The shape of a recorded route, drawn in red on a dark tile. A run without
/// a GPS route shows the runner icon instead.
class RouteThumbnail extends StatelessWidget {
  const RouteThumbnail({super.key, required this.route, this.size = 58});

  final List<GeoPoint> route;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: FbColors.ink,
            borderRadius: BorderRadius.circular(FbRadius.field),
            border: Border.all(color: context.fb.line),
          ),
          child: route.length < 2
              ? const Center(
                  child: FbIcon(FbIcons.runner,
                      size: 22, color: FbColors.accent),
                )
              : CustomPaint(painter: _RoutePainter(route)),
        ),
      );
}

class _RoutePainter extends CustomPainter {
  const _RoutePainter(this.route);

  final List<GeoPoint> route;

  @override
  void paint(Canvas canvas, Size size) {
    double minLat = route.first.lat, maxLat = minLat;
    double minLng = route.first.lng, maxLng = minLng;
    for (final GeoPoint p in route) {
      minLat = math.min(minLat, p.lat);
      maxLat = math.max(maxLat, p.lat);
      minLng = math.min(minLng, p.lng);
      maxLng = math.max(maxLng, p.lng);
    }
    // A degree of longitude shrinks away from the equator.
    final double squash = math.cos(minLat * math.pi / 180);
    final double w = (maxLng - minLng) * squash;
    final double h = maxLat - minLat;
    final double span = math.max(w, h);
    if (span <= 0) return;
    const double pad = 10;
    final double scale = (size.width - pad * 2) / span;
    final Offset origin = Offset(
        (size.width - w * scale) / 2, (size.height - h * scale) / 2);
    Offset at(GeoPoint p) =>
        origin +
        Offset((p.lng - minLng) * squash * scale, (maxLat - p.lat) * scale);

    final Offset start = at(route.first);
    final Path path = Path()..moveTo(start.dx, start.dy);
    for (final GeoPoint p in route.skip(1)) {
      final Offset o = at(p);
      path.lineTo(o.dx, o.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = FbColors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_RoutePainter old) => old.route != route;
}
