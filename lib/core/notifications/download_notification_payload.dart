import 'dart:convert';

/// Payload attached to a download notification.
///
/// The notification only needs to say "this came from the Downloads flow"; the
/// saved file itself is already in [DownloadHistoryStore]. The optional fields
/// are kept so a future deep link could open the file directly without
/// changing the stored payload format.
class DownloadNotificationPayload {
  const DownloadNotificationPayload({this.location, this.name, this.extension});

  static const String marker = 'downloads';

  final String? location;
  final String? name;
  final String? extension;

  String encode() => jsonEncode({
    'type': marker,
    if (location != null && location!.isNotEmpty) 'location': location,
    if (name != null && name!.isNotEmpty) 'name': name,
    if (extension != null && extension!.isNotEmpty) 'extension': extension,
  });

  /// True when [raw] is a payload produced by this app for a download.
  static bool isDownload(String? raw) {
    if (raw == null || raw.trim().isEmpty) return false;
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map && decoded['type'] == marker;
    } on FormatException {
      return false;
    }
  }
}
