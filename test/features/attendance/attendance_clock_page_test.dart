import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_app/app/theme/app_theme.dart';
import 'package:hr_app/core/error/failure.dart';
import 'package:hr_app/core/l10n/app_strings.dart';
import 'package:hr_app/features/attendance/attendance_providers.dart';
import 'package:hr_app/features/attendance/domain/entities/attendance_clock.dart';
import 'package:hr_app/features/attendance/domain/entities/attendance_today.dart';
import 'package:hr_app/features/attendance/presentation/pages/attendance_clock_page.dart';
import 'package:hr_app/features/attendance/services/clock_camera.dart';
import 'package:hr_app/features/attendance/services/clock_location.dart';

import 'fake_attendance_repository.dart';

class _FakeClockCamera implements ClockCamera {
  _FakeClockCamera({this.status = ClockCameraStatus.ready});

  ClockCameraStatus status;
  final Uint8List bytes = Uint8List.fromList([1, 2, 3, 4]);
  int startCalls = 0;
  int captureCalls = 0;
  int pauseCalls = 0;
  int resumeCalls = 0;
  bool disposed = false;
  bool settingsOpened = false;
  Completer<ClockCameraStatus>? startGate;

  @override
  Future<ClockCameraStatus> start() async {
    startCalls++;
    final gate = startGate;
    if (gate != null) {
      startGate = null;
      return gate.future;
    }
    return status;
  }

  @override
  Widget preview() => AspectRatio(
    key: const Key('clock-camera-preview'),
    aspectRatio: previewAspectRatio,
    child: const ColoredBox(color: Color(0xFF223344)),
  );

  @override
  double get previewAspectRatio => 3 / 4;

  @override
  Future<Uint8List> capture() async {
    captureCalls++;
    return bytes;
  }

  @override
  Future<void> pause() async {
    pauseCalls++;
  }

  @override
  Future<void> resume() async {
    resumeCalls++;
  }

  @override
  Future<bool> openSettings() async {
    settingsOpened = true;
    return true;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
  }
}

class _FakeClockLocation implements ClockLocationService {
  _FakeClockLocation({required this.result});

  ClockLocationResult result;
  int resolveCalls = 0;
  bool settingsOpened = false;
  bool locationSettingsOpened = false;
  Completer<ClockLocationResult>? resolveGate;

  @override
  Future<ClockLocationResult> resolve() async {
    resolveCalls++;
    final gate = resolveGate;
    if (gate != null) {
      resolveGate = null;
      return gate.future;
    }
    return result;
  }

  @override
  Future<bool> openSettings() async {
    settingsOpened = true;
    return true;
  }

  @override
  Future<bool> openLocationSettings() async {
    locationSettingsOpened = true;
    return true;
  }
}

ClockLocationResult _preciseLocation() => const ClockLocationResult(
  status: ClockLocationStatus.ready,
  latitude: -6.2088,
  longitude: 106.8456,
);

void _usePhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(414 * 3, 894 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

Future<void> _pumpClockPage(
  WidgetTester tester, {
  required AttendanceClockType type,
  required FakeAttendanceRepository repository,
  required _FakeClockCamera camera,
  required _FakeClockLocation location,
  ValueChanged<AttendanceClockResult?>? onResult,
  bool settle = true,
}) async {
  _usePhone(tester);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        attendanceRepositoryProvider.overrideWithValue(repository),
        clockCameraFactoryProvider.overrideWithValue(() => camera),
        clockLocationFactoryProvider.overrideWithValue(() => location),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  final value = await Navigator.of(context)
                      .push<AttendanceClockResult>(
                        MaterialPageRoute(
                          builder: (_) => AttendanceClockPage(type: type),
                        ),
                      );
                  onResult?.call(value);
                },
                child: const Text('open clock'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open clock'));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump();
  }
}

void main() {
  testWidgets('starts the native camera and location flow without a dialog', (
    tester,
  ) async {
    final repository = FakeAttendanceRepository();
    final camera = _FakeClockCamera();
    final location = _FakeClockLocation(result: _preciseLocation());

    await _pumpClockPage(
      tester,
      type: AttendanceClockType.clockIn,
      repository: repository,
      camera: camera,
      location: location,
    );

    expect(find.byType(AlertDialog), findsNothing);
    expect(camera.startCalls, 1);
    expect(location.resolveCalls, 1);
    expect(find.text(AppStrings.clockFaceTitle), findsOneWidget);
    expect(find.text(AppStrings.clockTabIn), findsOneWidget);
    expect(find.text(AppStrings.clockTabOut), findsOneWidget);
    expect(find.text(AppStrings.clockFaceGuideTitle), findsOneWidget);
    expect(find.text(AppStrings.clockPresensi), findsOneWidget);
    expect(find.text(AppStrings.clockFooterIn), findsOneWidget);
    expect(find.byKey(const Key('clock-camera-frame')), findsOneWidget);
    // A ready precise fix must not open the location sheet.
    expect(find.text(AppStrings.clockLocationEnableTitle), findsNothing);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.byType(TextField), findsNothing);
    expect(find.text(AppStrings.clockTipsTitle), findsNothing);
  });

  testWidgets('reinitializes the camera after a first-run permission pause', (
    tester,
  ) async {
    final repository = FakeAttendanceRepository();
    final camera = _FakeClockCamera();
    final gate = Completer<ClockCameraStatus>();
    camera.startGate = gate;
    final location = _FakeClockLocation(result: _preciseLocation());

    await _pumpClockPage(
      tester,
      type: AttendanceClockType.clockIn,
      repository: repository,
      camera: camera,
      location: location,
      settle: false,
    );

    expect(camera.startCalls, 1);
    expect(location.resolveCalls, 0);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    gate.complete(ClockCameraStatus.ready);
    await tester.pumpAndSettle();

    expect(camera.startCalls, 2);
    expect(location.resolveCalls, 1);
    expect(find.byKey(const Key('clock-camera-preview')), findsOneWidget);
  });

  testWidgets('captures the selfie, uploads it, then posts the clock', (
    tester,
  ) async {
    final repository = FakeAttendanceRepository(
      clockResult: AttendanceClockResult(
        message: 'Presensi berhasil dikirim.',
        type: AttendanceClockType.clockIn,
        clockIn: DateTime(2026, 11, 19, 8),
      ),
    );
    final camera = _FakeClockCamera();
    final location = _FakeClockLocation(result: _preciseLocation());
    AttendanceClockResult? popped;

    await _pumpClockPage(
      tester,
      type: AttendanceClockType.clockIn,
      repository: repository,
      camera: camera,
      location: location,
      onResult: (value) => popped = value,
    );

    await tester.tap(
      find.widgetWithText(FilledButton, AppStrings.clockPresensi),
    );
    await tester.pumpAndSettle();

    expect(camera.captureCalls, 1);
    expect(repository.uploadCalls, 1);
    final upload = repository.lastUploadedAttachments.single;
    expect(upload.name, startsWith('selfie_'));
    expect(upload.mimeType, 'image/jpeg');
    expect(upload.bytes, camera.bytes);

    expect(repository.clockCalls, 1);
    expect(repository.lastClockType, AttendanceClockType.clockIn);
    expect(repository.lastLokasi, '-6.208800,106.845600');
    expect(repository.lastClockCatatan, '');
    expect(repository.lastClockAttachment, upload.name);
    expect(repository.lastClockTimestamp, isNotNull);

    // The page always lands on the dashboard, regardless of the entry point.
    expect(popped, isNull);
    expect(find.text('open clock'), findsOneWidget);
    expect(find.text('Presensi berhasil dikirim.'), findsOneWidget);
  });

  testWidgets('clock-out uses the OUT type and the clock-out footer', (
    tester,
  ) async {
    final repository = FakeAttendanceRepository(
      clockResult: const AttendanceClockResult(
        message: 'Pulang dicatat.',
        type: AttendanceClockType.clockOut,
      ),
    );
    final camera = _FakeClockCamera();
    final location = _FakeClockLocation(result: _preciseLocation());

    await _pumpClockPage(
      tester,
      type: AttendanceClockType.clockOut,
      repository: repository,
      camera: camera,
      location: location,
    );

    expect(find.text(AppStrings.clockFooterOut), findsOneWidget);
    expect(find.text(AppStrings.clockFooterIn), findsNothing);

    await tester.tap(
      find.widgetWithText(FilledButton, AppStrings.clockPresensi),
    );
    await tester.pumpAndSettle();

    expect(repository.clockCalls, 1);
    expect(repository.lastClockType, AttendanceClockType.clockOut);
    expect(repository.lastClockCatatan, '');
  });

  testWidgets('switching the segment changes the submitted clock type', (
    tester,
  ) async {
    final repository = FakeAttendanceRepository();
    final camera = _FakeClockCamera();
    final location = _FakeClockLocation(result: _preciseLocation());

    await _pumpClockPage(
      tester,
      type: AttendanceClockType.clockIn,
      repository: repository,
      camera: camera,
      location: location,
    );

    await tester.tap(find.text(AppStrings.clockTabOut));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.clockFooterOut), findsOneWidget);

    await tester.tap(
      find.widgetWithText(FilledButton, AppStrings.clockPresensi),
    );
    await tester.pumpAndSettle();

    expect(repository.lastClockType, AttendanceClockType.clockOut);
  });

  testWidgets('blocks the page while the camera is being prepared', (
    tester,
  ) async {
    final repository = FakeAttendanceRepository();
    final camera = _FakeClockCamera();
    final gate = Completer<ClockCameraStatus>();
    camera.startGate = gate;
    final location = _FakeClockLocation(result: _preciseLocation());

    await _pumpClockPage(
      tester,
      type: AttendanceClockType.clockIn,
      repository: repository,
      camera: camera,
      location: location,
      settle: false,
    );

    expect(find.byKey(const Key('clock-preparing-overlay')), findsOneWidget);
    expect(find.text(AppStrings.clockPreparing), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, AppStrings.clockPresensi),
          )
          .onPressed,
      isNull,
    );

    gate.complete(ClockCameraStatus.ready);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('clock-preparing-overlay')), findsNothing);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, AppStrings.clockPresensi),
          )
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('camera readiness enables submit while location is pending', (
    tester,
  ) async {
    final repository = FakeAttendanceRepository(
      clockResult: const AttendanceClockResult(
        message: 'Presensi berhasil dikirim.',
        type: AttendanceClockType.clockIn,
      ),
    );
    final camera = _FakeClockCamera();
    final gate = Completer<ClockLocationResult>();
    final location = _FakeClockLocation(result: _preciseLocation())
      ..resolveGate = gate;

    await _pumpClockPage(
      tester,
      type: AttendanceClockType.clockIn,
      repository: repository,
      camera: camera,
      location: location,
    );

    // The camera is ready, so the button is active even though the first
    // location resolution is still pending.
    expect(find.byKey(const Key('clock-preparing-overlay')), findsNothing);
    final button = find.widgetWithText(FilledButton, AppStrings.clockPresensi);
    expect(tester.widget<FilledButton>(button).onPressed, isNotNull);

    await tester.tap(button);
    await tester.pump();

    // Tapping resolves the location with a blocking overlay.
    expect(find.byKey(const Key('clock-preparing-overlay')), findsOneWidget);
    expect(find.text(AppStrings.clockLocationLoading), findsOneWidget);
    expect(repository.clockCalls, 0);

    gate.complete(_preciseLocation());
    await tester.pumpAndSettle();

    expect(repository.clockCalls, 1);
    expect(repository.lastLokasi, '-6.208800,106.845600');
  });

  testWidgets('location failure shows a message and does not submit', (
    tester,
  ) async {
    final repository = FakeAttendanceRepository();
    final camera = _FakeClockCamera();
    final location = _FakeClockLocation(
      result: const ClockLocationResult(
        status: ClockLocationStatus.precisionReduced,
      ),
    );

    await _pumpClockPage(
      tester,
      type: AttendanceClockType.clockIn,
      repository: repository,
      camera: camera,
      location: location,
    );

    // Location is silent: no custom card, settings, or retry UI.
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text(AppStrings.clockOpenSettings), findsNothing);
    expect(find.text(AppStrings.clockRetry), findsNothing);

    final button = find.widgetWithText(FilledButton, AppStrings.clockPresensi);
    expect(tester.widget<FilledButton>(button).onPressed, isNotNull);

    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.clockLocationRequired), findsOneWidget);
    expect(find.byKey(const Key('clock-preparing-overlay')), findsNothing);
    expect(location.settingsOpened, isFalse);
    expect(location.locationSettingsOpened, isFalse);
    expect(repository.clockCalls, 0);
  });

  testWidgets('GPS off opens the location sheet right after the camera', (
    tester,
  ) async {
    final repository = FakeAttendanceRepository();
    final camera = _FakeClockCamera();
    final location = _FakeClockLocation(
      result: const ClockLocationResult(
        status: ClockLocationStatus.serviceDisabled,
      ),
    );

    await _pumpClockPage(
      tester,
      type: AttendanceClockType.clockIn,
      repository: repository,
      camera: camera,
      location: location,
    );

    // No Presensi tap needed: the sheet is already up once the camera is ready.
    expect(find.text(AppStrings.clockLocationEnableTitle), findsOneWidget);
    expect(find.text(AppStrings.clockLocationEnableBody), findsOneWidget);
    expect(repository.clockCalls, 0);

    await tester.tap(
      find.widgetWithText(FilledButton, AppStrings.clockLocationEnableAction),
    );
    await tester.pumpAndSettle();

    expect(location.locationSettingsOpened, isTrue);
    expect(location.settingsOpened, isFalse);
    expect(find.text(AppStrings.clockLocationEnableTitle), findsNothing);
    expect(repository.clockCalls, 0);
  });

  testWidgets('dismissed auto sheet is reopened by Presensi', (tester) async {
    final repository = FakeAttendanceRepository();
    final camera = _FakeClockCamera();
    final location = _FakeClockLocation(
      result: const ClockLocationResult(
        status: ClockLocationStatus.serviceDisabled,
      ),
    );

    await _pumpClockPage(
      tester,
      type: AttendanceClockType.clockIn,
      repository: repository,
      camera: camera,
      location: location,
    );

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.clockLocationEnableTitle), findsNothing);

    await tester.tap(
      find.widgetWithText(FilledButton, AppStrings.clockPresensi),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.clockLocationEnableTitle), findsOneWidget);
    expect(repository.clockCalls, 0);
  });

  testWidgets('denied camera permission redirects to the dashboard', (
    tester,
  ) async {
    final repository = FakeAttendanceRepository();
    final camera = _FakeClockCamera(status: ClockCameraStatus.permissionDenied);
    final location = _FakeClockLocation(result: _preciseLocation());

    await _pumpClockPage(
      tester,
      type: AttendanceClockType.clockIn,
      repository: repository,
      camera: camera,
      location: location,
    );

    expect(find.text('open clock'), findsOneWidget);
    expect(find.text(AppStrings.clockPermissionRequired), findsOneWidget);
    expect(find.text(AppStrings.clockLocationEnableTitle), findsNothing);
    expect(location.resolveCalls, 0);
  });

  testWidgets('permanently denied camera redirects to the dashboard', (
    tester,
  ) async {
    final repository = FakeAttendanceRepository();
    final camera = _FakeClockCamera(
      status: ClockCameraStatus.permissionPermanentlyDenied,
    );
    final location = _FakeClockLocation(result: _preciseLocation());

    await _pumpClockPage(
      tester,
      type: AttendanceClockType.clockIn,
      repository: repository,
      camera: camera,
      location: location,
    );

    expect(find.text('open clock'), findsOneWidget);
    expect(find.text(AppStrings.clockPermissionRequired), findsOneWidget);
    expect(find.text(AppStrings.clockLocationEnableTitle), findsNothing);
    expect(repository.clockCalls, 0);
  });

  testWidgets(
    'denied location permission falls back without the settings action',
    (tester) async {
      final repository = FakeAttendanceRepository();
      final camera = _FakeClockCamera();
      final location = _FakeClockLocation(
        result: const ClockLocationResult(
          status: ClockLocationStatus.permissionDenied,
        ),
      );

      await _pumpClockPage(
        tester,
        type: AttendanceClockType.clockIn,
        repository: repository,
        camera: camera,
        location: location,
      );

      // The permission variant is gone: nothing opens on entry.
      expect(find.text('open clock'), findsNothing);
      expect(find.text(AppStrings.clockPresensi), findsOneWidget);
      expect(find.text(AppStrings.clockLocationEnableTitle), findsNothing);
      expect(find.byType(BottomSheet), findsNothing);
      expect(location.settingsOpened, isFalse);
      expect(location.locationSettingsOpened, isFalse);
      expect(repository.clockCalls, 0);

      await tester.tap(
        find.widgetWithText(FilledButton, AppStrings.clockPresensi),
      );
      await tester.pumpAndSettle();

      // A normal denial is retried by the native Android dialog, so the page
      // only shows the generic location message, never the settings action.
      expect(find.text(AppStrings.clockLocationRequired), findsOneWidget);
      expect(find.text(AppStrings.clockOpenSettings), findsNothing);
      expect(repository.clockCalls, 0);
      expect(location.settingsOpened, isFalse);
    },
  );

  testWidgets('a permanently denied permission opens app settings', (
    tester,
  ) async {
    final repository = FakeAttendanceRepository();
    final camera = _FakeClockCamera();
    final location = _FakeClockLocation(
      result: const ClockLocationResult(
        status: ClockLocationStatus.permissionPermanentlyDenied,
      ),
    );

    await _pumpClockPage(
      tester,
      type: AttendanceClockType.clockIn,
      repository: repository,
      camera: camera,
      location: location,
    );

    expect(find.text(AppStrings.clockLocationEnableTitle), findsNothing);
    expect(find.byType(BottomSheet), findsNothing);

    await tester.tap(
      find.widgetWithText(FilledButton, AppStrings.clockPresensi),
    );
    await tester.pumpAndSettle();

    // Only `deniedForever` needs the app-settings action.
    expect(
      find.text(AppStrings.clockLocationPermissionRequired),
      findsOneWidget,
    );
    expect(find.text(AppStrings.clockOpenSettings), findsOneWidget);
    expect(repository.clockCalls, 0);

    await tester.tap(find.text(AppStrings.clockOpenSettings));
    await tester.pumpAndSettle();

    expect(location.settingsOpened, isTrue);
    expect(location.locationSettingsOpened, isFalse);
  });

  testWidgets('already clocked in redirects to the dashboard', (tester) async {
    final repository = FakeAttendanceRepository(
      todayResult: AttendanceToday(jamMasuk: DateTime(2026, 12, 7, 8)),
    );
    final camera = _FakeClockCamera();
    final location = _FakeClockLocation(result: _preciseLocation());

    await _pumpClockPage(
      tester,
      type: AttendanceClockType.clockIn,
      repository: repository,
      camera: camera,
      location: location,
    );

    expect(find.text('open clock'), findsOneWidget);
    expect(find.text(AppStrings.clockAlreadyIn), findsOneWidget);
    expect(camera.startCalls, 0);
    expect(location.resolveCalls, 0);
  });

  testWidgets('server failure keeps the page open for a retry', (tester) async {
    final repository = FakeAttendanceRepository(
      clockFailure: const ServerFailure('Presensi ditolak server.'),
    );
    final camera = _FakeClockCamera();
    final location = _FakeClockLocation(result: _preciseLocation());

    await _pumpClockPage(
      tester,
      type: AttendanceClockType.clockIn,
      repository: repository,
      camera: camera,
      location: location,
    );

    await tester.tap(
      find.widgetWithText(FilledButton, AppStrings.clockPresensi),
    );
    await tester.pumpAndSettle();

    expect(find.text('Presensi ditolak server.'), findsOneWidget);
    expect(find.text(AppStrings.clockFaceTitle), findsOneWidget);
    expect(find.text('open clock'), findsNothing);
    expect(repository.clockCalls, 1);
  });

  testWidgets(
    'restarts the camera when the app resumes after an interruption',
    (tester) async {
      final repository = FakeAttendanceRepository();
      final camera = _FakeClockCamera();
      final location = _FakeClockLocation(result: _preciseLocation());

      await _pumpClockPage(
        tester,
        type: AttendanceClockType.clockIn,
        repository: repository,
        camera: camera,
        location: location,
      );

      expect(camera.startCalls, 1);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(camera.pauseCalls, greaterThanOrEqualTo(1));
      expect(camera.startCalls, 2);
      expect(find.byKey(const Key('clock-camera-preview')), findsOneWidget);
    },
  );

  testWidgets('a denied location permission never opens a sheet', (
    tester,
  ) async {
    final repository = FakeAttendanceRepository();
    final camera = _FakeClockCamera();
    final location = _FakeClockLocation(
      result: const ClockLocationResult(
        status: ClockLocationStatus.permissionDenied,
      ),
    );

    await _pumpClockPage(
      tester,
      type: AttendanceClockType.clockIn,
      repository: repository,
      camera: camera,
      location: location,
    );

    expect(find.text(AppStrings.clockLocationEnableTitle), findsNothing);
    expect(find.byType(BottomSheet), findsNothing);
    expect(location.settingsOpened, isFalse);

    // The user grants the permission in app settings while the app is in the
    // background. Returning re-resolves silently, with no popup.
    location.result = _preciseLocation();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(location.resolveCalls, 2);
    expect(find.text(AppStrings.clockLocationEnableTitle), findsNothing);
    expect(find.byType(BottomSheet), findsNothing);
  });

  testWidgets('keeps the requested element order and an unstretched preview', (
    tester,
  ) async {
    final repository = FakeAttendanceRepository();
    final camera = _FakeClockCamera();
    final location = _FakeClockLocation(result: _preciseLocation());

    await _pumpClockPage(
      tester,
      type: AttendanceClockType.clockIn,
      repository: repository,
      camera: camera,
      location: location,
    );

    final previewSize = tester.getSize(
      find.byKey(const Key('clock-camera-preview')),
    );
    expect(
      previewSize.width / previewSize.height,
      closeTo(camera.previewAspectRatio, 0.001),
    );

    final positions = [
      tester.getTopLeft(find.text(AppStrings.clockFaceTitle)).dy,
      tester.getTopLeft(find.text(AppStrings.clockTabIn)).dy,
      tester.getTopLeft(find.byKey(const Key('clock-camera-frame'))).dy,
      tester.getTopLeft(find.text(AppStrings.clockFaceGuideTitle)).dy,
      tester
          .getTopLeft(
            find.widgetWithText(FilledButton, AppStrings.clockPresensi),
          )
          .dy,
      tester.getTopLeft(find.text(AppStrings.clockFooterIn)).dy,
    ];

    for (var index = 0; index < positions.length - 1; index++) {
      expect(
        positions[index],
        lessThan(positions[index + 1]),
        reason: 'element ${index + 1} should be above element ${index + 2}',
      );
    }
  });
}
