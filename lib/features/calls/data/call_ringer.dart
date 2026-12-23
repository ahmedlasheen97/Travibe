import 'dart:async';

import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';

/// In-app ringing sounds. The tones are generated placeholders
/// (assets/sounds/); replace the files to change them.
abstract interface class CallRinger {
  /// Someone is calling: ringtone and vibration.
  Future<void> incoming();

  /// The other phone is ringing.
  Future<void> outgoing();
  Future<void> stop();
  Future<void> dispose();
}

class ToneCallRinger implements CallRinger {
  AudioPlayer? _player;
  Timer? _buzz;
  int _generation = 0;

  Future<void> _loop(String asset, double volume) async {
    await stop();
    final generation = _generation;
    try {
      final player = _player ??= AudioPlayer();
      await player.setAsset(asset);
      if (generation != _generation) return;
      await player.setLoopMode(LoopMode.one);
      await player.setVolume(volume);
      if (generation != _generation) return;
      unawaited(player.play().catchError((Object _) {}));
    } catch (_) {
      // A missing tone must never break the call.
    }
  }

  @override
  Future<void> incoming() async {
    final loop = _loop('assets/sounds/call_ringtone.wav', 1);
    _buzz = Timer.periodic(
      const Duration(seconds: 2),
      (_) => unawaited(HapticFeedback.vibrate()),
    );
    await loop;
  }

  @override
  Future<void> outgoing() => _loop('assets/sounds/call_ringback.wav', .35);

  @override
  Future<void> stop() async {
    _generation++;
    _buzz?.cancel();
    _buzz = null;
    try {
      await _player?.stop();
    } catch (_) {}
  }

  @override
  Future<void> dispose() async {
    await stop();
    try {
      await _player?.dispose();
    } catch (_) {}
    _player = null;
  }
}
