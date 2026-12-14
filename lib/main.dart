import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/bootstrap.dart';
import 'app/providers.dart';
import 'app/router/app_router.dart';
import 'app/router/routes.dart';
import 'core/config/api_facade.dart';
import 'core/config/missing_config_app.dart';
import 'core/logging/app_log.dart';
import 'core/notifications/download_notification_payload.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // The app is portrait-only: rotating the phone must not change the layout,
  // even when the system rotation lock is disabled. Android enforces the same
  // through `android:screenOrientation` and iOS through Info.plist.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // Logging comes first: everything below can fail, and a failure that leaves
  // no trace is the one that costs a day to diagnose.
  await AppLog.init();

  // Surface uncaught errors instead of failing silently in release builds.
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    AppLog.of('flutter').severe(
      'FlutterError: ${details.exceptionAsString()}',
      details.exception,
      details.stack,
    );
  };

  // Errors raised outside the Flutter framework (an isolate, a plugin callback)
  // never reach FlutterError.onError.
  PlatformDispatcher.instance.onError = (error, stack) {
    AppLog.of('flutter').severe('Uncaught error', error, stack);
    return true;
  };

  // No host is compiled into the app any more: without .env every request
  // would fail with an opaque network error, so stop with a setup screen that
  // names the missing keys instead.
  if (!ApiFacade.isConfigured) {
    AppLog.of('config')
        .severe('Missing configuration: ${ApiFacade.missingKeys.join(', ')}');
    runApp(const MissingConfigApp());
    return;
  }

  final container = await bootstrap();

  runApp(UncontrolledProviderScope(container: container, child: const HrApp()));

  // The notification plugin needs the first frame (and an attached router) to
  // route a cold-start tap, so this runs after the app is on screen.
  unawaited(_listenToNotificationTaps(container));
}

/// Routes a download notification tap to the in-app Downloads page.
///
/// Both a live tap and a cold start (the app was closed when the user tapped)
/// end up here; the saved file itself is already in the download history.
Future<void> _listenToNotificationTaps(ProviderContainer container) async {
  final notifications = container.read(localNotificationServiceProvider);
  final router = container.read(routerProvider);

  void openDownloads(String? payload) {
    if (!DownloadNotificationPayload.isDownload(payload)) return;
    router.go(Routes.downloads);
  }

  try {
    await notifications.initialize(onTap: openDownloads);
    final launchPayload = await notifications.launchPayload();
    if (launchPayload == null) return;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => openDownloads(launchPayload),
    );
  } on Object catch (error) {
    // A notification problem must never block the app from starting.
    AppLog.of('notifications').warning('tap handling failed', error);
  }
}
