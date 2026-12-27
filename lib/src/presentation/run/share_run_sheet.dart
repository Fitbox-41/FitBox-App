import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'package:intl/intl.dart';

import '../../core/theme/map_style.dart';
import '../../core/util/pace.dart';
import '../../data/models/geo_point.dart';
import '../../data/models/run_activity.dart';
import '../widgets/fb/fb.dart';

enum _CardStyle { map, story, transparent }

/// The share screen. First snapshots the run's route on a real Google map (a
/// live map can't be captured by RepaintBoundary), then lets you choose a card
/// style and share it as an image.
class ShareRunSheet extends StatefulWidget {
  const ShareRunSheet({super.key, required this.run});

  final RunActivity run;

  @override
  State<ShareRunSheet> createState() => _ShareRunSheetState();
}

class _ShareRunSheetState extends State<ShareRunSheet> {
  final GlobalKey _key = GlobalKey();
  _CardStyle _style = _CardStyle.map;
  bool _busy = false;

  Uint8List? _mapBytes;
  late bool _preparing;

  bool get _hasRoute => widget.run.route.length >= 2;

  @override
  void initState() {
    super.initState();
    _preparing = _hasRoute; // snapshot the map first when there's a route
  }

  Future<void> _share() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final RenderRepaintBoundary boundary =
          _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      final ByteData? data =
          await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) return;
      final Directory dir = await getTemporaryDirectory();
      final File file = File(
          '${dir.path}/fitbox_run_${DateTime.now().millisecondsSinceEpoch}.png');
      await file.writeAsBytes(data.buffer.asUint8List());
      await Share.shareXFiles(
        <XFile>[XFile(file.path)],
        text: 'My FitBox run — run, capture, earn. 🏃',
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Couldn't create the share image.")),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FbScreen(
      child: Column(
        children: <Widget>[
          FbHeader(
              onBack: () => Navigator.of(context).pop(), title: 'Share'),
          Expanded(child: _preparing ? _preparingView() : _previewView()),
        ],
      ),
    );
  }

  // Renders a real map of the route off-to-the-side and snapshots it once ready.
  Widget _preparingView() {
    return Stack(
      children: <Widget>[
        // The map must be laid out + visible to load tiles; keep it faint under
        // the overlay while it snapshots.
        Opacity(
          opacity: 0.25,
          child: _SnapshotMap(
            route: widget.run.route,
            onSnapshot: (Uint8List? bytes) {
              if (!mounted) return;
              setState(() {
                _mapBytes = bytes;
                _preparing = false;
              });
            },
          ),
        ),
        const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              SizedBox(
                  width: 26,
                  height: 26,
                  child: CircularProgressIndicator(strokeWidth: 2.6)),
              SizedBox(height: 14),
              Text('Preparing your cards…'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _previewView() {
    final Widget card = RepaintBoundary(
      key: _key,
      // The exported image must not change with the phone's text size.
      child: MediaQuery.withNoTextScaling(
        child: _ShareCard(
            run: widget.run, style: _style, mapBytes: _mapBytes),
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          FbSpace.page, FbSpace.s, FbSpace.page, FbSpace.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: 9 / 13,
                // The checkerboard sits behind the capture boundary, so it
                // shows the clear card is see-through without being exported.
                child: _style == _CardStyle.transparent
                    ? CustomPaint(painter: _CheckerPainter(), child: card)
                    : card,
              ),
            ),
          ),
          const SizedBox(height: FbSpace.l),
          FbSegmented<_CardStyle>(
            options: const <_CardStyle, String>{
              _CardStyle.map: 'Map',
              _CardStyle.story: 'Story',
              _CardStyle.transparent: 'Clear',
            },
            selected: _style,
            activeColor: FbColors.bone,
            onChanged: (_CardStyle v) => setState(() => _style = v),
          ),
          const SizedBox(height: FbSpace.m),
          FbButton(
            label: _busy ? 'Preparing…' : 'Share',
            icon: FbIcons.share,
            loading: _busy,
            onPressed: _busy ? null : _share,
          ),
        ],
      ),
    );
  }
}

/// A live map used only to produce a snapshot image of the route.
class _SnapshotMap extends StatefulWidget {
  const _SnapshotMap({required this.route, required this.onSnapshot});

  final List<GeoPoint> route;
  final ValueChanged<Uint8List?> onSnapshot;

  @override
  State<_SnapshotMap> createState() => _SnapshotMapState();
}

class _SnapshotMapState extends State<_SnapshotMap> {
  GoogleMapController? _controller;
  bool _done = false;

  List<LatLng> get _pts =>
      widget.route.map((GeoPoint g) => LatLng(g.lat, g.lng)).toList();

  LatLngBounds _bounds(List<LatLng> pts) {
    double minLat = pts.first.latitude, maxLat = pts.first.latitude;
    double minLng = pts.first.longitude, maxLng = pts.first.longitude;
    for (final LatLng p in pts) {
      minLat = math.min(minLat, p.latitude);
      maxLat = math.max(maxLat, p.latitude);
      minLng = math.min(minLng, p.longitude);
      maxLng = math.max(maxLng, p.longitude);
    }
    return LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );
  }

  Future<void> _capture() async {
    if (_done) return;
    _done = true;
    try {
      final Uint8List? bytes = await _controller?.takeSnapshot();
      widget.onSnapshot(bytes);
    } catch (_) {
      widget.onSnapshot(null);
    }
  }

  Future<void> _onCreated(GoogleMapController c) async {
    _controller = c;
    final List<LatLng> pts = _pts;
    await Future<void>.delayed(const Duration(milliseconds: 250));
    try {
      await c.animateCamera(CameraUpdate.newLatLngBounds(_bounds(pts), 56));
    } catch (_) {}
    // Give tiles time to load, then snapshot.
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    await _capture();
  }

  @override
  Widget build(BuildContext context) {
    final List<LatLng> pts = _pts;
    // Safety net: if the map never settles, proceed without it.
    Future<void>.delayed(const Duration(seconds: 6), () {
      if (!_done) _capture();
    });
    return GoogleMap(
      initialCameraPosition: CameraPosition(target: pts.first, zoom: 15),
      style: fbMapStyle,
      liteModeEnabled: false,
      myLocationEnabled: false,
      zoomControlsEnabled: false,
      mapToolbarEnabled: false,
      compassEnabled: false,
      onMapCreated: _onCreated,
      polylines: <Polyline>{
        Polyline(
          polylineId: const PolylineId('r'),
          points: pts,
          color: FbColors.accent,
          width: 4,
          startCap: Cap.roundCap,
          endCap: Cap.roundCap,
          jointType: JointType.round,
        ),
      },
    );
  }
}

/// One share-card style, rendered at a fixed aspect for capture.
class _ShareCard extends StatelessWidget {
  const _ShareCard({required this.run, required this.style, this.mapBytes});

  final RunActivity run;
  final _CardStyle style;
  final Uint8List? mapBytes;

  String get _km => run.distanceKm.toStringAsFixed(2);
  String get _time {
    final int s = run.duration.inSeconds;
    return '${s ~/ 60}m ${s % 60}s';
  }

  String get _pace => '${formatPace(run.paceMinPerKm)} /km';
  String get _date => DateFormat('d MMM yyyy').format(run.date);

  Widget _trace() => CustomPaint(
      painter: _RoutePainter(run.route, stroke: 5),
      child: const SizedBox.expand());

  /// The route on the map snapshot, or on its own without one.
  Widget _picture() => mapBytes != null
      ? Image.memory(mapBytes!, fit: BoxFit.cover)
      : ColoredBox(color: FbColors.ink, child: _trace());

  @override
  Widget build(BuildContext context) {
    switch (style) {
      case _CardStyle.map:
        return ClipRRect(
          borderRadius: BorderRadius.circular(FbRadius.media),
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              _picture(),
              Positioned(left: 14, right: 14, bottom: 14, child: _statCard()),
            ],
          ),
        );
      case _CardStyle.story:
        return ClipRRect(
          borderRadius: BorderRadius.circular(FbRadius.media),
          child: ColoredBox(
            color: FbColors.ink,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(FbRadius.row),
                      child: _picture(),
                    ),
                  ),
                  const SizedBox(height: FbSpace.m),
                  FbFitText('${run.title}.',
                      style: FbText.headline(30, color: FbColors.bone)),
                  const SizedBox(height: FbSpace.m),
                  _statCard(),
                ],
              ),
            ),
          ),
        );
      case _CardStyle.transparent:
        return Padding(
          padding: const EdgeInsets.all(FbSpace.page),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(child: _trace()),
              const SizedBox(height: FbSpace.m),
              Text('$_km km',
                  textAlign: TextAlign.center,
                  style: FbText.stat(64, color: FbColors.bone)),
              const SizedBox(height: FbSpace.s),
              Text('$_time · $_pace',
                  textAlign: TextAlign.center,
                  style: FbText.body(
                      size: 18,
                      weight: FontWeight.w600,
                      color: FbColors.bone)),
              const SizedBox(height: FbSpace.m),
              const Center(child: FbWordmark(color: FbColors.bone)),
            ],
          ),
        );
    }
  }

  Widget _statCard() => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: FbColors.accent,
          borderRadius: BorderRadius.circular(FbRadius.row),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Text('fitbox',
                    style: FbText.body(
                        size: 18,
                        weight: FontWeight.w700,
                        color: FbColors.onAccent)),
                const Spacer(),
                Text(_date.toUpperCase(),
                    style: FbText.label(color: FbColors.onAccent)),
              ],
            ),
            const SizedBox(height: FbSpace.s),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text('$_km km',
                  style: FbText.stat(52, color: FbColors.onAccent)),
            ),
            const SizedBox(height: FbSpace.m),
            Row(
              children: <Widget>[
                _stat('Time', _time),
                const SizedBox(width: FbSpace.xl),
                _stat('Pace', _pace),
              ],
            ),
          ],
        ),
      );

  Widget _stat(String label, String value) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(label.toUpperCase(), style: FbText.label(color: FbColors.onAccent)),
          Text(value, style: FbText.stat(18, color: FbColors.onAccent)),
        ],
      );
}

/// Draws the run route, normalized and aspect-correct, as a red line.
class _RoutePainter extends CustomPainter {
  _RoutePainter(this.route, {this.stroke = 5});

  final List<GeoPoint> route;
  final double stroke;
  static const Color color = FbColors.accent;

  @override
  void paint(Canvas canvas, Size size) {
    if (route.length < 2) return;
    final double midLat = route
            .map((GeoPoint g) => g.lat)
            .reduce((double a, double b) => a + b) /
        route.length;
    final double cosLat = math.cos(midLat * math.pi / 180).abs().clamp(0.01, 1);
    final List<Offset> pts =
        route.map((GeoPoint g) => Offset(g.lng * cosLat, -g.lat)).toList();
    double minX = pts.first.dx, maxX = pts.first.dx;
    double minY = pts.first.dy, maxY = pts.first.dy;
    for (final Offset o in pts) {
      minX = math.min(minX, o.dx);
      maxX = math.max(maxX, o.dx);
      minY = math.min(minY, o.dy);
      maxY = math.max(maxY, o.dy);
    }
    final double spanX = math.max(maxX - minX, 1e-9);
    final double spanY = math.max(maxY - minY, 1e-9);
    const double pad = 16;
    final double scale = math.min(
        (size.width - pad * 2) / spanX, (size.height - pad * 2) / spanY);
    final double offX = (size.width - spanX * scale) / 2;
    final double offY = (size.height - spanY * scale) / 2;
    final Path path = Path();
    for (int i = 0; i < pts.length; i++) {
      final double x = offX + (pts[i].dx - minX) * scale;
      final double y = offY + (pts[i].dy - minY) * scale;
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Grey checkerboard shown behind the transparent card in the PREVIEW only, so
/// the see-through nature is obvious (it is not part of the exported image).
class _CheckerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const double c = 22;
    final Paint a = Paint()..color = const Color(0xFF2A2E33);
    final Paint b = Paint()..color = const Color(0xFF20242A);
    for (int y = 0; y * c < size.height; y++) {
      for (int x = 0; x * c < size.width; x++) {
        canvas.drawRect(
          Rect.fromLTWH(x * c, y * c, c, c),
          (x + y).isEven ? a : b,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
