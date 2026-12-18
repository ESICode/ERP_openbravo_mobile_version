import 'reachability_probe_stub.dart'
    if (dart.library.io) 'reachability_probe_io.dart'
    as implementation;

/// Checks that the configured middleware host accepts a TCP connection.
///
/// This is intentionally only a socket reachability check: it does not request
/// an API resource or trigger any application work on the server. On web it
/// falls back to the interface state from `connectivity_plus`.
Future<bool> probeReachableHost(
  String baseUrl, {
  Duration timeout = const Duration(milliseconds: 800),
}) {
  return implementation.probeReachableHost(baseUrl, timeout: timeout);
}
