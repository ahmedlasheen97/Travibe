import 'dart:async';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travibe/core/datasource/remotedata/api_service.dart';
import 'package:travibe/core/media/app_image_cache.dart';

/// Runs before every test file:
/// - widget tests use plain `NetworkImage` (faked through `HttpOverrides`),
///   since the disk cache needs platform plugins;
/// - shared GET dedupe state never leaks from one test into the next;
/// - every test starts with an empty in-memory Keychain/Keystore (seed a
///   token via SharedPreferences `_token`; `init()` migrates it).
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  AppImageCache.enabled = false;
  setUp(ApiService.resetSharedRequests);
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));
  await testMain();
}
