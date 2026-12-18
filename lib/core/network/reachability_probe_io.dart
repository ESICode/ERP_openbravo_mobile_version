import 'dart:async';
import 'dart:io';

/// TCP connect probe for the middleware host with a short timeout.
Future<bool> probeReachableHost(
  String baseUrl, {
  Duration timeout = const Duration(milliseconds: 800),
}) async {
  final uri = Uri.tryParse(baseUrl);
  if (uri == null || uri.host.isEmpty) return true;
  final port = uri.hasPort ? uri.port : (uri.scheme == 'https' ? 443 : 80);
  try {
    final socket = await Socket.connect(uri.host, port, timeout: timeout);
    socket.destroy();
    return true;
  } on Object {
    return false;
  }
}
