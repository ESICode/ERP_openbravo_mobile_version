import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Appends log lines to a rotating file inside the app's private storage.
///
/// On Android this resolves to `/data/user/0/<package>/files/logs/`, which is
/// app-private: it is not on the SD card and not visible to a file manager.
/// Read it with `adb shell run-as <package> ...` on a debug build, or through
/// the in-app viewer (`log_viewer.dart`).
///
/// Writes are queued rather than synchronous. A log line must never stall a
/// frame, and a full disk must never take the app down — the tutorial's
/// `writeAsStringSync` is fine for a CLI, not for a Flutter UI isolate.
class LogStore {
  LogStore._();

  static final LogStore instance = LogStore._();

  /// A file is rolled over once it passes this size.
  static const int maxBytes = 512 * 1024;

  /// How many files are kept; the oldest are deleted first.
  static const int keepFiles = 5;

  static const String folderName = 'logs';
  static const String _prefix = 'hr_app';

  Directory? _directory;
  File? _file;
  Future<void> _queue = Future<void>.value();

  /// Null until [open] succeeds, and on web where there is no sandbox.
  String? get directoryPath => _directory?.path;

  String? get currentFilePath => _file?.path;

  bool get isReady => _file != null;

  /// Resolves the log directory and picks today's file. Never throws: a broken
  /// platform channel must not stop the app from starting.
  Future<void> open() async {
    if (kIsWeb) return;
    try {
      final base = await getApplicationSupportDirectory();
      final directory = Directory('${base.path}/$folderName');
      await directory.create(recursive: true);
      _directory = directory;
      _file = await _activeFile(directory);
      // Create it now, so the file exists from the first frame and `ls` on the
      // device shows it even before anything worth logging happens.
      await _file!.create(recursive: true);
      unawaited(_prune());
    } on Object catch (error) {
      debugPrint('LogStore: file logging unavailable ($error).');
    }
  }

  /// Queues one already-formatted line.
  void write(String line) {
    final file = _file;
    if (file == null) return;

    _queue = _queue
        .then((_) async {
          await file.writeAsString('$line\n', mode: FileMode.append);
          final directory = _directory;
          if (directory != null && await file.length() >= maxBytes) {
            _file = await _roll(directory);
            unawaited(_prune());
          }
        })
        .catchError((Object error) {
          // Losing a log line is never worth an unhandled error.
          debugPrint('LogStore: write failed ($error).');
        });
  }

  /// Completes once every queued write has landed on disk.
  Future<void> flush() => _queue;

  /// Every kept file, oldest first.
  Future<List<File>> files() async {
    final directory = _directory;
    if (directory == null) return const [];
    final found = <File>[];
    await for (final entity in directory.list()) {
      if (entity is File && entity.path.endsWith('.log')) found.add(entity);
    }
    found.sort(_oldestFirst);
    return found;
  }

  Future<String> readAll() async {
    final buffer = StringBuffer();
    for (final file in await files()) {
      try {
        buffer.write(await file.readAsString());
      } on Object catch (error) {
        buffer.writeln('LogStore: could not read ${file.path} ($error)');
      }
    }
    return buffer.toString();
  }

  /// Deletes every file and starts a fresh one, so a report never mixes runs.
  Future<void> clear() async {
    await flush();
    for (final file in await files()) {
      try {
        await file.delete();
      } on Object catch (error) {
        debugPrint('LogStore: could not delete ${file.path} ($error).');
      }
    }
    final directory = _directory;
    _file = directory == null ? null : await _activeFile(directory);
  }

  Future<File> _activeFile(Directory directory) async {
    final existing = await files();
    if (existing.isNotEmpty) {
      final newest = existing.last;
      if (await newest.length() < maxBytes) return newest;
    }
    return _roll(directory);
  }

  /// Creates the next unused name for today: `hr_app_2026_11_16.log`,
  /// `hr_app_2026_11_16.1.log`, ...
  Future<File> _roll(Directory directory) async {
    final base = '${_prefix}_${_dayStamp(DateTime.now())}';
    for (var index = 0; index < 1000; index++) {
      final name = index == 0 ? '$base.log' : '$base.$index.log';
      final file = File('${directory.path}/$name');
      if (!await file.exists()) return file;
    }
    // Pathological: reuse the first name instead of failing to log.
    return File('${directory.path}/$base.log');
  }

  Future<void> _prune() async {
    final all = await files();
    final excess = all.length - keepFiles;
    for (var index = 0; index < excess; index++) {
      try {
        await all[index].delete();
      } on Object catch (_) {
        // Another writer may have removed it already.
      }
    }
  }

  static int _oldestFirst(File a, File b) =>
      _modified(a).compareTo(_modified(b));

  static DateTime _modified(File file) {
    try {
      return file.statSync().modified;
    } on Object {
      return DateTime.fromMillisecondsSinceEpoch(0);
    }
  }

  static String _dayStamp(DateTime now) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${now.year}_${two(now.month)}_${two(now.day)}';
  }
}
