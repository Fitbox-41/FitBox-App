import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../widgets/fb/fb.dart';

/// Whether a run about to start can be mapped.
enum LocationAccess {
  ready,

  /// Not granted yet; the system prompt can still be shown.
  notAsked,

  /// Permanently denied: only the system settings can change it.
  blocked,

  /// Location is switched off for the whole device.
  serviceOff,
}

/// Reads the current state without prompting.
Future<LocationAccess> checkLocationAccess() async {
  if (kIsWeb) return LocationAccess.ready;
  try {
    final LocationPermission p = await Geolocator.checkPermission();
    if (p == LocationPermission.deniedForever) return LocationAccess.blocked;
    if (p == LocationPermission.denied) return LocationAccess.notAsked;
    if (!await Geolocator.isLocationServiceEnabled()) {
      return LocationAccess.serviceOff;
    }
    return LocationAccess.ready;
  } catch (_) {
    // No location support on this platform; the timer and steps still work.
    return LocationAccess.ready;
  }
}

/// Shown before the countdown when the run cannot be mapped: says what location
/// is used for, then asks, or points to the settings that need changing.
class LocationGate extends StatelessWidget {
  const LocationGate({
    super.key,
    required this.access,
    required this.onAllow,
    required this.onSkip,
    required this.onClose,
  });

  final LocationAccess access;
  final VoidCallback onAllow;

  /// Records the run with timer and steps only.
  final VoidCallback onSkip;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final (String title, String body, String action, VoidCallback onAction) =
        switch (access) {
      LocationAccess.blocked => (
          'Location is\nblocked.',
          'FitBox can’t map this run or capture ground. Allow location for '
              'FitBox in your phone’s settings.',
          'Open settings',
          () => Geolocator.openAppSettings(),
        ),
      LocationAccess.serviceOff => (
          'Location is\nswitched off.',
          'Turn on location on your phone to map this run and capture ground.',
          'Location settings',
          () => Geolocator.openLocationSettings(),
        ),
      _ => (
          'FitBox needs\nyour location.',
          'FitBox uses your precise location to record your route and capture '
              'ground while a run is on, including when the screen is off or '
              'the app is in the background. It stops when you finish the run. '
              'Your route is saved to your account, and the ground you capture '
              'is shown to other players.',
          'Allow location',
          onAllow,
        ),
    };
    return ListView(
      padding: const EdgeInsets.fromLTRB(
          FbSpace.page, FbSpace.s, FbSpace.page, FbSpace.xl),
      children: <Widget>[
        Align(
          alignment: Alignment.centerLeft,
          child: FbIconButton(
              icon: FbIcons.close, label: 'Close', onPressed: onClose),
        ),
        const SizedBox(height: FbSpace.xl),
        FbHeadline(title, body: body),
        const SizedBox(height: FbSpace.xl),
        FbButton(label: action, onPressed: onAction),
        const SizedBox(height: FbSpace.s),
        Center(child: FbLink('Record without a map', onTap: onSkip)),
      ],
    );
  }
}
