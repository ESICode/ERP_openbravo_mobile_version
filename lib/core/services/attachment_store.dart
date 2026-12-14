import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import '../logging/app_log.dart';

/// Copies picked attachments into app-private storage.
///
/// The file lives under `<app support dir>/lampiran/`, so it is not visible to a
/// file manager, needs no runtime permission, and is removed with the app. It
/// survives a restart, unlike the in-memory request lists.
///
/// Every operation is best-effort: a failed copy is logged and the caller keeps
/// working with the in-memory bytes, because losing an attachment write must
/// never block a form.
class AttachmentStore {
  AttachmentStore._();

  static final AttachmentStore instance = AttachmentStore._();

  static const String folderName = 'lampiran';

  Directory? _directory;

  Future<Directory?> _folder() async {
    final cached = _directory;
    if (cached != null) return cached;
    try {
      final base = await getApplicationSupportDirectory();
      final directory = Directory('${base.path}/$folderName');
      await directory.create(recursive: true);
      _directory = directory;
      return directory;
    } on Object catch (error, stack) {
      AppLog.of('attachments')
          .warning('attachment folder unavailable', error, stack);
      return null;
    }
  }

  /// Writes [bytes] and returns the stored path, or `null` when the copy failed.
  Future<String?> save({required Uint8List bytes, required String name}) async {
    final directory = await _folder();
    if (directory == null) return null;
    try {
      final file = File(
        '${directory.path}/${DateTime.now().microsecondsSinceEpoch}_'
        '${_safeName(name)}',
      );
      await file.writeAsBytes(bytes, flush: true);
      return file.path;
    } on Object catch (error, stack) {
      AppLog.of('attachments').warning('attachment save failed', error, stack);
      return null;
    }
  }

  /// Reads a stored attachment, or `null` when it is gone or unreadable.
  Future<Uint8List?> read(String path) async {
    try {
      final file = File(path);
      if (!await file.exists()) return null;
      return await file.readAsBytes();
    } on Object catch (error, stack) {
      AppLog.of('attachments').warning('attachment read failed', error, stack);
      return null;
    }
  }

  /// Removes a stored attachment. Safe to call with a null or stale path.
  Future<void> delete(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } on Object catch (error, stack) {
      AppLog.of('attachments')
          .warning('attachment delete failed', error, stack);
    }
  }

  /// Keeps the extension but drops anything that could escape the folder.
  static String _safeName(String name) {
    final cleaned = name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final trimmed = cleaned.replaceFirst(RegExp(r'^[._]+'), '');
    if (trimmed.isEmpty) return 'lampiran';
    return trimmed.length > 80
        ? trimmed.substring(trimmed.length - 80)
        : trimmed;
  }
}
