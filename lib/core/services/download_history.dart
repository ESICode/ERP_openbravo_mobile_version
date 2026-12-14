import 'dart:convert';

import '../logging/app_log.dart';
import '../storage/key_value_store.dart';
import '../storage/storage_keys.dart';

/// One file the user saved to the device through the app.
///
/// The location is whatever the platform returned: a `content://` MediaStore
/// URI on Android 10+, an absolute path on older Android, or a path picked in
/// the save dialog. It is the value the file opener needs later.
class DownloadedFile {
  const DownloadedFile({
    required this.name,
    required this.extension,
    required this.location,
    required this.savedAt,
    this.sizeBytes,
  });

  /// Base name without the extension, e.g. `Surat_Dokter`.
  final String name;

  /// Lower-case extension without the dot, e.g. `pdf`.
  final String extension;

  final String location;
  final DateTime savedAt;
  final int? sizeBytes;

  /// Name shown in the Downloads list, including the extension.
  String get displayName {
    if (extension.isEmpty) return name;
    return '$name.$extension';
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'extension': extension,
    'location': location,
    'savedAt': savedAt.toIso8601String(),
    if (sizeBytes != null) 'size': sizeBytes,
  };

  /// Returns `null` for a malformed entry instead of throwing, so one bad row
  /// never hides the rest of the history.
  static DownloadedFile? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final name = raw['name'];
    final extension = raw['extension'];
    final location = raw['location'];
    final savedAt = raw['savedAt'];
    if (name is! String || name.isEmpty) return null;
    if (location is! String || location.isEmpty) return null;
    final timestamp = savedAt is String ? DateTime.tryParse(savedAt) : null;
    if (timestamp == null) return null;
    final size = raw['size'];
    return DownloadedFile(
      name: name,
      extension: extension is String ? extension : '',
      location: location,
      savedAt: timestamp,
      sizeBytes: size is num ? size.toInt() : null,
    );
  }
}

/// Persists the list of downloaded files, newest first.
///
/// This is a convenience history, not a source of truth: a write failure is
/// logged and ignored so a successful download stays successful.
class DownloadHistoryStore {
  DownloadHistoryStore(this._store);

  /// A longer list is not useful in a simple in-app page and would make the
  /// preferences blob grow without bound.
  static const int maxEntries = 50;

  final KeyValueStore _store;

  Future<List<DownloadedFile>> load() async {
    try {
      final raw = await _store.getString(StorageKeys.downloadHistory);
      if (raw == null || raw.trim().isEmpty) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .map(DownloadedFile.tryParse)
          .whereType<DownloadedFile>()
          .toList(growable: false);
    } on Object catch (error) {
      AppLog.of('downloads').warning('history read failed', error);
      return const [];
    }
  }

  /// Adds [file] to the front and returns the new list.
  ///
  /// Entries with the same [DownloadedFile.location] are replaced, so saving
  /// the same file twice does not create duplicates.
  Future<List<DownloadedFile>> record(DownloadedFile file) async {
    final current = await load();
    final next = [
      file,
      for (final entry in current)
        if (entry.location != file.location) entry,
    ];
    final capped = next.length > maxEntries
        ? next.sublist(0, maxEntries)
        : next;
    await _write(capped);
    return capped;
  }

  Future<void> clear() => _write(const []);

  Future<void> _write(List<DownloadedFile> files) async {
    try {
      await _store.setString(
        StorageKeys.downloadHistory,
        jsonEncode([for (final file in files) file.toJson()]),
      );
    } on Object catch (error) {
      AppLog.of('downloads').warning('history write failed', error);
    }
  }
}
