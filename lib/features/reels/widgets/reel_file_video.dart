import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:travibe/core/widgets/travibe_loading_indicator.dart';
import 'package:video_player/video_player.dart';

/// A video on this phone, filling its box: looping, or its first frame when
/// [play] is false.
class ReelFileVideo extends StatefulWidget {
  const ReelFileVideo({super.key, required this.path, this.play = true});
  final String path;
  final bool play;

  @override
  State<ReelFileVideo> createState() => _ReelFileVideoState();
}

class _ReelFileVideoState extends State<ReelFileVideo> {
  late final _video = VideoPlayerController.file(File(widget.path));
  bool _onScreen = true;

  @override
  void initState() {
    super.initState();
    unawaited(_start());
  }

  Future<void> _start() async {
    try {
      await _video.initialize();
      if (!mounted) return;
      await _video.setLooping(true);
      if (!mounted) return;
      setState(() {});
      _sync();
    } catch (_) {
      // The file was checked before; an empty box is enough here.
    }
  }

  void _sync() {
    if (!_video.value.isInitialized) return;
    unawaited(widget.play && _onScreen ? _video.play() : _video.pause());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Quiet while the New Reel form covers the preview.
    _onScreen = TickerMode.valuesOf(context).enabled;
    _sync();
  }

  @override
  void dispose() {
    unawaited(_video.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_video.value.isInitialized) {
      return const Center(child: TravibeLoadingIndicator(size: 32));
    }
    final size = _video.value.size;
    return FittedBox(
      fit: _video.value.aspectRatio < .8 ? BoxFit.cover : BoxFit.contain,
      clipBehavior: Clip.hardEdge,
      child: SizedBox(
        width: size.width > 0 ? size.width : 9,
        height: size.height > 0 ? size.height : 16,
        child: VideoPlayer(_video),
      ),
    );
  }
}
