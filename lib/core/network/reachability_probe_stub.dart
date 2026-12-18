/// Web fallback: the browser cannot open a raw TCP socket, so rely on the
/// browser/connectivity interface state.
Future<bool> probeReachableHost(
  String baseUrl, {
  Duration timeout = const Duration(milliseconds: 800),
}) async => true;
