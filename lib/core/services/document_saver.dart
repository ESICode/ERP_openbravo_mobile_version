import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart';

import '../logging/app_log.dart';

/// Saves generated documents and attachments to the device.
///
/// Android 10+ writes straight into `Download/`. Android 9 and below fall back
/// to the system save dialog because shared Downloads needs a runtime storage
/// permission the app does not request. iOS always uses the save dialog.
class DocumentSaver {
  DocumentSaver._();

  static final DocumentSaver instance = DocumentSaver._();

  Future<String?> save({
    required Uint8List bytes,
    required String name,
    required String extension,
  }) async {
    final saver = FileSaver.instance;
    final mime = _mimeType(extension);

    Future<String?> saveAs() => saver.saveAs(
      name: name,
      bytes: bytes,
      fileExtension: extension,
      mimeType: mime.$1,
      customMimeType: mime.$2,
    );

    if (kIsWeb) return saveAs();

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return saveAs();
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        final saved = await saver.saveToDownloads(
          name: name,
          bytes: bytes,
          fileExtension: extension,
          mimeType: mime.$1,
          customMimeType: mime.$2,
        );
        if (saved != null) {
          AppLog.of('attachments')
              .info('saved $name.$extension (${bytes.length} bytes) to $saved');
          return saved;
        }
      } on Object catch (error, stack) {
        // Expected on Android 9 and below: shared Downloads needs
        // WRITE_EXTERNAL_STORAGE, which the app does not request. The system
        // save dialog below needs no permission.
        AppLog.of('attachments').fine(
          'direct Downloads save unavailable, using the save dialog',
          error,
          stack,
        );
      }
      return saveAs();
    }

    try {
      return await saver.saveToDownloads(
        name: name,
        bytes: bytes,
        fileExtension: extension,
        mimeType: mime.$1,
        customMimeType: mime.$2,
      );
    } on Object {
      // Fall back to the save dialog when the Downloads folder is unavailable.
      return saveAs();
    }
  }

  static (MimeType, String?) _mimeType(String extension) {
    return switch (extension.toLowerCase()) {
      'pdf' => (MimeType.pdf, null),
      'png' => (MimeType.png, null),
      'jpg' || 'jpeg' => (MimeType.jpeg, null),
      'webp' => (MimeType.webp, null),
      'gif' => (MimeType.gif, null),
      'txt' => (MimeType.text, null),
      'docx' => (MimeType.microsoftWord, null),
      'xlsx' => (MimeType.microsoftExcel, null),
      'doc' => (MimeType.custom, 'application/msword'),
      'xls' => (MimeType.custom, 'application/vnd.ms-excel'),
      _ => (MimeType.other, null),
    };
  }
}
