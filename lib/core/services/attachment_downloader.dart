import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../logging/app_log.dart';
import '../network/endpoints/file_endpoints.dart';
import '../notifications/local_notification_service.dart';
import 'attachment_store.dart';
import 'document_saver.dart';
import 'download_history.dart';

/// Saves the downloaded bytes and returns the location, or `null` when the
/// user cancelled or the write failed.
///
/// Injectable so unit tests can check the fetch path without touching the
/// Android plugin.
typedef AttachmentSaver = Future<String?> Function({
  required Uint8List bytes,
  required String name,
  required String extension,
});

/// Resolves an attachment and hands it to the device's own storage.
///
/// Sources, in order: the bytes kept in memory, the copy in app-private
/// storage, then the middleware. Server attachments are always fetched from
/// `/api/files/{fileName}` on the configured middleware host, even when the
/// API sent an absolute `attachmentUrls` entry for a different host.
class AttachmentDownloader {
  AttachmentDownloader({
    required Dio dio,
    AttachmentSaver? save,
    LocalNotificationService? notifications,
    DownloadHistoryStore? history,
  }) : _dio = dio,
       _save = save ?? DocumentSaver.instance.save,
       _notifications = notifications,
       _history = history;

  final Dio _dio;
  final AttachmentSaver _save;

  /// Optional so unit tests and desktop builds do not need the plugin; when
  /// present, a server download publishes its progress to the notification
  /// shade.
  final LocalNotificationService? _notifications;

  /// Optional saved-file history; a write failure never fails the download.
  final DownloadHistoryStore? _history;

  /// Returns `true` when the file was saved or handed to the save dialog.
  Future<bool> download({
    required String name,
    String? url,
    String? path,
    Uint8List? bytes,
  }) async {
    final fileName = resolveFileName(name: name, url: url);
    var data = bytes;
    if (data == null && path != null && path.isNotEmpty) {
      data = await AttachmentStore.instance.read(path);
    }

    // Only a server fetch is slow enough to need a notification; bytes kept in
    // memory or in app-private storage are saved immediately.
    final notified = data == null && fileName.isNotEmpty;
    if (data == null) {
      // A name is enough: the middleware serves every uploaded file from
      // `/api/files/{fileName}`, and the client owns the host part of the URL.
      if (fileName.isEmpty) return false;

      final target = FileEndpoints.download(fileName);
      await _notify((service) => service.showDownloadStarted(fileName));

      final List<int>? body;
      try {
        body = await _fetch(target, fileName);
      } on Object {
        // Let the dialog page show its SnackBar; the shade gets the failure too.
        await _fail(fileName);
        rethrow;
      }
      if (body == null) return _fail(fileName);
      data = Uint8List.fromList(body);
    }
    if (data.isEmpty) return notified ? _fail(fileName) : false;

    final (baseName, extension) = splitAttachmentName(
      fileName.isEmpty ? 'lampiran' : fileName,
    );
    final saved = await _save(
      bytes: data,
      name: baseName,
      extension: extension,
    );
    if (saved == null) {
      AppLog.of('attachments').warning('$fileName was not saved');
      return notified ? _fail(fileName) : false;
    }
    AppLog.of('attachments').info('saved ${data.length} bytes to $saved');
    await _recordHistory(
      name: baseName,
      extension: extension,
      location: saved,
      sizeBytes: data.length,
    );
    if (notified) {
      await _notify(
        (service) => service.showDownloadComplete(
          fileName,
          location: saved,
          extension: extension,
        ),
      );
    }
    return true;
  }

  /// Fetches the file, forwarding the whole-percent changes to the shade.
  ///
  /// Returns `null` for an error envelope; a failed request throws and the
  /// caller posts the failed notification.
  Future<List<int>?> _fetch(String target, String fileName) async {
    var lastPercent = -1;
    final response = await _dio.get<List<int>>(
      target,
      options: Options(
        responseType: ResponseType.bytes,
        // The shared client asks for JSON; a file download must not.
        headers: const {'Accept': '*/*'},
      ),
      onReceiveProgress: (received, total) {
        if (total <= 0) return;
        final percent = ((received / total) * 100).clamp(0, 100).round();
        // Dio reports every chunk; one notification per percent is plenty
        // and keeps the plugin channel from being flooded.
        if (percent <= lastPercent) return;
        lastPercent = percent;
        unawaited(
          _notify(
            (service) => service.showDownloadProgress(
              fileName,
              received: received,
              total: total,
            ),
          ),
        );
      },
    );
    final contentType = response.headers.value(Headers.contentTypeHeader) ?? '';
    if (_isErrorDocument(contentType)) {
      AppLog.of('attachments')
          .warning('$target returned $contentType instead of a file');
      return null;
    }
    return response.data;
  }

  Future<bool> _fail(String fileName) async {
    await _notify((service) => service.showDownloadFailed(fileName));
    return false;
  }

  /// Best-effort: a preferences failure must not undo a successful save.
  Future<void> _recordHistory({
    required String name,
    required String extension,
    required String location,
    required int sizeBytes,
  }) async {
    final history = _history;
    if (history == null) return;
    try {
      await history.record(
        DownloadedFile(
          name: name,
          extension: extension,
          location: location,
          savedAt: DateTime.now(),
          sizeBytes: sizeBytes,
        ),
      );
    } on Object catch (error) {
      AppLog.of('attachments').warning('history record failed', error);
    }
  }

  Future<void> _notify(
    Future<void> Function(LocalNotificationService service) action,
  ) async {
    final service = _notifications;
    if (service == null) return;
    try {
      await action(service);
    } on Object catch (error) {
      // The service already swallows plugin errors, but a broken notification
      // must never turn a successful download into a failure.
      AppLog.of('attachments').warning('download notification failed', error);
    }
  }

  /// Extracts the file name from a server URL, or falls back to [name].
  ///
  /// Handles relative paths, absolute URLs, percent-encoded names, query
  /// strings and fragments. A URL that does not end in a file name yields an
  /// empty string, which the caller treats as unavailable.
  static String resolveFileName({String? name, String? url}) {
    final source = (url != null && url.trim().isNotEmpty)
        ? url.trim()
        : (name ?? '').trim();
    if (source.isEmpty) return '';

    final path = source.split('?').first.split('#').first;
    final raw = path.split(RegExp(r'[/\\]')).last.trim();
    if (raw.isEmpty || raw == '.' || raw == '..') return '';
    try {
      return Uri.decodeComponent(raw);
    } on ArgumentError {
      return raw;
    }
  }

  /// Splits `Surat_Dokter.pdf` into its base name and extension.
  ///
  /// A name without an extension is saved as `.bin` so the file still opens
  /// from the Downloads folder.
  static (String, String) splitAttachmentName(String name) {
    final trimmed = name.trim();
    final dot = trimmed.lastIndexOf('.');
    if (dot > 0 && dot < trimmed.length - 1) {
      return (trimmed.substring(0, dot), trimmed.substring(dot + 1));
    }
    return (trimmed.isEmpty ? 'lampiran' : trimmed, 'bin');
  }

  /// JSON and HTML bodies are middleware error envelopes or login pages, not
  /// attachments; saving one as a `.pdf` would silently corrupt the file.
  static bool _isErrorDocument(String contentType) {
    final type = contentType.toLowerCase();
    return type.contains('json') || type.contains('html');
  }
}
