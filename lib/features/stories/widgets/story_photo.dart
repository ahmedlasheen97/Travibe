import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// Landscape and square photos are shown whole over a blurred copy; portrait
/// ones fill the story frame.
bool storyPhotoIsWide(num width, num height) => width >= height;

/// Size of the blurred copy. It is only ever drawn scaled up.
const _backdropWidth = 90.0;
const _backdropSigma = 5.0;

/// A small blurred, slightly darkened copy of [photo] with the shape of
/// [frame], filling it like `BoxFit.cover`. Drawn once, so showing it costs no
/// blur per frame. The caller disposes it.
Future<ui.Image> renderStoryBackdrop(ui.Image photo, Size frame) async {
  final size = Size(
    _backdropWidth,
    (_backdropWidth * frame.height / frame.width).clamp(1, 400),
  ).ceil();
  // Bleeds over the edges, so the blur never fades to black there.
  final target = (Offset.zero & size).inflate(_backdropSigma * 3);
  final source = Size(photo.width.toDouble(), photo.height.toDouble());
  final fitted = applyBoxFit(BoxFit.cover, source, target.size);
  final recorder = ui.PictureRecorder();
  Canvas(recorder)
    ..drawImageRect(
      photo,
      Alignment.center.inscribe(fitted.source, Offset.zero & source),
      target,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..imageFilter = ui.ImageFilter.blur(
          sigmaX: _backdropSigma,
          sigmaY: _backdropSigma,
          tileMode: TileMode.clamp,
        ),
    )
    ..drawRect(target, Paint()..color = const Color(0x40000000));
  final picture = recorder.endRecording();
  try {
    return await picture.toImage(size.width.toInt(), size.height.toInt());
  } finally {
    picture.dispose();
  }
}

extension on Size {
  Size ceil() => Size(width.ceilToDouble(), height.ceilToDouble());
}

/// The photo of a Story, in the editor and the viewer.
class StoryPhoto extends StatefulWidget {
  const StoryPhoto({
    super.key,
    required this.image,
    this.photoKey,
    this.keepSides = false,
    this.gaplessPlayback = false,
    this.frameBuilder,
    this.errorBuilder,
  });
  final ImageProvider image;

  /// Key of the [Image] itself.
  final Key? photoKey;

  /// Also show a portrait photo whole when filling the frame would crop its
  /// sides: a story made on a phone with a wider screen, whose wide photo is
  /// already part of the uploaded picture.
  final bool keepSides;
  final bool gaplessPlayback;
  final ImageFrameBuilder? frameBuilder;
  final ImageErrorWidgetBuilder? errorBuilder;

  @override
  State<StoryPhoto> createState() => _StoryPhotoState();
}

class _StoryPhotoState extends State<StoryPhoto> {
  ImageStream? _stream;
  late final _listener = ImageStreamListener(_loaded, onError: (_, _) {});
  ui.Image? _photo, _backdrop;
  Size? _frame, _backdropFrame;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(StoryPhoto old) {
    super.didUpdateWidget(old);
    if (old.image != widget.image) {
      _clear();
      _resolve();
    }
  }

  void _resolve() {
    final stream = widget.image.resolve(createLocalImageConfiguration(context));
    if (stream.key == _stream?.key) return;
    _stream?.removeListener(_listener);
    _stream = stream..addListener(_listener);
  }

  void _loaded(ImageInfo info, bool synchronous) {
    if (_photo != null) return info.dispose();
    _photo = info.image.clone();
    info.dispose();
    if (synchronous) return;
    setState(() {});
  }

  void _clear() {
    _photo?.dispose();
    _backdrop?.dispose();
    _photo = _backdrop = null;
    _backdropFrame = null;
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    _clear();
    super.dispose();
  }

  bool _fits(Size frame) {
    final photo = _photo;
    if (photo == null || frame.isEmpty) return false;
    return storyPhotoIsWide(photo.width, photo.height) ||
        // Rounding of the uploaded size is not a crop.
        widget.keepSides &&
            photo.width / photo.height > frame.width / frame.height * 1.01;
  }

  Future<void> _renderBackdrop(Size frame) async {
    if (_backdropFrame == frame) return;
    _backdropFrame = frame;
    final photo = _photo!.clone();
    ui.Image? backdrop;
    try {
      backdrop = await renderStoryBackdrop(photo, frame);
    } catch (_) {
      return; // The photo itself still shows, on black.
    } finally {
      photo.dispose();
    }
    if (!mounted || _backdropFrame != frame) return backdrop.dispose();
    setState(() {
      _backdrop?.dispose();
      _backdrop = backdrop;
    });
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final frame = _frame = constraints.biggest;
      final fits = _fits(frame);
      if (fits) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _photo != null && _frame == frame) {
            unawaited(_renderBackdrop(frame));
          }
        });
      }
      return Stack(
        fit: StackFit.expand,
        children: [
          if (fits && _backdrop != null)
            RawImage(
              key: const ValueKey('story-photo-backdrop'),
              image: _backdrop,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.medium,
            ),
          Image(
            key: widget.photoKey,
            image: widget.image,
            fit: fits ? BoxFit.contain : BoxFit.cover,
            gaplessPlayback: widget.gaplessPlayback,
            frameBuilder: widget.frameBuilder,
            errorBuilder: widget.errorBuilder,
          ),
        ],
      );
    },
  );
}
