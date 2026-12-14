import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/core/notifications/download_notification_payload.dart';

void main() {
  test('round-trips the saved file details', () {
    final payload = const DownloadNotificationPayload(
      location: 'content://downloads/att_1.pdf',
      name: 'att_1',
      extension: 'pdf',
    ).encode();

    final decoded = jsonDecode(payload) as Map<String, dynamic>;
    expect(decoded['type'], DownloadNotificationPayload.marker);
    expect(decoded['location'], 'content://downloads/att_1.pdf');
    expect(decoded['name'], 'att_1');
    expect(decoded['extension'], 'pdf');
  });

  test('recognises its own payloads only', () {
    expect(
      DownloadNotificationPayload.isDownload(
        const DownloadNotificationPayload().encode(),
      ),
      isTrue,
    );
    expect(DownloadNotificationPayload.isDownload(null), isFalse);
    expect(DownloadNotificationPayload.isDownload(''), isFalse);
    expect(DownloadNotificationPayload.isDownload('not-json'), isFalse);
    expect(
      DownloadNotificationPayload.isDownload('{"type":"security"}'),
      isFalse,
    );
  });
}
