import 'dart:async';

import 'package:geolocator/geolocator.dart';

/// Outcome of trying to acquire a precise attendance location.
enum ClockLocationStatus {
  ready,
  serviceDisabled,
  permissionDenied,
  permissionPermanentlyDenied,
  precisionReduced,
  unavailable,
}

class ClockLocationResult {
  const ClockLocationResult({
    required this.status,
    this.latitude,
    this.longitude,
  });

  final ClockLocationStatus status;
  final double? latitude;
  final double? longitude;

  bool get isReady => status == ClockLocationStatus.ready;

  /// Coordinates in the format the clock endpoint expects.
  String get lokasi {
    final lat = latitude;
    final lng = longitude;
    if (lat == null || lng == null) return '';
    return '${lat.toStringAsFixed(6)},${lng.toStringAsFixed(6)}';
  }
}

/// Precise-location abstraction for the attendance clock page.
///
/// Widget tests replace this with a fake so no platform channel is touched.
abstract interface class ClockLocationService {
  /// Checks the location service, then requests the runtime permission and
  /// returns a precise fix when possible.
  ///
  /// A normal denial is reported as [ClockLocationStatus.permissionDenied] so
  /// the Android dialog can be retried; only a permanent denial needs the app
  /// settings page.
  Future<ClockLocationResult> resolve();

  /// Opens the system app-settings page (permission changes).
  Future<bool> openSettings();

  /// Opens the system location-settings page (GPS toggle).
  Future<bool> openLocationSettings();
}

/// Real implementation backed by `geolocator`.
class DeviceClockLocation implements ClockLocationService {
  static const Duration _timeout = Duration(seconds: 15);
  static const Duration _lastKnownTimeout = Duration(seconds: 5);

  @override
  Future<ClockLocationResult> resolve() async {
    // GPS and the app's runtime permission are separate. Check the service
    // first so a disabled GPS still opens the in-app enable sheet.
    var serviceEnabled = await _isLocationServiceEnabled();
    if (serviceEnabled == false) {
      await Future<void>.delayed(const Duration(milliseconds: 350));
      serviceEnabled = await _isLocationServiceEnabled();
    }
    if (serviceEnabled == false) {
      return const ClockLocationResult(
        status: ClockLocationStatus.serviceDisabled,
      );
    }

    // The manifest declares fine/coarse location, but Android still keeps a
    // runtime permission denied until the app explicitly asks for it. Without
    // this request, enabling GPS alone can never make the clock work.
    final permission = await _ensurePermission();
    if (permission == LocationPermission.deniedForever) {
      return const ClockLocationResult(
        status: ClockLocationStatus.permissionPermanentlyDenied,
      );
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.unableToDetermine) {
      return const ClockLocationResult(
        status: ClockLocationStatus.permissionDenied,
      );
    }

    // Android 12+ and iOS 14+ let the user grant approximate location only.
    // Attendance needs the precise fix, so check before reading a position.
    if (await _hasReducedAccuracy()) {
      return const ClockLocationResult(
        status: ClockLocationStatus.precisionReduced,
      );
    }

    return _currentPosition();
  }

  Future<bool?> _isLocationServiceEnabled() async {
    try {
      return await Geolocator.isLocationServiceEnabled();
    } on Object {
      // A plugin failure is not proof that the service is off. Fall through to
      // a real position request, which reports the definitive error.
      return null;
    }
  }

  /// Reads the runtime permission, asking Android for it when it is still
  /// undecided. A normal denial is reported to the page; a `deniedForever`
  /// result means only the app settings can change it.
  Future<LocationPermission> _ensurePermission() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.unableToDetermine) {
        permission = await Geolocator.requestPermission();
      }
      return permission;
    } on Object {
      // Older platforms may not expose the permission state. Let the position
      // request below report the definitive error instead of blocking here.
      return LocationPermission.whileInUse;
    }
  }

  Future<bool> _hasReducedAccuracy() async {
    try {
      final accuracy = await Geolocator.getLocationAccuracy().timeout(
        const Duration(seconds: 5),
      );
      return accuracy == LocationAccuracyStatus.reduced;
    } on Object {
      // Older platforms have no approximate option.
      return false;
    }
  }

  Future<ClockLocationResult> _currentPosition() async {
    Position? position;
    try {
      position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.best,
          timeLimit: _timeout,
        ),
      );
    } on PermissionDeniedException {
      return const ClockLocationResult(
        status: ClockLocationStatus.permissionDenied,
      );
    } on LocationServiceDisabledException {
      return const ClockLocationResult(
        status: ClockLocationStatus.serviceDisabled,
      );
    } on Object {
      position = await _lastKnownPosition();
    }

    if (position == null) {
      return const ClockLocationResult(status: ClockLocationStatus.unavailable);
    }
    return ClockLocationResult(
      status: ClockLocationStatus.ready,
      latitude: position.latitude,
      longitude: position.longitude,
    );
  }

  Future<Position?> _lastKnownPosition() async {
    try {
      return await Geolocator.getLastKnownPosition().timeout(_lastKnownTimeout);
    } on Object {
      // No cached fix or the platform call stalled; treat it as unavailable.
      return null;
    }
  }

  @override
  Future<bool> openSettings() => Geolocator.openAppSettings();

  @override
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();
}
