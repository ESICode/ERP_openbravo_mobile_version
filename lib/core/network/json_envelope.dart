/// Helpers for Openbravo's JSON envelope.
///
/// A successful payload looks like:
/// ```json
/// {"response":{"status":0,"data":[...],"totalRows":42}}
/// ```
List<Map<String, dynamic>> extractRows(Map<String, dynamic>? body) {
  if (body == null) return const [];

  final response = body['response'];
  if (response is Map<String, dynamic>) {
    return _asRows(response['data']);
  }
  return _asRows(body['data']);
}

List<Map<String, dynamic>> _asRows(Object? data) {
  if (data is List) {
    return data.whereType<Map<String, dynamic>>().toList(growable: false);
  }
  // Single-entity reads (`ADUser/<id>`) return one object, not a list.
  if (data is Map<String, dynamic>) return [data];
  return const [];
}

/// Reads a string field that OpenBravo may send flat or as a reference object.
String? stringField(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is String) return value;
  if (value is Map<String, dynamic>) {
    final identifier = value['_identifier'] ?? value['name'] ?? value['id'];
    return identifier is String ? identifier : null;
  }
  return null;
}

bool boolField(Map<String, dynamic> json, String key, {bool fallback = false}) {
  final value = json[key];
  if (value is bool) return value;
  if (value is String) return value.toLowerCase() == 'true';
  return fallback;
}
