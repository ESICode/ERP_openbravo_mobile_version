import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/error_mapper.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../attendance_providers.dart';
import '../../domain/entities/attendance_clock.dart';
import '../../domain/entities/attendance_record.dart';
import '../../services/clock_camera.dart';
import '../../services/clock_location.dart';
import '../widgets/location_service_sheet.dart';

const Color _pageBackground = Colors.white;
const Color _blue = Color(0xFF0D6EFD);
const Color _ink = Color(0xFF0F172A);
const Color _muted = Color(0xFF64748B);
const Color _field = Color(0xFFEEF2F7);

/// Selfie page used by the dashboard clock-in and clock-out buttons.
///
/// Android owns the camera permission prompt; location never prompts from this
/// page. Once the camera is ready, the device location service is checked first
/// and the runtime permission second. A disabled service opens the in-app GPS
/// sheet immediately; a missing runtime permission is requested through the
/// standard Android dialog by the location service.
class AttendanceClockPage extends ConsumerStatefulWidget {
  const AttendanceClockPage({required this.type, super.key});

  final AttendanceClockType type;

  @override
  ConsumerState<AttendanceClockPage> createState() =>
      _AttendanceClockPageState();
}

class _AttendanceClockPageState extends ConsumerState<AttendanceClockPage>
    with WidgetsBindingObserver {
  late ClockCamera _camera;
  late ClockLocationService _location;
  late AttendanceClockType _type;

  ClockCameraStatus? _cameraStatus;
  ClockLocationResult? _locationResult;
  Future<ClockLocationResult?>? _locationPending;
  bool _startingCamera = false;
  bool _resolvingLocationForSubmit = false;
  bool _submitting = false;
  bool _waitingForSettings = false;
  bool _cameraInterrupted = false;
  bool _restartPending = false;
  bool _locationSheetOpen = false;
  bool _leaving = false;
  int _cameraEpoch = 0;
  int _locationEpoch = 0;

  @override
  void initState() {
    super.initState();
    _type = widget.type;
    WidgetsBinding.instance.addObserver(this);
    _camera = ref.read(clockCameraFactoryProvider)();
    _location = ref.read(clockLocationFactoryProvider)();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_startInitialFlow());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_camera.dispose());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _cameraInterrupted = true;
      unawaited(_camera.pause());
      return;
    }
    if (state != AppLifecycleState.resumed || _submitting) return;

    if (_waitingForSettings) {
      _waitingForSettings = false;
      _cameraInterrupted = false;
      unawaited(_resumeAfterSettings());
      return;
    }

    if (!_cameraInterrupted) return;
    _cameraInterrupted = false;

    // Refresh the silent location result when the app comes back, e.g. after
    // the user enabled location in the system settings or changed the app's
    // location permission there.
    final locationStatus = _locationResult?.status;
    if (locationStatus == ClockLocationStatus.serviceDisabled ||
        locationStatus == ClockLocationStatus.permissionDenied ||
        locationStatus == ClockLocationStatus.permissionPermanentlyDenied) {
      unawaited(_resolveLocation());
    }

    // A denied permission should not trigger another system prompt just
    // because the app resumed. The inline retry/settings actions handle that.
    if (_cameraStatus == null) {
      unawaited(_startCamera());
      return;
    }
    if (_cameraStatus != ClockCameraStatus.ready) return;

    if (_startingCamera) {
      _restartPending = true;
    } else {
      unawaited(_restartCamera());
    }
  }

  Future<void> _resumeAfterSettings() async {
    await _restartCamera();
    if (!mounted) return;
    // Android settings can finish writing the new permission/service state a
    // moment after the activity resumes. Give it a beat, then replace any old
    // in-flight resolution with a fresh one.
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (!mounted || _leaving) return;
    final location = await _resolveLocation(refresh: true);
    if (!mounted || _leaving) return;
    // The GPS sheet is only for a disabled service. A denied permission is
    // handled with a snackbar when the user taps Presensi.
    if (location != null &&
        location.status == ClockLocationStatus.serviceDisabled) {
      await _showLocationServiceSheet();
    }
  }

  Future<void> _startInitialFlow() async {
    // Ask the backend first: someone who already clocked in/out today should
    // go straight back to the dashboard without seeing any permission prompt.
    if (await _alreadyRecorded()) return;
    if (!mounted || _leaving) return;

    await _startCamera();
    if (!mounted || _leaving) return;
    if (_cameraStatus != ClockCameraStatus.ready) return;

    // Check the device location service before the app permission. If GPS is
    // off, show the in-app GPS sheet right away. A denied permission is not a
    // popup: it is explained when the user taps Presensi.
    final location = await _resolveLocation();
    if (!mounted || _leaving) return;
    if (location != null &&
        location.status == ClockLocationStatus.serviceDisabled) {
      await _showLocationServiceSheet();
    }
  }

  /// Returns true when today's record already contains the requested clock.
  Future<bool> _alreadyRecorded() async {
    try {
      final today = await ref.read(attendanceRepositoryProvider).today();
      if (!mounted) return false;

      final recorded = _type == AttendanceClockType.clockIn
          ? today?.hasClockIn ?? false
          : today?.hasClockOut ?? false;
      if (!recorded) return false;

      await _leaveToDashboard(
        _type == AttendanceClockType.clockIn
            ? AppStrings.clockAlreadyIn
            : AppStrings.clockAlreadyOut,
      );
      return true;
    } on Object {
      // A status failure must not block a valid attendance attempt.
      return false;
    }
  }

  Future<void> _startCamera() async {
    if (_startingCamera) {
      _restartPending = true;
      return;
    }
    await _startCameraOnce();

    // If the permission dialog paused the app while the controller was being
    // created, rebuild it once the app is back in the foreground. This keeps
    // the first-run preview from staying black after the user grants access.
    if (_restartPending) {
      _restartPending = false;
      if (_cameraStatus == ClockCameraStatus.ready) {
        await _restartCamera();
      }
    }
  }

  Future<void> _startCameraOnce() async {
    final epoch = ++_cameraEpoch;
    setState(() {
      _startingCamera = true;
      _cameraStatus = null;
    });

    final status = await _camera.start();
    if (!mounted || epoch != _cameraEpoch) return;

    setState(() {
      _startingCamera = false;
      _cameraStatus = status;
    });

    if (status == ClockCameraStatus.permissionDenied ||
        status == ClockCameraStatus.permissionPermanentlyDenied) {
      await _leaveToDashboard(AppStrings.clockPermissionRequired);
    }
  }

  Future<void> _restartCamera() async {
    if (_submitting) return;
    if (_startingCamera) {
      _restartPending = true;
      return;
    }

    final previous = _camera;
    _cameraEpoch++;
    setState(() {
      _camera = ref.read(clockCameraFactoryProvider)();
      _cameraStatus = null;
      _startingCamera = false;
    });
    await previous.dispose();
    if (!mounted) return;
    await _startCameraOnce();
  }

  Future<ClockLocationResult?> _resolveLocation({bool refresh = false}) {
    if (refresh) _locationEpoch++;
    final epoch = _locationEpoch;
    final pending = _locationPending;
    if (pending != null && !refresh) return pending;

    final future = _resolveLocationOnce(epoch);
    _locationPending = future;
    future.whenComplete(() {
      if (identical(_locationPending, future)) {
        _locationPending = null;
      }
    });
    return future;
  }

  Future<ClockLocationResult?> _resolveLocationOnce(int epoch) async {
    setState(() {
      _locationResult = null;
    });
    final result = await _location.resolve();
    if (!mounted) return result;
    // A fresh request (for example after returning from settings) supersedes
    // the old one. Do not publish or act on the stale outcome, so it cannot
    // reopen a sheet the user has already resolved.
    if (epoch != _locationEpoch) return null;
    setState(() {
      _locationResult = result;
    });

    // A denied permission or disabled service is not fatal: the caller opens the
    // in-app settings sheet instead of another OS prompt.
    return result;
  }

  /// Leaves the clock page for the dashboard.
  ///
  /// The clock page is always pushed over the dashboard (directly or through
  /// Lainnya), so popping to the first route lands on Beranda in both cases.
  Future<void> _leaveToDashboard(String message) async {
    if (_leaving || !mounted) return;
    _leaving = true;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));

    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<void> _openCameraSettings() async {
    _waitingForSettings = true;
    await _camera.openSettings();
  }

  Future<void> _openLocationSettings() async {
    _waitingForSettings = true;
    await _location.openLocationSettings();
  }

  /// Opens the app-settings page so the user can grant the location permission
  /// itself. The GPS settings screen cannot grant a runtime permission.
  Future<void> _openLocationPermissionSettings() async {
    _waitingForSettings = true;
    await _location.openSettings();
  }

  Future<void> _showLocationServiceSheet() async {
    if (_locationSheetOpen || !mounted) return;
    _locationSheetOpen = true;
    try {
      await showLocationServiceSheet(
        context,
        onEnable: () => unawaited(_openLocationSettings()),
      );
    } finally {
      _locationSheetOpen = false;
    }
  }

  /// Explains a permanently denied permission. This is the only case that
  /// needs the app-settings action; a normal denial is handled by the native
  /// Android permission request in the location service.
  void _showLocationPermissionMessage() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text(AppStrings.clockLocationPermissionRequired),
          action: SnackBarAction(
            label: AppStrings.clockOpenSettings,
            onPressed: () => unawaited(_openLocationPermissionSettings()),
          ),
        ),
      );
  }

  Future<void> _submit() async {
    if (_submitting || _leaving) return;
    if (_cameraStatus != ClockCameraStatus.ready) return;

    FocusScope.of(context).unfocus();

    var location = _locationResult;
    if (location == null || !location.isReady) {
      setState(() => _resolvingLocationForSubmit = true);
      try {
        location = await _resolveLocation();
      } on Object {
        location = null;
      } finally {
        if (mounted) {
          setState(() => _resolvingLocationForSubmit = false);
        }
      }
      if (!mounted || _leaving) return;
      if (location == null || !location.isReady) {
        if (location?.status == ClockLocationStatus.serviceDisabled) {
          await _showLocationServiceSheet();
        } else if (location?.status ==
            ClockLocationStatus.permissionPermanentlyDenied) {
          _showLocationPermissionMessage();
        } else if (!_leaving) {
          _showMessage(AppStrings.clockLocationRequired);
        }
        return;
      }
    }
    if (!mounted || _leaving) return;

    setState(() => _submitting = true);
    final capturedAt = DateTime.now();
    try {
      final Uint8List bytes;
      try {
        bytes = await _camera.capture();
      } on Object {
        throw const ServerFailure(AppStrings.clockPhotoFailed);
      }
      if (bytes.isEmpty) {
        throw const ServerFailure(AppStrings.clockPhotoFailed);
      }

      final repository = ref.read(attendanceRepositoryProvider);
      final uploaded = await repository.uploadAttachments([
        AttendanceAttachment(
          name: _selfieName(capturedAt),
          mimeType: 'image/jpeg',
          sizeBytes: bytes.length,
          bytes: bytes,
        ),
      ]);
      if (uploaded.isEmpty) {
        throw const ServerFailure(AppStrings.attendanceAttachmentPickFailed);
      }

      final result = await repository.clock(
        type: _type,
        lokasi: location.lokasi,
        timestamp: capturedAt,
        attachmentName: uploaded.first,
      );
      if (!mounted) return;
      // Refresh the dashboard card, then always land on Beranda, even when the
      // page was opened from Lainnya.
      ref.invalidate(attendanceTodayProvider);
      await _leaveToDashboard(
        result.message.trim().isEmpty
            ? AppStrings.clockSuccessFallback
            : result.message,
      );
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _submitting = false);
      _showMessage(failureMessage(error));
    }
  }

  static String _selfieName(DateTime value) {
    final stamp =
        '${value.year.toString().padLeft(4, '0')}'
        '${value.month.toString().padLeft(2, '0')}'
        '${value.day.toString().padLeft(2, '0')}_'
        '${value.hour.toString().padLeft(2, '0')}'
        '${value.minute.toString().padLeft(2, '0')}'
        '${value.second.toString().padLeft(2, '0')}';
    return 'selfie_$stamp.jpg';
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _changeType(AttendanceClockType type) {
    if (_submitting || type == _type) return;
    setState(() => _type = type);
  }

  bool get _canSubmit =>
      !_submitting && _cameraStatus == ClockCameraStatus.ready;

  bool get _preparing => _startingCamera || _resolvingLocationForSubmit;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: _pageBackground,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: _pageBackground,
        body: Stack(
          children: [
            Column(
              children: [
                _ClockHeader(
                  topInset: topInset,
                  onBack: () => Navigator.of(context).maybePop(),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(20, 16, 20, bottomInset + 22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _ClockTypeSwitch(
                          selected: _type,
                          enabled: !_submitting,
                          onChanged: _changeType,
                        ),
                        const SizedBox(height: 24),
                        _CameraFrame(
                          camera: _camera,
                          status: _cameraStatus,
                          starting: _startingCamera,
                          submitting: _submitting,
                          onRetry: _startCamera,
                          onOpenSettings: _openCameraSettings,
                        ),
                        const SizedBox(height: 28),
                        const Text(
                          AppStrings.clockFaceGuideTitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: _ink,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          AppStrings.clockFaceGuideBody,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.5,
                            color: _muted,
                          ),
                        ),
                        const SizedBox(height: 22),
                        _PresensiButton(
                          onPressed: _canSubmit ? _submit : null,
                          loading: _submitting,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _type == AttendanceClockType.clockIn
                              ? AppStrings.clockFooterIn
                              : AppStrings.clockFooterOut,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 11.5,
                            height: 1.4,
                            color: _muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (_preparing)
              Positioned.fill(
                child: _PreparationOverlay(
                  message: _resolvingLocationForSubmit
                      ? AppStrings.clockLocationLoading
                      : AppStrings.clockPreparing,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ClockHeader extends StatelessWidget {
  const _ClockHeader({required this.topInset, required this.onBack});

  final double topInset;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: _blue,
      padding: EdgeInsets.fromLTRB(8, topInset + 8, 16, 16),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            tooltip: AppStrings.cancel,
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Colors.white,
              size: 19,
            ),
          ),
          const SizedBox(width: 2),
          const Text(
            AppStrings.clockFaceTitle,
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _ClockTypeSwitch extends StatelessWidget {
  const _ClockTypeSwitch({
    required this.selected,
    required this.enabled,
    required this.onChanged,
  });

  final AttendanceClockType selected;
  final bool enabled;
  final ValueChanged<AttendanceClockType> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _field,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          _segment(AppStrings.clockTabIn, AttendanceClockType.clockIn),
          _segment(AppStrings.clockTabOut, AttendanceClockType.clockOut),
        ],
      ),
    );
  }

  Widget _segment(String label, AttendanceClockType type) {
    final isSelected = selected == type;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? () => onChanged(type) : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? _blue : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : _muted,
              fontSize: 14,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

/// Rounded live preview with the face guide overlay and permission states.
class _CameraFrame extends StatelessWidget {
  const _CameraFrame({
    required this.camera,
    required this.status,
    required this.starting,
    required this.submitting,
    required this.onRetry,
    required this.onOpenSettings,
  });

  final ClockCamera camera;
  final ClockCameraStatus? status;
  final bool starting;
  final bool submitting;
  final Future<void> Function() onRetry;
  final Future<void> Function() onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final frameWidth = math.min(width - 40, 380.0);
    final frameHeight = frameWidth * 0.98;

    return Center(
      child: SizedBox(
        key: const Key('clock-camera-frame'),
        width: frameWidth,
        height: frameHeight,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: DecoratedBox(
            decoration: const BoxDecoration(color: _field),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (starting)
                  const _CameraPlaceholder(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox.square(
                          dimension: 26,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: _blue,
                          ),
                        ),
                        SizedBox(height: 12),
                        Text(
                          AppStrings.clockCameraStarting,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: _muted, fontSize: 13),
                        ),
                      ],
                    ),
                  )
                else if (status == null)
                  const _CameraPlaceholder(child: SizedBox.expand())
                else if (status == ClockCameraStatus.ready)
                  _CameraPreview(camera: camera, width: frameWidth)
                else
                  _CameraPermissionState(
                    status: status,
                    onRetry: onRetry,
                    onOpenSettings: onOpenSettings,
                  ),
                if (status == ClockCameraStatus.ready) ...[
                  const IgnorePointer(
                    child: CustomPaint(painter: _FaceGuidePainter()),
                  ),
                  const Positioned(
                    left: 0,
                    right: 0,
                    bottom: 16,
                    child: Center(child: _FrontCameraPill()),
                  ),
                ],
                if (submitting)
                  const ColoredBox(
                    color: Color(0x66000000),
                    child: Center(
                      child: SizedBox.square(
                        dimension: 34,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CameraPreview extends StatelessWidget {
  const _CameraPreview({required this.camera, required this.width});

  final ClockCamera camera;
  final double width;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF16283F),
      child: SizedBox.expand(
        child: FittedBox(
          fit: BoxFit.cover,
          clipBehavior: Clip.hardEdge,
          child: SizedBox(
            width: width,
            height: width / camera.previewAspectRatio,
            child: camera.preview(),
          ),
        ),
      ),
    );
  }
}

class _CameraPlaceholder extends StatelessWidget {
  const _CameraPlaceholder({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: _field,
      child: Center(child: child),
    );
  }
}

class _CameraPermissionState extends StatelessWidget {
  const _CameraPermissionState({
    required this.status,
    required this.onRetry,
    required this.onOpenSettings,
  });

  final ClockCameraStatus? status;
  final Future<void> Function() onRetry;
  final Future<void> Function() onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final blocked = status == ClockCameraStatus.permissionPermanentlyDenied;
    final unavailable = status == ClockCameraStatus.unavailable;
    final actionLabel = unavailable
        ? null
        : blocked
        ? AppStrings.clockOpenSettings
        : AppStrings.clockRetry;

    return _CameraPlaceholder(
      child: Padding(
        padding: const EdgeInsets.all(26),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              unavailable
                  ? Icons.no_photography_outlined
                  : Icons.photo_camera_outlined,
              color: _muted,
              size: 34,
            ),
            const SizedBox(height: 10),
            Text(
              unavailable
                  ? AppStrings.clockCameraUnavailable
                  : blocked
                  ? AppStrings.clockCameraBlockedBody
                  : AppStrings.clockCameraPermissionBody,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _ink,
                fontSize: 12.5,
                height: 1.4,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: 10),
              TextButton(
                onPressed: blocked ? onOpenSettings : onRetry,
                style: TextButton.styleFrom(
                  foregroundColor: _blue,
                  minimumSize: const Size(0, 34),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                child: Text(
                  actionLabel,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FrontCameraPill extends StatelessWidget {
  const _FrontCameraPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x220F172A),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.photo_camera_outlined, size: 15, color: _blue),
          SizedBox(width: 6),
          Text(
            AppStrings.clockFrontCamera,
            style: TextStyle(
              color: Color(0xFF334155),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Non-dismissible preparation overlay that blocks the page underneath while
/// the camera starts or the location is being resolved for a submit.
class _PreparationOverlay extends StatelessWidget {
  const _PreparationOverlay({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Stack(
      key: const Key('clock-preparing-overlay'),
      children: [
        const ModalBarrier(dismissible: false, color: Color(0x66000000)),
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x220F172A),
                  blurRadius: 24,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox.square(
                  dimension: 30,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: _blue,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  message,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: _ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PresensiButton extends StatelessWidget {
  const _PresensiButton({required this.onPressed, this.loading = false});

  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: _blue,
        disabledBackgroundColor: const Color(0xFFB9D4FF),
        foregroundColor: Colors.white,
        disabledForegroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: loading
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : const Text(
              AppStrings.clockPresensi,
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
    );
  }
}

/// Dashed face oval plus the four corner brackets from the reference design.
class _FaceGuidePainter extends CustomPainter {
  const _FaceGuidePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final ovalPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    final oval = Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.46),
      width: size.width * 0.52,
      height: size.height * 0.62,
    );
    _drawDashedOval(canvas, oval, ovalPaint);

    final bracketPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;

    const inset = 18.0;
    const length = 30.0;

    // Top-left.
    canvas.drawLine(
      const Offset(inset, inset + length),
      const Offset(inset, inset),
      bracketPaint,
    );
    canvas.drawLine(
      const Offset(inset, inset),
      const Offset(inset + length, inset),
      bracketPaint,
    );

    // Top-right.
    canvas.drawLine(
      Offset(size.width - inset - length, inset),
      Offset(size.width - inset, inset),
      bracketPaint,
    );
    canvas.drawLine(
      Offset(size.width - inset, inset),
      Offset(size.width - inset, inset + length),
      bracketPaint,
    );

    // Bottom-left.
    canvas.drawLine(
      Offset(inset, size.height - inset - length),
      Offset(inset, size.height - inset),
      bracketPaint,
    );
    canvas.drawLine(
      Offset(inset, size.height - inset),
      Offset(inset + length, size.height - inset),
      bracketPaint,
    );

    // Bottom-right.
    canvas.drawLine(
      Offset(size.width - inset - length, size.height - inset),
      Offset(size.width - inset, size.height - inset),
      bracketPaint,
    );
    canvas.drawLine(
      Offset(size.width - inset, size.height - inset - length),
      Offset(size.width - inset, size.height - inset),
      bracketPaint,
    );
  }

  void _drawDashedOval(Canvas canvas, Rect rect, Paint paint) {
    final path = Path()..addOval(rect);
    const dash = 9.0;
    const gap = 7.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = math.min(distance + dash, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance = end + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FaceGuidePainter oldDelegate) => false;
}
