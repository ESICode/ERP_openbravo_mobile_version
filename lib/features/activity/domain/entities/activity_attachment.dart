import 'dart:typed_data';

/// A file picked for a task's supporting attachment before it is uploaded.
///
/// Mirrors the leave attachment shape so the two forms can share the same
/// upload flow without coupling the activity domain to the leave domain.
class ActivityAttachment {
  const ActivityAttachment({
    required this.name,
    required this.mimeType,
    required this.sizeBytes,
    this.bytes,
    this.path,
  });

  final String name;
  final String mimeType;
  final int sizeBytes;
  final Uint8List? bytes;

  /// Location of the copy stored on the device, if the user picked a file.
  final String? path;

  bool get isPdf =>
      mimeType == 'application/pdf' || name.toLowerCase().endsWith('.pdf');

  String get sizeLabel {
    if (sizeBytes <= 0) return '';
    if (sizeBytes < 1024) return '$sizeBytes B';
    final kb = sizeBytes / 1024;
    if (kb < 1024) {
      return kb >= 100 ? '${kb.round()} KB' : '${kb.toStringAsFixed(1)} KB';
    }
    return '${(kb / 1024).toStringAsFixed(1)} MB';
  }
}
