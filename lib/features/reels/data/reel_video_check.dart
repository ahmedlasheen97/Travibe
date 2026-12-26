import 'dart:io';

import 'package:travibe/features/reels/data/reel_limits.dart';
import 'package:travibe/features/reels/data/reel_upload_job.dart';
import 'package:travibe/l10n/l10n.dart';
import 'package:video_player/video_player.dart';

/// The video can't become a reel; [message] says why.
class ReelVideoRejected implements Exception {
  const ReelVideoRejected(this.message);
  final String message;
}

/// Checks type, size and length on the phone, before anything is uploaded.
class ReelVideoCheck {
  const ReelVideoCheck({this.durationOf = _durationOf});
  final Future<Duration> Function(File file) durationOf;

  Future<ReelDraft> call(String path, ReelLimits limits) async {
    final file = File(path);
    final String? type;
    final int size;
    try {
      size = await file.length();
      type = await _contentType(file);
    } on FileSystemException {
      throw ReelVideoRejected(L10n.current.reelVideoGone);
    }
    if (type == null || size == 0) {
      throw ReelVideoRejected(L10n.current.reelUnsupportedVideo);
    }
    if (size > limits.maxBytes) {
      throw ReelVideoRejected(L10n.current.reelTooLarge(limits.sizeLabel));
    }
    final Duration duration;
    try {
      duration = await durationOf(file);
    } catch (_) {
      throw ReelVideoRejected(L10n.current.reelUnsupportedVideo);
    }
    if (duration <= Duration.zero) {
      throw ReelVideoRejected(L10n.current.reelUnsupportedVideo);
    }
    if (duration > limits.maxDuration) {
      throw ReelVideoRejected(
        L10n.current.reelTooLong(limits.maxDuration.inSeconds),
      );
    }
    final extension = switch (type) {
      'video/quicktime' => 'mov',
      'video/webm' => 'webm',
      _ => 'mp4',
    };
    return ReelDraft(
      path: path,
      // Never the original name: it can hold personal details.
      filename: 'reel-${DateTime.now().millisecondsSinceEpoch}.$extension',
      contentType: type,
      size: size,
    );
  }

  /// From the file's own header; a picker's file extension is not reliable.
  static Future<String?> _contentType(File file) async {
    final bytes = <int>[
      await for (final chunk in file.openRead(0, 64)) ...chunk,
    ];
    String ascii(int start, int end) => bytes.length < end
        ? ''
        : String.fromCharCodes(bytes.sublist(start, end));
    if (ascii(0, 4) == '\x1A\x45\xDF\xA3') {
      return String.fromCharCodes(bytes).contains('webm') ? 'video/webm' : null;
    }
    return switch (ascii(4, 8)) {
      'ftyp' => switch (ascii(8, 12)) {
        'qt  ' => 'video/quicktime',
        final brand when brand.startsWith('3g') => null,
        _ => 'video/mp4',
      },
      'moov' || 'mdat' || 'wide' => 'video/quicktime',
      _ => null,
    };
  }

  static Future<Duration> _durationOf(File file) async {
    final controller = VideoPlayerController.file(file);
    try {
      await controller.initialize();
      return controller.value.duration;
    } finally {
      await controller.dispose();
    }
  }
}
