import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/datasource/remotedata/request_log.dart';

/// Disk cache for remote images (posts, avatars, stories, chat media).
///
/// Every network image goes through [appNetworkImage] so photos survive app
/// restarts instead of being downloaded on each launch. The cache is emptied
/// whenever the session ends, so one account's (possibly private) photos never
/// stay on disk for the next.
class AppImageCache {
  AppImageCache._();

  static const cacheKey = 'travibeImages';

  /// About 200 MB at ~200 KB per feed photo; flutter_cache_manager limits by
  /// file count, not bytes.
  static const maxObjects = 1000;
  static const stalePeriod = Duration(days: 7);

  /// False in widget tests (see `test/flutter_test_config.dart`), where the
  /// platform plugins behind the disk cache are unavailable.
  static bool enabled = true;

  static BaseCacheManager? _manager;

  static BaseCacheManager get manager => _manager ??= CacheManager(
    Config(
      cacheKey,
      stalePeriod: stalePeriod,
      maxNrOfCacheObjects: maxObjects,
      fileService: RequestLog.enabled
          ? _LoggedFileService()
          : HttpFileService(),
    ),
  );

  @visibleForTesting
  static set manager(BaseCacheManager? value) => _manager = value;

  /// Empties the disk cache and Flutter's decoded-image memory cache.
  static Future<void> clear() async {
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
    if (!enabled) return;
    try {
      await manager.emptyCache();
    } catch (_) {
      // Best effort: a missing cache directory is already empty.
    }
  }

  static PreferencesManager? _session;
  static bool _hadSession = false;

  /// Clears the cache whenever the session ends (logout, account deletion,
  /// or a 401 that signs the user out).
  static void attachToSession([PreferencesManager? preferences]) {
    _session?.removeListener(_sessionChanged);
    final session = _session = preferences ?? PreferencesManager();
    _hadSession = session.hasSession;
    session.addListener(_sessionChanged);
  }

  @visibleForTesting
  static void detachFromSession() {
    _session?.removeListener(_sessionChanged);
    _session = null;
  }

  static void _sessionChanged() {
    final has = _session?.hasSession ?? false;
    if (_hadSession && !has) unawaited(clear());
    _hadSession = has;
  }
}

/// The provider for a remote image: disk-cached in the app, a plain
/// [NetworkImage] when [AppImageCache.enabled] is false.
ImageProvider appNetworkImage(String url) => AppImageCache.enabled
    ? CachedNetworkImageProvider(url, cacheManager: AppImageCache.manager)
    : NetworkImage(url);

/// Counts real image downloads (cache misses) for `TRAVIBE_REQUEST_LOG`.
class _LoggedFileService extends HttpFileService {
  @override
  Future<FileServiceResponse> get(String url, {Map<String, String>? headers}) {
    RequestLog.imageDownload(url);
    return super.get(url, headers: headers);
  }
}
