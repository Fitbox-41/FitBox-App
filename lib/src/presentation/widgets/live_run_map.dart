import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../core/theme/map_style.dart';
import '../../core/theme/tokens.dart';
import '../../data/models/geo_point.dart';
import '../../data/models/territory.dart';

/// The app's Google Map surface: always the dark style, the run route in red,
/// the user's location, and either follows the runner live or fits the whole
/// route. Single map widget so a later swap (e.g. Mapbox) is one file.
class LiveRunMap extends StatefulWidget {
  const LiveRunMap({
    super.key,
    this.route = const <GeoPoint>[],
    this.follow = false,
    this.interactive = true,
    this.showMyLocation = true,
    this.territories = const <TerritoryArea>[],
    this.currentUserId,
    this.onTerritoryTap,
    this.padding = EdgeInsets.zero,
  });

  final List<GeoPoint> route;
  final bool follow;
  final bool interactive;
  final bool showMyLocation;

  /// Keeps Google's logo and controls clear of anything floating on the map.
  final EdgeInsets padding;

  /// Shared territories to draw as filled polygons (yours red, others lilac).
  final List<TerritoryArea> territories;
  final String? currentUserId;

  /// Called when a territory is tapped, so the caller can show who owns it.
  final void Function(TerritoryArea)? onTerritoryTap;

  @override
  State<LiveRunMap> createState() => _LiveRunMapState();
}

class _LiveRunMapState extends State<LiveRunMap>
    with WidgetsBindingObserver {
  GoogleMapController? _controller;
  bool _myLocation = false; // true once location permission is granted
  bool _followZoomed = false; // zoomed to street level on the first fix
  static const double _runZoom = 17; // street-level zoom for an active run
  static const double _homeZoom = 16.5; // where "my area" reads well
  static const LatLng _fallback = LatLng(20.5937, 78.9629); // India

  /// The last place this device saw itself, kept for the life of the process.
  ///
  /// Opening the map used to start over India at zoom 4 and then fly to the
  /// user once a fix arrived — a visible swoop every time, and where it stayed
  /// if the fix never came. Seeding the first frame from the previous fix means
  /// the map opens already looking at the right place.
  static LatLng? _lastKnown;

  List<LatLng> get _points =>
      widget.route.map((GeoPoint g) => LatLng(g.lat, g.lng)).toList();

  List<LatLng> _toLatLng(List<GeoPoint> r) =>
      r.map((GeoPoint g) => LatLng(g.lat, g.lng)).toList();

  Set<Polygon> _buildTerritories() {
    final Set<Polygon> out = <Polygon>{};
    for (final TerritoryArea t in widget.territories) {
      final bool mine = t.userId == widget.currentUserId;
      final Color base = mine ? FbColors.accent : FbColors.lilac;
      for (int i = 0; i < t.polygons.length; i++) {
        final TerritoryPolygon p = t.polygons[i];
        if (p.outer.length < 3) continue;
        out.add(Polygon(
          polygonId: PolygonId('${t.userId}_$i'),
          points: _toLatLng(p.outer),
          holes: p.holes.map(_toLatLng).toList(),
          fillColor: base.withValues(alpha: mine ? 0.28 : 0.20),
          strokeColor: base,
          strokeWidth: 2,
          consumeTapEvents: widget.onTerritoryTap != null,
          onTap: widget.onTerritoryTap == null
              ? null
              : () => widget.onTerritoryTap!(t),
        ));
      }
    }
    return out;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.showMyLocation) _ensureLocation();
  }

  /// Picks up permission granted elsewhere (a prompt or the settings screen).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        widget.showMyLocation &&
        !_myLocation) {
      _ensureLocation();
    }
  }

  /// Shows the user's dot and centres on them if location is already allowed.
  /// Never prompts: onboarding and the record screen explain before asking.
  Future<void> _ensureLocation() async {
    try {
      final LocationPermission p = await Geolocator.checkPermission();
      final bool granted = p == LocationPermission.always ||
          p == LocationPermission.whileInUse;
      if (!granted || !mounted) return;
      setState(() => _myLocation = true);
      await _centerOnUser();
    } catch (_) {/* location unavailable */}
  }

  /// Puts the camera on the user at street level.
  ///
  /// [animate] is false for the very first placement: jumping there is right
  /// when the map has only just appeared, while animating would replay the
  /// swoop this is meant to remove.
  Future<void> _centerOnUser({bool animate = true}) async {
    if (_controller == null || widget.route.isNotEmpty) return;
    try {
      // The cached fix returns immediately; the live one can take seconds, so
      // move on the cheap answer first and refine only if it turns out to be a
      // long way off.
      final Position? cached = await Geolocator.getLastKnownPosition();
      if (cached != null && mounted && widget.route.isEmpty) {
        _lastKnown = LatLng(cached.latitude, cached.longitude);
        final CameraUpdate to =
            CameraUpdate.newLatLngZoom(_lastKnown!, _homeZoom);
        await (animate
            ? _controller!.animateCamera(to)
            : _controller!.moveCamera(to));
      }
      final Position? live = await _currentPosition();
      if (live == null || !mounted || widget.route.isNotEmpty) return;
      final LatLng at = LatLng(live.latitude, live.longitude);
      final bool moved = _lastKnown == null ||
          Geolocator.distanceBetween(
                  _lastKnown!.latitude, _lastKnown!.longitude,
                  at.latitude, at.longitude) >
              120;
      _lastKnown = at;
      if (moved) {
        await _controller!
            .animateCamera(CameraUpdate.newLatLngZoom(at, _homeZoom));
      }
    } catch (_) {}
  }

  Future<Position?> _currentPosition() async {
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 6),
        ),
      );
    } catch (_) {
      return null;
    }
  }

  @override
  void didUpdateWidget(covariant LiveRunMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    final List<LatLng> pts = _points;
    if (pts.isEmpty || _controller == null) return;
    if (widget.follow) {
      // First fix: zoom in to street level; after that just pan (so the user
      // can pinch-zoom without us fighting them).
      if (!_followZoomed) {
        _followZoomed = true;
        _controller!.animateCamera(
            CameraUpdate.newLatLngZoom(pts.last, _runZoom));
      } else {
        _controller!.animateCamera(CameraUpdate.newLatLng(pts.last));
      }
    }
  }

  Future<void> _onCreated(GoogleMapController controller) async {
    _controller = controller;
    final List<LatLng> pts = _points;
    if (pts.isEmpty) {
      await _centerOnUser(animate: _lastKnown != null);
    } else if (!widget.follow && pts.length >= 2) {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      await _controller?.animateCamera(
          CameraUpdate.newLatLngBounds(_boundsOf(pts), 48));
    }
  }

  LatLngBounds _boundsOf(List<LatLng> pts) {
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

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final List<LatLng> pts = _points;
    final CameraPosition initial = CameraPosition(
      target: pts.isNotEmpty
          ? pts.last
          : (_lastKnown ?? _fallback),
      // Only fall back to the whole-country view when we have genuinely never
      // had a fix; otherwise open where the user actually is.
      zoom: pts.isNotEmpty || _lastKnown != null ? _homeZoom : 4,
    );
    return GoogleMap(
      initialCameraPosition: initial,
      style: fbMapStyle,
      myLocationEnabled: widget.showMyLocation && _myLocation,
      // Google's own recentre button, but only where the user can actually pan
      // away — during a run the camera follows them anyway. `padding` keeps it
      // clear of whatever floats over the map.
      myLocationButtonEnabled:
          widget.interactive && widget.showMyLocation && _myLocation,
      padding: widget.padding,
      zoomControlsEnabled: false,
      mapToolbarEnabled: false,
      compassEnabled: false,
      tiltGesturesEnabled: false,
      scrollGesturesEnabled: widget.interactive,
      zoomGesturesEnabled: widget.interactive,
      rotateGesturesEnabled: widget.interactive,
      onMapCreated: _onCreated,
      polygons: _buildTerritories(),
      polylines: pts.length >= 2
          ? <Polyline>{
              Polyline(
                polylineId: const PolylineId('route'),
                points: pts,
                color: FbColors.accent,
                width: 4,
                startCap: Cap.roundCap,
                endCap: Cap.roundCap,
                jointType: JointType.round,
              ),
            }
          : <Polyline>{},
    );
  }
}
