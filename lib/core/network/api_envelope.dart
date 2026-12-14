import 'dart:convert';

/// Envelope returned by the middleware API.
///
/// Unlike Openbravo's `{"response": {"status": 0}}` shape, every middleware
/// endpoint answers with:
/// ```json
/// {"status": "SUCCESS", "message": "...", "data": ..., "timestamp": "..."}
/// ```
/// A failure keeps the shape and sets `status` to `ERROR`, so the `message` can
/// be shown to the user as-is.
class ApiEnvelope {
  const ApiEnvelope({required this.status, this.message, this.data});

  final String status;
  final String? message;
  final Object? data;

  bool get isSuccess => status.toUpperCase() == 'SUCCESS';

  /// Parses a decoded body, or a raw JSON string, and returns `null` when the
  /// body has no recognisable envelope.
  static ApiEnvelope? fromBody(Object? body) {
    Object? decoded = body;
    if (decoded is String) {
      try {
        decoded = jsonDecode(decoded);
      } on FormatException {
        return null;
      }
    }
    if (decoded is! Map) return null;
    final map = decoded.cast<String, dynamic>();
    final status = map['status'];
    if (status is! String) return null;
    final message = map['message'];
    return ApiEnvelope(
      status: status,
      message: message is String ? message : null,
      data: map['data'],
    );
  }

  /// The `data` object, or `null` when the payload is a list.
  Map<String, dynamic>? get dataMap {
    final value = data;
    if (value is Map) return value.cast<String, dynamic>();
    return null;
  }

  /// The `data` array for list endpoints.
  ///
  /// Strict on purpose: an empty object (`data: {}`) or a pagination wrapper
  /// (`data: {"content": []}`) must not become a phantom row. List endpoints
  /// that need a single object use [dataItem] instead.
  List<Map<String, dynamic>> get dataRows {
    final value = data;
    if (value is! List) return const [];
    return value
        .whereType<Map>()
        .map((row) => row.cast<String, dynamic>())
        .toList(growable: false);
  }

  /// The `data` object for single-document endpoints.
  ///
  /// Older middleware sometimes wrapped a single object in a one-element list,
  /// so that shape is accepted here without weakening list parsing.
  Map<String, dynamic>? get dataItem {
    final value = data;
    if (value is Map) return value.cast<String, dynamic>();
    if (value is List && value.length == 1) {
      final first = value.first;
      if (first is Map) return first.cast<String, dynamic>();
    }
    return null;
  }
}
