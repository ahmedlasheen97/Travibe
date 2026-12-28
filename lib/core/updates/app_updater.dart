import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/updates/play_updates.dart';

/// Decides when Google Play may offer a new version. Any failure is ignored:
/// an update must never get in the way of the app.
class AppUpdater {
  AppUpdater({
    required this.canShow,
    PlayUpdates? play,
    PreferencesManager? preferences,
    DateTime Function()? clock,
  }) : _play = play ?? const GooglePlayUpdates(),
       _preferences = preferences ?? PreferencesManager(),
       _clock = clock ?? DateTime.now;

  /// From this priority on, Google's full-screen update opens.
  static const forcedPriority = 4;
  static const _askedKey = '${PreferencesManager.appUpdatePrefix}asked_on';
  static const _forcedKey = '${PreferencesManager.appUpdatePrefix}forced';

  final PlayUpdates _play;
  final PreferencesManager _preferences;
  final DateTime Function() _clock;

  /// False in the background or during a call.
  final bool Function() canShow;

  /// An update is downloaded and waits for a restart.
  final ready = ValueNotifier(false);

  bool _offered = false, _downloading = false;
  bool _checking = false, _disposed = false;

  /// Runs when Home opens, when the app returns and when a call ends. It asks
  /// Play once; after that only while a download is running.
  Future<void> check() async {
    if (_disposed || _checking || ready.value || !canShow()) return;
    if (_offered && !_downloading) return;
    _checking = true;
    try {
      if (!_offered && !await _play.isSupported()) {
        _offered = true;
        return;
      }
      final update = await _play.check();
      // Tried again when the app is back or the call is over.
      if (_disposed || !canShow()) return;
      if (update.downloaded) {
        ready.value = true;
      } else if (!_offered) {
        _offered = true;
        await _offer(update);
      }
    } catch (_) {
      _offered = true;
    } finally {
      _checking = false;
    }
  }

  Future<void> _offer(PlayUpdate update) async {
    final version = '${update.versionCode}';
    final forced = update.available
        ? update.priority >= forcedPriority
        // Play gives no priority for an update already started.
        : update.inProgress && _preferences.getString(_forcedKey) == version;
    if (forced && update.immediateAllowed) {
      await _preferences.setString(_forcedKey, version);
      unawaited(_play.updateNow().catchError((_) {}));
    } else if (update.inProgress) {
      _downloading = true;
    } else if (update.available && update.flexibleAllowed) {
      final now = _clock();
      final today = '${now.year}-${now.month}-${now.day}';
      if (_preferences.getString(_askedKey) == today) return;
      await _preferences.setString(_askedKey, today);
      unawaited(_download());
    }
  }

  Future<void> _download() async {
    _downloading = true;
    var done = false;
    try {
      done = await _play.download();
    } catch (_) {}
    _downloading = false;
    if (done && !_disposed) ready.value = true;
  }

  /// The user tapped Restart.
  Future<void> restart() async {
    ready.value = false;
    try {
      await _play.install();
    } catch (_) {}
  }

  void dispose() {
    _disposed = true;
    ready.dispose();
  }
}
