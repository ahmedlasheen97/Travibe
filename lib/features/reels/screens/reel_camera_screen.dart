import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:travibe/core/permissions/permission_flow.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/core/widgets/back_button_widget.dart';
import 'package:travibe/core/widgets/travibe_loading_indicator.dart';
import 'package:travibe/core/widgets/travibe_toast.dart';
import 'package:travibe/features/reels/data/reel_camera.dart';
import 'package:travibe/features/reels/data/reel_limits.dart';
import 'package:travibe/features/reels/data/reel_upload_job.dart';
import 'package:travibe/features/reels/data/reel_video_check.dart';
import 'package:travibe/features/reels/data/reels_repo.dart';
import 'package:travibe/features/reels/screens/reel_preview_screen.dart';
import 'package:travibe/features/reels/widgets/reel_top_bar.dart';
import 'package:travibe/l10n/l10n.dart';

/// Null when the user closes the gallery.
typedef ReelGalleryPicker = Future<String?> Function();

/// Records a reel or picks one from the gallery, then continues to the
/// preview. Pops with the finished [ReelDraft]. Figma has no frame for this
/// step (docs/FIGMA_REFERENCE.md), so it uses the app's own controls.
class ReelCameraScreen extends StatefulWidget {
  const ReelCameraScreen({
    super.key,
    this.repo,
    this.camera,
    this.pickVideo,
    this.check = const ReelVideoCheck(),
    this.canRecord = true,
  });
  final ReelsRepo? repo;
  final ReelCamera? camera;
  final ReelGalleryPicker? pickVideo;
  final ReelVideoCheck check;

  /// False during a call, which holds the microphone: gallery only.
  final bool canRecord;

  static Future<ReelDraft?> open(
    BuildContext context, {
    ReelsRepo? repo,
    bool canRecord = true,
  }) => Navigator.of(context).push<ReelDraft>(
    MaterialPageRoute(
      fullscreenDialog: true,
      settings: const RouteSettings(name: 'reel-camera'),
      builder: (_) => ReelCameraScreen(repo: repo, canRecord: canRecord),
    ),
  );

  @override
  State<ReelCameraScreen> createState() => _ReelCameraScreenState();
}

class _ReelCameraScreenState extends State<ReelCameraScreen>
    with WidgetsBindingObserver {
  late final _camera = widget.camera ?? ReelCamera();
  late final Future<ReelLimits> _limits = (widget.repo ?? ReelsRepo()).limits();
  Duration _maxDuration = const ReelLimits().maxDuration;
  Timer? _ticker;
  final _recorded = Stopwatch();

  /// Opening, switching, stopping, checking: one at a time.
  bool _busy = false;
  bool _recording = false, _unavailable = false, _askedSettings = false;

  /// The preview or the gallery is in front; the camera is released.
  bool _away = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_limits.then((limits) => _maxDuration = limits.maxDuration));
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_open()));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Not `inactive`: the permission prompt causes it too.
    if (state == AppLifecycleState.paused) {
      unawaited(_release());
    } else if (state == AppLifecycleState.resumed && !_away) {
      unawaited(_open());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    unawaited(_camera.close());
    super.dispose();
  }

  Future<void> _open() async {
    if (!mounted || _busy || _camera.isOpen) return;
    if (!widget.canRecord) return setState(() => _unavailable = true);
    setState(() => _busy = true);
    try {
      await _camera.open();
      _unavailable = false;
    } on ReelCameraError catch (error) {
      _unavailable = true;
      final permission = error.permission;
      if (mounted && permission != null && !_askedSettings) {
        _askedSettings = true;
        unawaited(PermissionFlow.showSettings(context, permission));
      }
    }
    if (!mounted) return _camera.close();
    setState(() => _busy = false);
  }

  /// The app went to the background: an unfinished recording is dropped.
  Future<void> _release() async {
    _stopClock();
    await _camera.close();
    if (mounted) setState(() {});
  }

  void _stopClock() {
    _ticker?.cancel();
    _recorded.stop();
    _recording = false;
  }

  void _error(String message) =>
      TravibeToast.show(context, TravibeToastData.error(message));

  Future<void> _switch() async {
    if (_busy || _recording) return;
    setState(() => _busy = true);
    try {
      await _camera.switchCamera();
    } on ReelCameraError {
      _unavailable = true;
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _toggleRecording() async {
    if (_busy || !_camera.isOpen) return;
    if (_recording) return _finish();
    setState(() => _busy = true);
    try {
      await _camera.startRecording();
      if (!mounted) return;
      _recorded
        ..reset()
        ..start();
      _recording = true;
      _ticker = Timer.periodic(const Duration(milliseconds: 100), (_) {
        // Stops a second early: the file can be a little longer than the
        // clock, and the server rejects anything over the limit.
        if (_recorded.elapsed >= _maxDuration - const Duration(seconds: 1)) {
          unawaited(_finish());
        } else {
          setState(() {});
        }
      });
    } on ReelCameraError {
      if (mounted) _error(context.l10n.reelRecordingFailed);
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _finish() async {
    if (_busy || !_recording) return;
    _stopClock();
    setState(() => _busy = true);
    try {
      final path = await _camera.stopRecording();
      if (mounted) await _use(path);
    } on ReelCameraError {
      if (mounted) _error(context.l10n.reelRecordingFailed);
    }
    if (mounted) setState(() => _busy = false);
    unawaited(_open());
  }

  Future<void> _pick() async {
    if (_busy || _recording) return;
    setState(() => _busy = _away = true);
    try {
      final path = await (widget.pickVideo ?? _gallery)();
      if (path != null && mounted) await _use(path);
    } catch (error) {
      if (mounted && !await PermissionFlow.handleError(context, error)) {
        if (mounted) _error(context.l10n.reelUnsupportedVideo);
      }
    }
    if (mounted) setState(() => _busy = _away = false);
    unawaited(_open());
  }

  static Future<String?> _gallery() async =>
      (await ImagePicker().pickVideo(source: ImageSource.gallery))?.path;

  /// Checks the video, then hands over to the preview.
  Future<void> _use(String path) async {
    final ReelDraft video;
    try {
      video = await widget.check(path, await _limits);
    } on ReelVideoRejected catch (rejected) {
      unawaited(_delete(path));
      if (mounted) _error(rejected.message);
      return;
    }
    if (!mounted) return;
    _away = true;
    await _camera.close();
    if (!mounted) return;
    final draft = await Navigator.of(context).push<ReelDraft>(
      MaterialPageRoute(builder: (_) => ReelPreviewScreen(video: video)),
    );
    _away = false;
    if (draft == null) {
      unawaited(_delete(path));
    } else if (mounted) {
      Navigator.of(context).pop(draft);
    }
  }

  /// Always a temporary copy, never the user's own file.
  static Future<void> _delete(String path) async {
    try {
      await File(path).delete();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final elapsed = _recorded.elapsed;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_camera.isOpen)
            _camera.preview()
          else if (_unavailable)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Text(
                  l10n.reelCameraUnavailable,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70, fontSize: 16),
                ),
              ),
            )
          else
            const Center(child: TravibeLoadingIndicator()),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      BackButtonWidget.close(enabled: !_recording),
                      if (_recording)
                        Text(
                          '${elapsed.inMinutes}:'
                          '${(elapsed.inSeconds % 60).toString().padLeft(2, '0')}',
                          key: const ValueKey('reel-record-time'),
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      const SizedBox.square(dimension: BackButtonWidget.size),
                    ],
                  ),
                  const Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      ReelGlassButton(
                        key: const ValueKey('reel-gallery'),
                        icon: 'interactions/gallery.svg',
                        tooltip: l10n.chooseVideoFromGallery,
                        onTap: _busy || _recording ? null : _pick,
                      ),
                      _RecordButton(
                        recording: _recording,
                        progress:
                            elapsed.inMilliseconds /
                            _maxDuration.inMilliseconds,
                        onTap: _busy || !_camera.isOpen
                            ? null
                            : _toggleRecording,
                      ),
                      if (_camera.canSwitch)
                        IconButton.filledTonal(
                          key: const ValueKey('reel-switch-camera'),
                          tooltip: l10n.switchCamera,
                          onPressed: _busy || _recording ? null : _switch,
                          icon: const Icon(
                            Icons.cameraswitch_outlined,
                            color: Colors.white,
                          ),
                          style: IconButton.styleFrom(
                            backgroundColor: const Color(0xA61F1F1F),
                            fixedSize: const Size.square(BackButtonWidget.size),
                          ),
                        )
                      else
                        const SizedBox.square(dimension: BackButtonWidget.size),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecordButton extends StatelessWidget {
  const _RecordButton({
    required this.recording,
    required this.progress,
    required this.onTap,
  });
  final bool recording;
  final double progress;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onTap != null,
    label: recording ? context.l10n.stopRecording : context.l10n.startRecording,
    child: GestureDetector(
      key: const ValueKey('reel-record'),
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null && !recording ? .4 : 1,
        child: SizedBox.square(
          dimension: 76,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox.square(
                dimension: 72,
                child: CircularProgressIndicator(
                  value: recording ? progress.clamp(0.0, 1.0) : 0,
                  strokeWidth: 4,
                  color: DarkColors.primaryColor,
                  backgroundColor: Colors.white,
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: recording ? 28 : 58,
                height: recording ? 28 : 58,
                decoration: BoxDecoration(
                  color: DarkColors.primaryColor,
                  borderRadius: BorderRadius.circular(recording ? 8 : 29),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
