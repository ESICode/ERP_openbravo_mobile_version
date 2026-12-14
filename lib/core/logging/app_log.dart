import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';

import 'log_store.dart';

/// The app-wide logging setup.
///
/// Follows the `logging` package pattern from
/// <https://dart.dev/learn/tutorial/logging>: one root logger, hierarchical
/// names (`hr.auth`, `hr.http`, ...), and a single `onRecord` listener that
/// formats every record once and hands it to [LogStore].
///
/// Every record is also echoed with `debugPrint` in debug builds, so
/// `adb logcat -s flutter` keeps working exactly as before.
abstract final class AppLog {
  /// Prefix for every logger, so the names form one hierarchy under root.
  static const String rootName = 'hr';

  static bool _initialised = false;

  /// Must run before the first log call; safe to call more than once.
  static Future<void> init() async {
    if (_initialised) return;
    _initialised = true;

    // Lets a record logged on `hr.auth` reach the listener on `Logger.root`.
    hierarchicalLoggingEnabled = true;

    // Debug keeps everything, including request and response headers. A
    // release build only persists warnings and above, so the file stays small
    // and never records ordinary navigation noise.
    Logger.root.level = kDebugMode ? Level.ALL : Level.WARNING;

    await LogStore.instance.open();
    Logger.root.onRecord.listen(_emit);

    // One line at startup proves file logging works and records the path, so a
    // later "where is the log?" never has to be guessed.
    of('app').info(
      'started debug=$kDebugMode log=${LogStore.instance.currentFilePath}',
    );
  }

  static Logger of(String name) => Logger('$rootName.$name');

  static void _emit(LogRecord record) {
    final buffer = StringBuffer()
      ..write('[${record.time.toIso8601String()}] ')
      ..write(record.level.name.padRight(7))
      ..write(' ${record.loggerName}: ')
      ..write(record.message);
    if (record.error != null) buffer.write(' | ${record.error}');
    if (record.stackTrace != null) buffer.write('\n${record.stackTrace}');

    final line = buffer.toString();
    LogStore.instance.write(line);
    if (kDebugMode) debugPrint(line);
  }
}
