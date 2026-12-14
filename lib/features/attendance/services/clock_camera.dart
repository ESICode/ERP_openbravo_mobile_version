import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

/// Why the camera could not be opened.
enum ClockCameraStatus {
  ready,
  permissionDenied,
  permissionPermanentlyDenied,
  unavailable,
}

/// Camera abstraction used by the attendance clock page.
///
/// The page only needs a preview widget, a capture call and permission
/// recovery. Keeping those behind this interface lets widget tests replace the
/// real camera plugin with an in-memory fake.
abstract interface class ClockCamera {
  /// Requests permission (when needed) and initializes the front camera.
  Future<ClockCameraStatus> start();

  /// Live preview, valid only after [start] returns
  /// [ClockCameraStatus.ready].
  Widget preview();

  /// Width / height of the portrait preview.
  ///
  /// The clock page is portrait-only, so this is the sensor ratio flipped for
  /// a portrait display. Sizing the preview with this ratio keeps faces from
  /// being stretched inside the circular frame.
  double get previewAspectRatio;

  /// Captures the current frame as JPEG bytes.
  Future<Uint8List> capture();

  /// Pauses the preview while the app is in the background.
  Future<void> pause();

  /// Resumes a paused preview.
  Future<void> resume();

  /// Opens the system settings page for this app.
  Future<bool> openSettings();

  Future<void> dispose();
}

/// Real camera implementation backed by the `camera` plugin.
class DeviceClockCamera implements ClockCamera {
  CameraController? _controller;
  bool _started = false;

  @override
  Future<ClockCameraStatus> start() async {
    if (_started) return ClockCameraStatus.ready;

    final current = await Permission.camera.status;
    if (current.isPermanentlyDenied || current.isRestricted) {
      return ClockCameraStatus.permissionPermanentlyDenied;
    }

    var granted = current.isGranted;
    if (!granted) {
      final requested = await Permission.camera.request();
      if (requested.isPermanentlyDenied || requested.isRestricted) {
        return ClockCameraStatus.permissionPermanentlyDenied;
      }
      if (!requested.isGranted) return ClockCameraStatus.permissionDenied;
      granted = true;
    }
    if (!granted) return ClockCameraStatus.permissionDenied;

    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return ClockCameraStatus.unavailable;

      final front = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        front,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await controller.initialize();
      _controller = controller;
      _started = true;
      return ClockCameraStatus.ready;
    } on CameraException catch (error) {
      await _disposeController();
      return switch (error.code) {
        'CameraAccessDenied' ||
        'CameraAccessDeniedWithoutPrompt' => ClockCameraStatus.permissionDenied,
        'CameraAccessRestricted' =>
          ClockCameraStatus.permissionPermanentlyDenied,
        _ => ClockCameraStatus.unavailable,
      };
    } on Object {
      await _disposeController();
      return ClockCameraStatus.unavailable;
    }
  }

  @override
  Widget preview() {
    final controller = _controller;
    if (controller == null) return const SizedBox.expand();
    return CameraPreview(controller);
  }

  @override
  double get previewAspectRatio {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return 3 / 4;
    final ratio = controller.value.aspectRatio;
    if (ratio <= 0) return 3 / 4;
    // The app locks the UI to portrait, so the landscape sensor ratio is
    // flipped before it is used as a width / height value.
    return 1 / ratio;
  }

  @override
  Future<Uint8List> capture() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      throw StateError('Camera is not ready');
    }
    final file = await controller.takePicture();
    return file.readAsBytes();
  }

  @override
  Future<void> pause() async {
    final controller = _controller;
    if (controller == null) return;
    try {
      await controller.pausePreview();
    } on Object {
      // A camera that cannot pause is reinitialized on resume.
    }
  }

  @override
  Future<void> resume() async {
    final controller = _controller;
    if (controller == null) return;
    try {
      await controller.resumePreview();
    } on Object {
      await _disposeController();
      _started = false;
      await start();
    }
  }

  @override
  Future<bool> openSettings() => openAppSettings();

  @override
  Future<void> dispose() async {
    await _disposeController();
    _started = false;
  }

  Future<void> _disposeController() async {
    final controller = _controller;
    _controller = null;
    if (controller == null) return;
    try {
      await controller.dispose();
    } on Object {
      // Disposal is best-effort.
    }
  }
}
