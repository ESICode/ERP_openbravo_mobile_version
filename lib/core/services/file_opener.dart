import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../logging/app_log.dart';

/// Opens a saved file with the system viewer.
///
/// `file_saver` hands back a `content://` MediaStore URI on Android 10+, so the
/// app cannot use `dart:io` to open it. A tiny platform channel in
/// `MainActivity` starts `ACTION_VIEW` with a temporary read grant instead of
/// pulling in a new plugin (and its FileProvider conflict).
class FileOpener {
  const FileOpener([MethodChannel? channel])
    : _channel = channel ?? const MethodChannel(channelName);

  static const String channelName = 'hr_app/files';

  final MethodChannel _channel;

  /// Returns `true` when a viewer was launched. The Android side falls back to
  /// the system Downloads screen, so `false` only means even that failed.
  Future<bool> open({
    required String location,
    required String extension,
  }) async {
    if (kIsWeb) return false;
    try {
      final opened = await _channel.invokeMethod<bool>('open', {
        'uri': location,
        'mimeType': mimeTypeFor(extension),
      });
      return opened ?? false;
    } on MissingPluginException {
      // Desktop and tests have no Android host implementation.
      return false;
    } on PlatformException catch (error) {
      AppLog.of('downloads').warning('open failed', error);
      return false;
    }
  }

  static String mimeTypeFor(String extension) {
    return switch (extension.toLowerCase()) {
      'pdf' => 'application/pdf',
      'png' => 'image/png',
      'jpg' || 'jpeg' => 'image/jpeg',
      'webp' => 'image/webp',
      'gif' => 'image/gif',
      'txt' => 'text/plain',
      'doc' => 'application/msword',
      'docx' => 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'xls' => 'application/vnd.ms-excel',
      'xlsx' =>
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      'zip' => 'application/zip',
      _ => '*/*',
    };
  }
}
