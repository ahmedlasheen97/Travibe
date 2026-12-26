import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:travibe/features/home/data/post_model.dart';
import 'package:travibe/features/reels/data/reels_repo.dart';
import 'package:video_player/video_player.dart';

enum ReelPlayerStatus { loading, ready, failed }

/// One loaded reel.
class ReelPlayer {
  ReelPlayer._(this._reel);
  PostModel _reel;
  VideoPlayerController? _controller;
  ReelPlayerStatus _status = ReelPlayerStatus.loading;
  bool _renewed = false;
  Duration _resumeAt = Duration.zero;

  VideoPlayerController? get controller => _controller;
  ReelPlayerStatus get status => _status;
}

/// Plays the reel on screen and keeps its two neighbours loaded; every other
/// player is released. Only one reel ever plays.
class ReelPlayback extends ChangeNotifier {
  ReelPlayback({required this._renew}) {
    muted.addListener(_apply);
  }

  /// Loads the reel again: signed links expire after a few hours.
  final Future<PostModel> Function(String id) _renew;

  /// Shared by every reel screen until the app closes.
  static final muted = ValueNotifier(false);

  static const speeds = [.5, 1.0, 1.5, 2.0];

  final _players = <String, ReelPlayer>{};
  List<PostModel> _reels = const [];
  int _index = 0;
  bool _active = false, _paused = false, _disposed = false;
  double _speed = 1;

  String? get _currentId => _reels.isEmpty ? null : _reels[_index].id;
  ReelPlayer? playerOf(String id) => _players[id];

  /// Paused by the user, not by leaving the screen.
  bool get paused => _paused;
  double get speed => _speed;

  void show(List<PostModel> reels, int index) {
    if (_disposed) return;
    final before = _currentId;
    _reels = reels;
    _index = reels.isEmpty ? 0 : index.clamp(0, reels.length - 1);
    if (_currentId != before) _paused = false;
    _sync();
  }

  /// False while the reels are not on screen.
  void setActive(bool value) {
    if (_disposed || _active == value) return;
    _active = value;
    _sync();
  }

  void togglePaused() {
    if (_disposed) return;
    _paused = !_paused;
    _apply();
    notifyListeners();
  }

  void setSpeed(double value) {
    if (_disposed || _speed == value) return;
    _speed = value;
    _apply();
    notifyListeners();
  }

  void retry(String id) {
    final player = _players[id];
    if (_disposed || player == null || player._status != .failed) return;
    player._renewed = false;
    unawaited(_recover(player));
  }

  bool _gone(ReelPlayer player) =>
      _disposed || !identical(_players[player._reel.id], player);

  void _sync() {
    final window = {
      for (final i in [_index, _index + 1, _index - 1])
        if (i >= 0 && i < _reels.length) _reels[i].id: _reels[i],
    };
    for (final id in [..._players.keys]) {
      if (!window.containsKey(id)) _release(_players.remove(id)!);
    }
    // One neighbour at a time, and only once the current reel is loaded, so
    // preloading never competes with what is being watched.
    if (_active) {
      for (final MapEntry(key: id, value: reel) in window.entries) {
        final player = _players[id];
        if (player == null) unawaited(_load(_players[id] = ReelPlayer._(reel)));
        if (player == null || player._status == .loading) break;
      }
    }
    _apply();
    notifyListeners();
  }

  Future<void> _load(ReelPlayer player) async {
    final url = reelVideoUri(player._reel);
    if (url == null) return _recover(player);
    player._status = ReelPlayerStatus.loading;
    final controller = player._controller = VideoPlayerController.networkUrl(
      url,
      formatHint: VideoFormat.hls,
    );
    controller.addListener(() => _changed(player, controller));
    try {
      await controller.initialize();
      if (_gone(player) || !identical(player._controller, controller)) return;
      await controller.setLooping(true);
      if (player._resumeAt > Duration.zero) {
        await controller.seekTo(player._resumeAt);
      }
    } catch (_) {
      if (_gone(player) || !identical(player._controller, controller)) return;
      return _recover(player);
    }
    if (_gone(player) || !identical(player._controller, controller)) return;
    player._status = ReelPlayerStatus.ready;
    _sync();
  }

  void _changed(ReelPlayer player, VideoPlayerController controller) {
    if (_gone(player) ||
        !identical(player._controller, controller) ||
        player._status != ReelPlayerStatus.ready) {
      return;
    }
    final value = controller.value;
    if (value.hasError) {
      unawaited(_recover(player));
    } else if (value.position - player._resumeAt > const Duration(seconds: 1)) {
      // It plays, so a later failure may renew the links again.
      player._renewed = false;
    }
  }

  /// Any failure may be an expired link: ask for new ones once, then give up.
  Future<void> _recover(ReelPlayer player) async {
    final failed = player._controller;
    if (failed != null && failed.value.position > Duration.zero) {
      player._resumeAt = failed.value.position;
    }
    _release(player);
    if (player._renewed) return _fail(player);
    player
      .._renewed = true
      .._status = ReelPlayerStatus.loading;
    notifyListeners();
    try {
      final reel = await _renew(player._reel.id);
      if (_gone(player)) return;
      player._reel = reel;
    } catch (_) {
      if (!_gone(player)) _fail(player);
      return;
    }
    await _load(player);
  }

  void _fail(ReelPlayer player) {
    player._status = ReelPlayerStatus.failed;
    _sync();
  }

  void _apply() {
    for (final MapEntry(key: id, value: player) in _players.entries) {
      final controller = player._controller;
      if (controller == null || player._status != ReelPlayerStatus.ready) {
        continue;
      }
      final current = id == _currentId;
      final play = current && _active && !_paused;
      unawaited(
        _drive(() async {
          await controller.setVolume(muted.value ? 0 : 1);
          if (current) await controller.setPlaybackSpeed(_speed);
          if (play != controller.value.isPlaying) {
            await (play ? controller.play() : controller.pause());
          }
          // Swiping back starts a reel from its beginning.
          if (!current && controller.value.position > Duration.zero) {
            player._resumeAt = Duration.zero;
            await controller.seekTo(Duration.zero);
          }
        }),
      );
    }
  }

  /// A player released half-way through a command is not an error.
  static Future<void> _drive(Future<void> Function() command) async {
    try {
      await command();
    } catch (_) {}
  }

  static void _release(ReelPlayer player) {
    final controller = player._controller;
    player._controller = null;
    if (controller != null) unawaited(_drive(controller.dispose));
  }

  @override
  void dispose() {
    _disposed = true;
    muted.removeListener(_apply);
    _players.values.forEach(_release);
    _players.clear();
    super.dispose();
  }
}
