import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/services/download_history.dart';
import '../../core/services/file_opener.dart';

/// Newest-first list of files saved through the app.
///
/// Auto-disposed so reopening the page (or a notification tap) reads the store
/// again instead of showing a list cached before the latest save.
final downloadsProvider = FutureProvider.autoDispose<List<DownloadedFile>>((
  ref,
) async {
  return ref.watch(downloadHistoryProvider).load();
});

/// Opens a saved file with the system viewer.
final fileOpenerProvider = Provider<FileOpener>((ref) => const FileOpener());
