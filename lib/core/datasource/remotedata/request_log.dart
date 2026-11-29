import 'package:flutter/foundation.dart';

/// Debug-only request counter for measuring how many calls a screen makes.
/// Off unless the app runs with `--dart-define=TRAVIBE_REQUEST_LOG=true`;
/// prints e.g. `[req 7] GET feed/explore` and `[img 3] GET https://...`.
abstract final class RequestLog {
  static const enabled =
      kDebugMode && bool.fromEnvironment('TRAVIBE_REQUEST_LOG');

  static int api = 0, images = 0;

  static void apiRequest(String method, String path) {
    if (enabled) debugPrint('[req ${++api}] $method $path');
  }

  static void imageDownload(String url) {
    if (enabled) debugPrint('[img ${++images}] GET $url');
  }
}
