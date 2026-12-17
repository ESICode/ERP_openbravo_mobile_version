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

/// [NetworkStatus] backed by `connectivity_plus`.
class ConnectivityNetworkStatus implements NetworkStatus {
  ConnectivityNetworkStatus({
    Future<List<ConnectivityResult>> Function()? check,
    Stream<List<ConnectivityResult>> Function()? changes,
    Duration failureCooldown = const Duration(seconds: 8),
    DateTime Function()? clock,
  }) : _check = check ?? Connectivity().checkConnectivity,
       _changes = changes ?? (() => Connectivity().onConnectivityChanged),
       _failureCooldown = failureCooldown,
       _clock = clock ?? DateTime.now;

  final Future<List<ConnectivityResult>> Function() _check;
  final Stream<List<ConnectivityResult>> Function() _changes;
  final Duration _failureCooldown;
  final DateTime Function() _clock;

  StreamSubscription<List<ConnectivityResult>>? _subscription;
  bool _hasInterface = true;
  DateTime? _offlineUntil;

  @override
  bool get isOnline {
    if (!_hasInterface) return false;
    final until = _offlineUntil;
    return until == null || !until.isAfter(_clock());
  }

  @override
  Future<void> start() async {
    try {
      _apply(await _check());
    } on Object {
      // A plugin failure must not stop the app. Assume online and let the
      // first request decide.
      _hasInterface = true;
    }

    try {
      _subscription = _changes().listen(_apply, onError: (Object _) {});
    } on Object {
      // No stream available; the initial check still gates requests.
    }
  }

  void _apply(List<ConnectivityResult> results) {
    _hasInterface = results.any((result) => result != ConnectivityResult.none);
    if (_hasInterface) _offlineUntil = null;
  }

  @override
  void markOffline() {
    _offlineUntil = _clock().add(_failureCooldown);
  }

  @override
  void markOnline() {
    _offlineUntil = null;
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    _subscription = null;
  }
}
