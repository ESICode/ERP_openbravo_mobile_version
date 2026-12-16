/// Strips trailing slashes so base URLs can be concatenated with paths.
///
/// A bare scheme such as `https://` is returned unchanged: it is invalid as a
/// base URL anyway, and trimming it would produce a confusing `https:`.
String stripTrailingSlashes(String value) {
  final trimmed = value.trim();
  final match = RegExp(r'^(.*?)/+$').firstMatch(trimmed);
  if (match == null) return trimmed;

  final head = match.group(1) ?? '';
  return head.endsWith(':') ? trimmed : head;
}

/// Builds the middleware base URL from a full override or its parts.
///
/// The full [override] wins when it is not empty; otherwise the URL is composed
/// from [scheme], [host] and [port]. An empty result means the build supplied
/// neither, in which case `Env.apiBaseUrl` falls back to its built-in address.
///
/// Pure so the precedence and trimming rules can be unit-tested without
/// rebuilding the app with different `--dart-define` values.
String buildApiBaseUrl({
  required String override,
  required String scheme,
  required String host,
  required String port,
}) {
  final full = stripTrailingSlashes(override);
  if (full.isNotEmpty) return full;

  final hostPart = host.trim();
  if (hostPart.isEmpty) return '';

  final schemePart = scheme.trim().isEmpty ? 'http' : scheme.trim();
  final portPart = port.trim();
  final suffix = portPart.isEmpty ? '' : ':$portPart';
  return '$schemePart://$hostPart$suffix';
}
