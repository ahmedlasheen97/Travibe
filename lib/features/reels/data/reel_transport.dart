import 'dart:async';
import 'dart:io';

import 'package:background_downloader/background_downloader.dart';
import 'package:travibe/features/reels/data/reel_upload_job.dart';

enum ReelPartOutcome {
  sent,

  /// The link expired, or the upload was finalized.
  refused,
  failed,
}

/// Progress of one part, or its end when [outcome] is set.
class ReelPartEvent {
  const ReelPartEvent(
    this.mediaId,
    this.part, {
    this.progress = 0,
    this.outcome,
  });
  final int mediaId, part;

  /// 0..1
  final double progress;
  final ReelPartOutcome? outcome;
}

/// Sends the parts of a reel to signed storage, also while the app is closed.
abstract class ReelTransport {
  Stream<ReelPartEvent> get events;

  /// Reports what ended while the app was closed. Safe to call again.
  Future<void> start();

  /// Parts of this upload that are still queued or being sent.
  Future<Set<int>> active(int mediaId);

  /// Queues [parts]; false when the system refused one.
  Future<bool> send(ReelUploadJob job, File video, Iterable<int> parts);
  Future<void> cancel(int mediaId);
  Future<void> cancelAll();
  void close();
}

/// `background_downloader`: URLSession on iOS, WorkManager on Android. The
/// links are the only secret it gets: never the bearer token, because it saves
/// its tasks in plain app storage.
class BackgroundReelTransport implements ReelTransport {
  static const _group = 'reels';
  final _events = StreamController<ReelPartEvent>.broadcast();
  Future<void>? _started;

  /// Canceled here: their late events must not count for the new tasks of the
  /// same parts.
  final _canceled = <String>{};

  @override
  Stream<ReelPartEvent> get events => _events.stream;

  /// [stamp] keeps a part that is queued again apart from its canceled task.
  static String _taskId(int mediaId, int part, int stamp) =>
      'reel-$mediaId-$part-$stamp';
  static (int, int)? _parse(String taskId) {
    final ids = taskId.split('-');
    if (ids.length != 4 || ids.first != 'reel') return null;
    final mediaId = int.tryParse(ids[1]), part = int.tryParse(ids[2]);
    return mediaId == null || part == null ? null : (mediaId, part);
  }

  @override
  Future<void> start() => _started ??= _start();

  Future<void> _start() async {
    final downloader = FileDownloader()
      ..registerCallbacks(
        group: _group,
        taskStatusCallback: _onStatus,
        taskProgressCallback: _onProgress,
      );
    await downloader.start(doTrackTasks: false);
  }

  void _emit(Task task, {double progress = 0, ReelPartOutcome? outcome}) {
    if (_events.isClosed) return;
    if (_parse(task.taskId) case (final mediaId, final part)) {
      _events.add(
        ReelPartEvent(mediaId, part, progress: progress, outcome: outcome),
      );
    }
  }

  void _onProgress(TaskProgressUpdate update) {
    if (_canceled.contains(update.task.taskId)) return;
    // Negative values are states, reported by [_onStatus].
    if (update.progress >= 0) _emit(update.task, progress: update.progress);
  }

  void _onStatus(TaskStatusUpdate update) {
    final code = switch (update.exception) {
      TaskHttpException(:final httpResponseCode) => httpResponseCode,
      _ => update.responseStatusCode,
    };
    final outcome = switch (update.status) {
      TaskStatus.complete => ReelPartOutcome.sent,
      _ when !update.status.isFinalState => null,
      _ when const {401, 403, 410}.contains(code) => ReelPartOutcome.refused,
      // Also `canceled`: iOS does that when the user swipes the app away.
      _ => ReelPartOutcome.failed,
    };
    // A canceled part may still have arrived.
    if (outcome == null ||
        outcome != ReelPartOutcome.sent &&
            _canceled.contains(update.task.taskId)) {
      return;
    }
    _emit(update.task, outcome: outcome);
  }

  @override
  Future<Set<int>> active(int mediaId) async => {
    for (final id in await _tasks(mediaId)) _parse(id)!.$2,
  };

  Future<List<String>> _tasks(int mediaId) async => [
    for (final id in await FileDownloader().allTaskIds(group: _group))
      if (_parse(id)?.$1 == mediaId && !_canceled.contains(id)) id,
  ];

  @override
  Future<bool> send(ReelUploadJob job, File video, Iterable<int> parts) async {
    final session = job.session!;
    final (base, directory, filename) = await Task.split(file: video);
    final stamp = DateTime.now().microsecondsSinceEpoch;
    UploadTask task(int part) {
      final start = part * session.partSize;
      return UploadTask(
        taskId: _taskId(session.mediaId, part, stamp),
        url: session.partUrls[part],
        baseDirectory: base,
        directory: directory,
        filename: filename,
        group: _group,
        httpRequestMethod: 'PUT',
        post: 'binary',
        mimeType: job.draft.contentType,
        headers: {
          // Picks the bytes to send; the package does not forward it.
          'Range': 'bytes=$start-${start + job.lengthOf(part) - 1}',
          // Empty: do not send this header.
          'Content-Disposition': '',
        },
        updates: Updates.statusAndProgress,
        // The system holds the part, or stops it, while there is no Wi-Fi.
        requiresWiFi: job.draft.wifiOnly,
        retries: 3,
      );
    }

    // Together: a large video has hundreds of parts, and the app may be
    // suspended at any moment.
    final queued = await FileDownloader().enqueueAll([
      for (final part in parts) task(part),
    ]);
    return !queued.contains(false);
  }

  @override
  Future<void> cancel(int mediaId) async {
    final tasks = await _tasks(mediaId);
    if (tasks.isEmpty) return;
    _canceled.addAll(tasks);
    await FileDownloader().cancelTasksWithIds(tasks);
  }

  @override
  Future<void> cancelAll() => FileDownloader().cancelAll(group: _group);

  @override
  void close() => unawaited(_events.close());
}
