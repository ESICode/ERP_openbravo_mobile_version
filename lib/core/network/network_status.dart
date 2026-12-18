import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

/// Whether the device currently has a usable network path.
///
/// Connectivity reports the radio/interface state, not real internet
/// reachability. The interceptor therefore treats `none` as authoritative
/// offline, and marks a short cooldown after a connection failure so an
/// unreachable server does not make every screen wait for a timeout.
abstract interface class NetworkStatus {
  bool get isOnline;

  /// Starts listening for platform connectivity changes.
  Future<void> start();

  /// Records that a request could not reach the server.
  void markOffline();

  /// Records that a request reached the server.
  void markOnline();

  void dispose();
}

/// Optional capability of a [NetworkStatus] that can re-check the device's
/// actual reachability on demand (for example before a request or on resume).
///
/// Kept as a separate interface so simple fakes and tests only need to
/// implement [NetworkStatus].
abstract interface class NetworkStatusRefresher implements NetworkStatus {
  /// Re-checks the interface and (when configured) the reachability probe.
  ///
  /// Non-forced calls are throttled by the implementation. [force] bypasses
  /// the throttle, e.g. when the app returns to the foreground.
  Future<void> refresh({bool force = false});
}

/// [NetworkStatus] backed by `connectivity_plus` plus an optional lightweight
/// reachability probe for Wi-Fi connected to a network without a route to the
/// middleware.
class ConnectivityNetworkStatus implements NetworkStatusRefresher {
  ConnectivityNetworkStatus({
    Future<List<ConnectivityResult>> Function()? check,
    Stream<List<ConnectivityResult>> Function()? changes,
    Future<bool> Function()? probe,
    Duration probeTimeout = const Duration(milliseconds: 900),
    Duration recheckInterval = const Duration(seconds: 3),
    Duration failureCooldown = const Duration(seconds: 8),
    DateTime Function()? clock,
  }) : _check = check ?? Connectivity().checkConnectivity,
       _changes = changes ?? (() => Connectivity().onConnectivityChanged),
       _probe = probe,
       _probeTimeout = probeTimeout,
       _recheckInterval = recheckInterval,
       _failureCooldown = failureCooldown,
       _clock = clock ?? DateTime.now;

  final Future<List<ConnectivityResult>> Function() _check;
  final Stream<List<ConnectivityResult>> Function() _changes;
  final Future<bool> Function()? _probe;
  final Duration _probeTimeout;
  final Duration _recheckInterval;
  final Duration _failureCooldown;
  final DateTime Function() _clock;

  StreamSubscription<List<ConnectivityResult>>? _subscription;
  bool _hasInterface = true;
  bool _reachable = true;
  DateTime? _offlineUntil;
  DateTime? _lastChecked;
  Future<void>? _refreshing;
  int _interfaceVersion = 0;
  bool _disposed = false;

  @override
  bool get isOnline {
    if (_disposed || !_hasInterface || !_reachable) return false;
    final until = _offlineUntil;
    return until == null || !until.isAfter(_clock());
  }

  @override
  Future<void> start() async {
    // Subscribe before the first platform check so a connectivity change
    // during startup is never missed.
    try {
      _subscription = _changes().listen(
        _onConnectivityChanged,
        onError: (Object _) {},
      );
    } on Object {
      // No stream available; the initial check still gates requests.
    }
    await refresh(force: true);
  }

  void _onConnectivityChanged(List<ConnectivityResult> results) {
    if (_disposed) return;
    _interfaceVersion++;
    _apply(results);
    _lastChecked = null;
    if (_hasInterface) {
      unawaited(refresh(force: true));
    }
  }

  void _apply(List<ConnectivityResult> results) {
    final hasInterface = results.any(
      (result) => result != ConnectivityResult.none,
    );
    _setInterface(hasInterface);
  }

  void _setInterface(bool hasInterface) {
    final wasOnline = _hasInterface;
    _hasInterface = hasInterface;
    if (!hasInterface) {
      _reachable = false;
      return;
    }
    if (!wasOnline) {
      _offlineUntil = null;
      if (_probe == null) _reachable = true;
    } else if (_probe == null) {
      _reachable = true;
    }
  }

  @override
  Future<void> refresh({bool force = false}) {
    if (_disposed) return Future.value();
    final now = _clock();
    if (!force) {
      final last = _lastChecked;
      if (last != null && now.difference(last) < _recheckInterval) {
        return Future.value();
      }
    }
    final inFlight = _refreshing;
    if (inFlight != null) return inFlight;

    late final Future<void> future;
    future = _runRefresh().whenComplete(() {
      if (identical(_refreshing, future)) _refreshing = null;
    });
    _refreshing = future;
    return future;
  }

  Future<void> _runRefresh() async {
    final version = _interfaceVersion;
    try {
      final results = await _check();
      if (_disposed) return;
      if (version == _interfaceVersion) _apply(results);
    } on Object {
      if (_disposed) return;
      // A plugin failure must not stop the app. Keep the last known interface
      // and let the probe/first request decide.
    }
    if (_disposed || !_hasInterface) {
      _lastChecked = _clock();
      return;
    }
    final probe = _probe;
    if (probe != null) {
      var reachable = false;
      try {
        reachable = await probe().timeout(
          _probeTimeout,
          onTimeout: () => false,
        );
      } on Object {
        reachable = false;
      }
      if (_disposed) return;
      if (_hasInterface) {
        _reachable = reachable;
      }
    }
    _lastChecked = _clock();
  }

  @override
  void markOffline() {
    _offlineUntil = _clock().add(_failureCooldown);
  }

  @override
  void markOnline() {
    _offlineUntil = null;
    _hasInterface = true;
    _reachable = true;
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_subscription?.cancel());
    _subscription = null;
  }
}
