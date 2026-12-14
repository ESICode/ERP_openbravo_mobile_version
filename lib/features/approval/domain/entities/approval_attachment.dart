/// A server-side attachment shown on an approval detail page.
class ApprovalAttachment {
  const ApprovalAttachment({
    required this.name,
    required this.mimeType,
    this.url,
    this.sizeBytes = 0,
  });

  final String name;
  final String mimeType;
  final String? url;
  final int sizeBytes;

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
