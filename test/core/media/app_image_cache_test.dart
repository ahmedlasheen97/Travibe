import 'dart:async';
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/media/app_image_cache.dart';
import 'package:travibe/core/widgets/display_sized_image.dart';

/// 40×20 PNG, so display-size decoding is observable.
final _png = Uint8List.fromList(
  img.encodePng(img.Image(width: 40, height: 20)),
);

class _Downloads extends FileService {
  int calls = 0;
  int failNext = 0;

  @override
  Future<FileServiceResponse> get(
    String url, {
    Map<String, String>? headers,
  }) async {
    calls++;
    if (failNext > 0) {
      failNext--;
      return _Response(404, const []);
    }
    return _Response(200, _png);
  }
}

class _Response implements FileServiceResponse {
  _Response(this.statusCode, this.bytes);
  @override
  final int statusCode;
  final List<int> bytes;
  @override
  Stream<List<int>> get content => Stream.value(bytes);
  @override
  int? get contentLength => bytes.length;
  @override
  DateTime get validTill => DateTime.now().add(const Duration(days: 7));
  @override
  String? get eTag => null;
  @override
  String get fileExtension => '.png';
}

/// In-memory cache index (the app uses sqflite).
class _MemoryRepo implements CacheInfoRepository {
  final _objects = <String, CacheObject>{};
  int _id = 0;

  @override
  Future<bool> exists() async => true;
  @override
  Future<bool> open() async => true;
  @override
  Future<bool> close() async => true;
  @override
  Future<void> deleteDataFile() async {}
  @override
  Future<CacheObject?> get(String key) async => _objects[key];
  @override
  Future<CacheObject> insert(
    CacheObject cacheObject, {
    bool setTouchedToNow = true,
  }) async {
    final stored = cacheObject.copyWith(id: cacheObject.id ?? ++_id);
    _objects[stored.key] = stored;
    return stored;
  }

  @override
  Future<int> update(
    CacheObject cacheObject, {
    bool setTouchedToNow = true,
  }) async {
    _objects[cacheObject.key] = cacheObject;
    return 1;
  }

  @override
  Future<dynamic> updateOrInsert(CacheObject cacheObject) =>
      cacheObject.id == null ? insert(cacheObject) : update(cacheObject);
  @override
  Future<int> delete(int id) => deleteAll([id]);
  @override
  Future<int> deleteAll(Iterable<int> ids) async {
    final before = _objects.length;
    _objects.removeWhere((_, object) => ids.contains(object.id));
    return before - _objects.length;
  }

  @override
  Future<List<CacheObject>> getAllObjects() async => _objects.values.toList();
  @override
  Future<List<CacheObject>> getObjectsOverCapacity(int capacity) async => [];
  @override
  Future<List<CacheObject>> getOldObjects(Duration maxAge) async => [];
}

Future<ImageInfo> _resolve(ImageProvider provider) {
  final done = Completer<ImageInfo>();
  final stream = provider.resolve(ImageConfiguration.empty);
  late final ImageStreamListener listener;
  listener = ImageStreamListener(
    (info, _) {
      stream.removeListener(listener);
      if (!done.isCompleted) done.complete(info);
    },
    onError: (error, _) {
      stream.removeListener(listener);
      if (!done.isCompleted) done.completeError(error);
    },
  );
  stream.addListener(listener);
  return done.future;
}

void _clearMemory() => PaintingBinding.instance.imageCache
  ..clear()
  ..clearLiveImages();

void main() {
  late _Downloads downloads;
  const url = 'https://cdn.example.com/photo.png';

  setUp(() {
    downloads = _Downloads();
    AppImageCache.enabled = true;
    AppImageCache.manager = CacheManager(
      Config(
        'test-images',
        repo: _MemoryRepo(),
        fileSystem: MemoryCacheSystem(),
        fileService: downloads,
      ),
    );
    _clearMemory();
  });

  tearDown(() {
    AppImageCache.detachFromSession();
    AppImageCache.manager = null;
    AppImageCache.enabled = false;
    _clearMemory();
  });

  test('appNetworkImage is a plain NetworkImage when the cache is off', () {
    AppImageCache.enabled = false;
    expect(appNetworkImage(url), isA<NetworkImage>());
    AppImageCache.enabled = true;
    expect(appNetworkImage(url), isA<CachedNetworkImageProvider>());
  });

  test('the cache limits are about 200 MB for 7 days', () {
    expect(AppImageCache.stalePeriod, const Duration(days: 7));
    expect(AppImageCache.maxObjects, 1000);
  });

  testWidgets('a second load after memory eviction reads from disk', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final first = await _resolve(appNetworkImage(url));
      expect(first.image.width, 40);
      _clearMemory(); // Like an app restart: decoded images are gone.
      final second = await _resolve(appNetworkImage(url));
      expect(second.image.width, 40);
    });
    expect(downloads.calls, 1);
  });

  testWidgets('DisplaySizedImage still decodes cached images at display size', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final info = await _resolve(
        DisplaySizedImage(appNetworkImage(url), width: 10, height: 5),
      );
      expect(info.image.width, 10);
      expect(info.image.height, 5);
    });
  });

  testWidgets('a failed download is not cached; evict and retry reloads', (
    tester,
  ) async {
    downloads.failNext = 1;
    await tester.runAsync(() async {
      final image = appNetworkImage(url);
      await expectLater(_resolve(image), throwsA(anything));
      await image.evict(); // What RetryingPostImage does on a retry signal.
      final info = await _resolve(image);
      expect(info.image.width, 40);
    });
    expect(downloads.calls, 2);
  });

  testWidgets('ending the session empties the disk cache', (tester) async {
    SharedPreferences.setMockInitialValues({'_token': 'token-a'});
    final prefs = PreferencesManager();
    await prefs.init();
    await prefs.saveToken('token-a');
    AppImageCache.attachToSession(prefs);
    await tester.runAsync(() async {
      await _resolve(appNetworkImage(url));
      await prefs.clearSession();
      // clear() runs unawaited from the session listener.
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await _resolve(appNetworkImage(url));
    });
    expect(downloads.calls, 2);
  });
}
