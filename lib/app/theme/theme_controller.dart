import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/runtime/app_runtime.dart';
import '../../core/storage/storage_keys.dart';
import '../providers.dart';

/// Parses the stored representation, tolerating absent or stale values.
ThemeMode parseThemeMode(String? raw) => ThemeMode.values.firstWhere(
  (mode) => mode.name == raw,
  orElse: () => ThemeMode.system,
);

/// Theme preference, persisted and restored across launches.
///
/// The stored value is read during bootstrap and injected through
/// [AppRuntime], so `build` is synchronous and the very first frame already has
/// the user's theme — no flash of System/Light before Dark wins.
class ThemeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ref.read(appRuntimeProvider).initialThemeMode;

  Future<void> setMode(ThemeMode mode) async {
    state = mode;
    await ref
        .read(keyValueStoreProvider)
        .setString(StorageKeys.prefThemeMode, mode.name);
  }
}

final themeControllerProvider = NotifierProvider<ThemeController, ThemeMode>(
  ThemeController.new,
);
