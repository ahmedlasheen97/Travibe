import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:travibe/core/datasource/remotedata/api_service.dart';
import 'package:travibe/core/media/app_image_cache.dart';

/// Runs before every test file:
/// - widget tests use plain `NetworkImage` (faked through `HttpOverrides`),
///   since the disk cache needs platform plugins;
/// - shared GET dedupe state never leaks from one test into the next.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  AppImageCache.enabled = false;
  setUp(ApiService.resetSharedRequests);
  await testMain();
}
