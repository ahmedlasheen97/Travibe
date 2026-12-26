import 'dart:io';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:travibe/core/media/media_upload_service.dart';
import 'package:travibe/features/reels/data/reel_upload_session.dart';

/// Storage refused a part's link: it expired, or the upload was finalized.
class ReelLinkRefused implements Exception {
  const ReelLinkRefused();
}

/// Sends the missing parts of a reel straight from disk, so the video is
/// never held in memory. Uses the signed-storage client: no bearer token.
class ReelPartUploader {
  ReelPartUploader({
    HttpClientAdapter? adapter,
    Future<void> Function(Duration)? wait,
    this.parallel = 3,
    this.attempts = 3,
  }) : _storage = createSignedStorageClient(adapter: adapter),
       _wait = wait ?? Future<void>.delayed;
  final Dio _storage;
  final Future<void> Function(Duration) _wait;
  final int parallel, attempts;

  void close() => _storage.close(force: true);

  /// [onProgress] gets the bytes sent so far, finished parts included.
  /// Throws [ReelLinkRefused] or the last [DioException].
  Future<void> upload(
    File file, {
    required int size,
    required ReelUploadSession session,
    required Set<int> done,
    required CancelToken cancel,
    required void Function(int bytes) onProgress,
    required void Function(int part) onPartDone,
  }) async {
    int lengthOf(int part) =>
        math.min(session.partSize, size - part * session.partSize);
    final sent = <int, int>{for (final part in done) part: lengthOf(part)};
    void report() => onProgress(sent.values.fold(0, (sum, n) => sum + n));
    report();

    final waiting = [
      for (var part = 0; part < session.partUrls.length; part++)
        if (!done.contains(part)) part,
    ];
    Object? failure;
    StackTrace? trace;

    Future<void> worker() async {
      while (waiting.isNotEmpty && failure == null && !cancel.isCancelled) {
        final part = waiting.removeAt(0);
        try {
          await _put(
            file,
            url: session.partUrls[part],
            start: part * session.partSize,
            length: lengthOf(part),
            cancel: cancel,
            onSent: (bytes) {
              sent[part] = bytes;
              report();
            },
          );
          sent[part] = lengthOf(part);
          report();
          onPartDone(part);
        } catch (error, stack) {
          failure ??= error;
          trace ??= stack;
        }
      }
    }

    await Future.wait([for (var i = 0; i < parallel; i++) worker()]);
    if (failure != null) Error.throwWithStackTrace(failure!, trace!);
  }

  Future<void> _put(
    File file, {
    required String url,
    required int start,
    required int length,
    required CancelToken cancel,
    required void Function(int) onSent,
  }) async {
    for (var attempt = 1; ; attempt++) {
      try {
        await _storage.put<String>(
          url,
          data: file.openRead(start, start + length),
          cancelToken: cancel,
          onSendProgress: (sent, _) => onSent(math.min(sent, length)),
          options: Options(
            headers: {Headers.contentLengthHeader: length},
            sendTimeout: storageSendTimeout(length),
            responseType: ResponseType.plain,
            followRedirects: false,
            validateStatus: (status) => status == 200,
          ),
        );
        return;
      } on DioException catch (error) {
        final status = error.response?.statusCode;
        if (status == 401 || status == 403 || status == 410) {
          throw const ReelLinkRefused();
        }
        if (cancel.isCancelled || attempt >= attempts) rethrow;
        onSent(0);
        await _wait(Duration(seconds: attempt * 2));
      }
    }
  }
}
