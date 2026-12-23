import 'package:dio/dio.dart';

/// Saves a viewed image or video to the device gallery.
abstract interface class MediaSaver {
  Future<void> save(
    Uri url, {
    required CancelToken cancel,
    required bool Function() isActive,
  });

  Future<void> saveVideo(
    Uri url, {
    required CancelToken cancel,
    required bool Function() isActive,
  });

  void dispose();
}
