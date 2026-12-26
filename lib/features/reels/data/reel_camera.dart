import 'package:camera/camera.dart';
import 'package:flutter/widgets.dart';
import 'package:travibe/core/permissions/app_permission.dart';

/// The camera could not be used; [permission] is set when access is denied.
class ReelCameraError implements Exception {
  const ReelCameraError([this.permission]);
  final AppPermission? permission;
}

/// The device camera, behind a small surface that tests can fake.
class ReelCamera {
  CameraController? _controller;
  List<CameraDescription> _cameras = const [];
  int _current = 0;

  /// 1080p at 6 Mbps keeps 90 seconds near 70 MB, under the upload limit.
  static const _videoBitrate = 6000000, _audioBitrate = 128000;

  bool get isOpen => _controller?.value.isInitialized == true;
  bool get canSwitch =>
      _cameras.map((camera) => camera.lensDirection).toSet().length > 1;

  /// Asks for camera and microphone access the first time.
  Future<void> open() => _guard(() async {
    if (_cameras.isEmpty) _cameras = await availableCameras();
    if (_cameras.isEmpty) throw const ReelCameraError();
    await _start();
  });

  /// Front ↔ back.
  Future<void> switchCamera() => _guard(() async {
    final facing = _cameras[_current].lensDirection;
    final other = _cameras.indexWhere(
      (camera) => camera.lensDirection != facing,
    );
    if (other < 0) return;
    _current = other;
    await _start();
  });

  Future<void> _start() async {
    await close();
    final controller = _controller = CameraController(
      _cameras[_current],
      ResolutionPreset.veryHigh,
      videoBitrate: _videoBitrate,
      audioBitrate: _audioBitrate,
    );
    await controller.initialize();
  }

  Widget preview() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return const SizedBox.shrink();
    }
    final size = controller.value.previewSize!;
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        // The sensor reports a landscape size; the app is portrait only.
        child: SizedBox(
          width: size.shortestSide,
          height: size.longestSide,
          child: CameraPreview(controller),
        ),
      ),
    );
  }

  Future<void> startRecording() =>
      _guard(() => _controller!.startVideoRecording());

  /// The recorded file's path.
  Future<String> stopRecording() =>
      _guard(() async => (await _controller!.stopVideoRecording()).path);

  Future<void> close() async {
    final controller = _controller;
    _controller = null;
    try {
      await controller?.dispose();
    } catch (_) {}
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on ReelCameraError {
      rethrow;
    } on CameraException catch (error) {
      throw ReelCameraError(
        error.code.startsWith('CameraAccess')
            ? AppPermission.camera
            : error.code.startsWith('AudioAccess')
            ? AppPermission.microphone
            : null,
      );
    } catch (_) {
      throw const ReelCameraError();
    }
  }
}
