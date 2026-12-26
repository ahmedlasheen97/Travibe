import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/core/media/media_upload_model.dart';
import 'package:travibe/features/home/data/post_model.dart';
import 'package:travibe/features/reels/data/reel_job_store.dart';
import 'package:travibe/features/reels/data/reel_part_uploader.dart';
import 'package:travibe/features/reels/data/reel_upload_job.dart';
import 'package:travibe/features/reels/data/reels_repo.dart';
import 'package:travibe/l10n/l10n.dart';

part 'reel_upload_state.dart';

/// A job that ended; [canRetry] is false when only a new video can help.
class _JobFailure implements Exception {
  const _JobFailure(this.message, {this.canRetry = false});
  final String message;
  final bool canRetry;
}

/// Uploads reels, waits for the server to process them and publishes each one
/// when it is ready (`POST /reels` rejects a video that is not). Processing
/// can take hours, so jobs are saved and continue after a restart.
class ReelUploadCubit extends Cubit<ReelUploadState> {
  ReelUploadCubit({
    ReelsRepo? repo,
    ReelPartUploader? uploader,
    ReelJobStore? store,
    PreferencesManager? preferences,
    this.viewerId,
    DateTime Function()? now,
    Future<void> Function(Duration)? wait,
  }) : _repo = repo ?? ReelsRepo(),
       _uploader = uploader ?? ReelPartUploader(),
       _store = store ?? const ReelJobStore(),
       _preferences = preferences ?? PreferencesManager(),
       _now = now ?? DateTime.now,
       _wait = wait ?? Future<void>.delayed,
       super(ReelUploadState()) {
    _session = _preferences.sessionRevision;
    _preferences.addListener(_sessionChanged);
  }

  final ReelsRepo _repo;
  final ReelPartUploader _uploader;
  final ReelJobStore _store;
  final PreferencesManager _preferences;
  final DateTime Function() _now;
  final Future<void> Function(Duration) _wait;

  /// The signed-in user's id, used to find a reel whose publish answer was
  /// lost.
  final String? Function()? viewerId;

  final _jobs = <String, ReelUploadJob>{};
  final _status = <String, ReelJobStatus>{};
  final _running = <String, CancelToken>{};
  late int _session;
  int _sequence = 0;
  Completer<void>? _background;

  bool _active(CancelToken cancel) => !isClosed && !cancel.isCancelled;

  /// Continues the jobs saved by an earlier run of the app.
  Future<void> restore() async {
    final session = _session;
    final saved = await _store.read();
    if (isClosed || session != _session) return;
    for (final job in saved) {
      if (_jobs.containsKey(job.id)) continue;
      _jobs[job.id] = job;
      unawaited(_run(job.id));
    }
  }

  void enqueue(ReelDraft draft) {
    if (isClosed) return;
    final id = '${_now().microsecondsSinceEpoch}-${_sequence++}';
    _jobs[id] = ReelUploadJob(id: id, draft: draft);
    _save();
    unawaited(_run(id));
  }

  void retry(String id) {
    if (_status[id]?.canRetry == true) unawaited(_run(id));
  }

  void discard(String id) {
    final job = _jobs[id];
    if (isClosed || job == null) return;
    _remove(id);
    _publishState();
    unawaited(_deleteVideo(job));
  }

  /// The app left the foreground: stop polling until [resume].
  void pause() => _background ??= Completer<void>();

  /// Back in the foreground: poll again, and retry what the suspension broke.
  void resume() {
    _background?.complete();
    _background = null;
    for (final status in [..._status.values]) {
      if (status.phase == ReelJobPhase.failed) retry(status.id);
    }
  }

  Future<void> _run(String id) async {
    if (isClosed || _running.containsKey(id) || !_jobs.containsKey(id)) return;
    final cancel = _running[id] = CancelToken();
    try {
      if (_jobs[id]!.stage == ReelStage.uploading) await _upload(id, cancel);
      if (!_active(cancel)) return;
      final post = await _publishWhenReady(id, cancel);
      if (post == null || !_active(cancel)) return;
      _remove(id);
      _publishState(published: post);
    } catch (error) {
      if (!_active(cancel)) return;
      _running.remove(id);
      final failure = _failureOf(error);
      _show(
        ReelJobStatus(
          id: id,
          phase: ReelJobPhase.failed,
          message: failure.message,
          canRetry: failure.canRetry,
        ),
      );
    }
  }

  static _JobFailure _failureOf(Object error) => switch (error) {
    _JobFailure() => error,
    ApiError(:final statusCode, :final isConnectionError, :final isTimeout) =>
      _JobFailure(
        isConnectionError || isTimeout
            ? L10n.current.reelUploadInterrupted
            : ApiError.messageOf(error),
        // A validation error stays the same for the same video.
        canRetry: statusCode != 422,
      ),
    _ => _JobFailure(L10n.current.reelUploadInterrupted, canRetry: true),
  };

  // ---------------- Upload ----------------

  Future<void> _upload(String id, CancelToken cancel) async {
    final draft = _jobs[id]!.draft;
    final file = await _videoOf(draft);
    if (!_active(cancel)) return;
    // Links are renewed at most twice, so a storage that refuses every link
    // cannot loop.
    for (var round = 0; round < 3; round++) {
      var job = _jobs[id]!;
      var session = job.session;
      if (session == null || !session.expiresAt.isAfter(_now().toUtc())) {
        _show(ReelJobStatus(id: id, phase: ReelJobPhase.uploading));
        session = await _repo.startUpload(
          filename: draft.filename,
          contentType: draft.contentType,
          size: draft.size,
        );
        if (!_active(cancel)) return;
        job = _update(job.started(session));
      }
      try {
        await _uploader.upload(
          file,
          size: draft.size,
          session: session,
          done: job.doneParts,
          cancel: cancel,
          onProgress: (bytes) {
            if (!_active(cancel)) return;
            _show(
              ReelJobStatus(
                id: id,
                phase: ReelJobPhase.uploading,
                progress: (bytes / draft.size).clamp(0.0, 1.0),
              ),
            );
          },
          onPartDone: (part) {
            if (!_active(cancel)) return;
            final current = _jobs[id]!;
            _update(current.withParts({...current.doneParts, part}));
          },
        );
      } on ReelLinkRefused {
        if (!_active(cancel)) return;
        // Links also stop after finalize: that upload is complete.
        final status = (await _repo.media(session.mediaId)).status;
        if (!_active(cancel)) return;
        if (status == MediaStatus.pending || status == MediaStatus.failed) {
          _update(_jobs[id]!.restarted());
          continue;
        }
      }
      if (!_active(cancel)) return;
      if (await _finalize(session.mediaId, cancel)) {
        if (!_active(cancel)) return;
        _update(_jobs[id]!.processing());
        unawaited(_deleteVideo(_jobs[id]!));
        return;
      }
      if (!_active(cancel)) return;
      // A part is missing and the server does not say which: send them again.
      _update(_jobs[id]!.withParts(const {}));
    }
    throw _JobFailure(L10n.current.reelUploadInterrupted, canRetry: true);
  }

  /// True when the video is complete, false when a part did not arrive.
  Future<bool> _finalize(int mediaId, CancelToken cancel) async {
    for (var attempt = 1; ; attempt++) {
      try {
        await _repo.finalize(mediaId);
        return true;
      } on ApiError catch (error) {
        if (!_active(cancel)) return false;
        // 409: an earlier call already counted.
        if (error.statusCode == 409) return true;
        final unknown = error.statusCode == null || error.statusCode! >= 500;
        if (error.statusCode != 422 && !unknown) rethrow;
        // 422, or an unknown outcome: the media record is the truth.
        final media = await _repo.media(mediaId);
        if (!_active(cancel)) return false;
        switch (media.status) {
          case MediaStatus.processing || MediaStatus.ready:
            return true;
          case MediaStatus.failed:
            throw _JobFailure(media.error ?? L10n.current.reelProcessingFailed);
          case MediaStatus.pending:
            if (error.statusCode == 422) return false;
            if (attempt >= 3) rethrow;
            await _wait(Duration(seconds: attempt * 2));
        }
      }
    }
  }

  // ---------------- Processing and publishing ----------------

  /// Every 5 s for the first minute, then slower: at busy times this takes
  /// hours.
  static Duration _pollDelay(int poll) => poll < 12
      ? const Duration(seconds: 5)
      : poll < 30
      ? const Duration(seconds: 15)
      : const Duration(seconds: 30);

  Future<PostModel?> _publishWhenReady(String id, CancelToken cancel) async {
    final job = _jobs[id]!;
    final mediaId = job.session!.mediaId;
    _show(ReelJobStatus(id: id, phase: ReelJobPhase.processing));
    for (var poll = 0; ; poll++) {
      await _background?.future;
      if (!_active(cancel)) return null;
      UploadMedia? media;
      try {
        media = await _repo.media(mediaId);
      } on ApiError catch (error) {
        // Unpublished videos are deleted after 24 hours.
        if (error.statusCode == 404 || error.statusCode == 403) {
          throw _JobFailure(L10n.current.reelVideoExpired);
        }
      }
      if (!_active(cancel)) return null;
      if (media?.status == MediaStatus.failed) {
        throw _JobFailure(media!.error ?? L10n.current.reelProcessingFailed);
      }
      if (media?.status == MediaStatus.ready) {
        return _publish(mediaId, job.draft.caption, cancel);
      }
      await _wait(_pollDelay(poll));
    }
  }

  Future<PostModel?> _publish(
    int mediaId,
    String caption,
    CancelToken cancel,
  ) async {
    try {
      return await _repo.create(mediaId: mediaId, caption: caption);
    } on ApiError catch (error) {
      if (!_active(cancel)) return null;
      final status = error.statusCode;
      // The answer may have been lost, or this retry follows a lost one
      // (422 "already published"): look for the reel before failing.
      if (status == null || status == 422 || status >= 500) {
        final existing = await _findPublished(mediaId);
        if (existing != null) return existing;
      }
      rethrow;
    }
  }

  Future<PostModel?> _findPublished(int mediaId) async {
    final user = int.tryParse(viewerId?.call() ?? '');
    if (user == null) return null;
    try {
      final page = await _repo.ofUser(user);
      return page.items
          .where((reel) => reel.media.first.id == '$mediaId')
          .firstOrNull;
    } catch (_) {
      return null;
    }
  }

  // ---------------- Files and state ----------------

  /// The app's temporary folder can move between runs (iOS app updates).
  static File? _locate(String path) => [
    File(path),
    File('${Directory.systemTemp.path}/${path.split('/').last}'),
  ].where((file) => file.existsSync()).firstOrNull;

  Future<File> _videoOf(ReelDraft draft) async {
    final file = _locate(draft.path);
    if (file == null || await file.length() != draft.size) {
      throw _JobFailure(L10n.current.reelVideoGone);
    }
    return file;
  }

  /// Always the picker's or camera's own temporary copy.
  static Future<void> _deleteVideo(ReelUploadJob job) async {
    try {
      await _locate(job.draft.path)?.delete();
    } catch (_) {}
  }

  ReelUploadJob _update(ReelUploadJob job) {
    _jobs[job.id] = job;
    _save();
    return job;
  }

  void _save() => unawaited(_store.write([..._jobs.values]));

  void _remove(String id) {
    _running.remove(id)?.cancel();
    _jobs.remove(id);
    _status.remove(id);
    _save();
  }

  void _show(ReelJobStatus status) {
    _status[status.id] = status;
    _publishState();
  }

  void _publishState({PostModel? published}) {
    if (isClosed) return;
    emit(
      ReelUploadState(
        jobs: [for (final id in _jobs.keys) ?_status[id]],
        published: published ?? state.published,
        publishedRevision:
            state.publishedRevision + (published == null ? 0 : 1),
      ),
    );
  }

  void _stop() {
    for (final cancel in _running.values) {
      cancel.cancel();
    }
    _running.clear();
    _jobs.clear();
    _status.clear();
    _background?.complete();
    _background = null;
  }

  void _sessionChanged() {
    if (isClosed || _preferences.sessionRevision == _session) return;
    _session = _preferences.sessionRevision;
    _stop();
    _save();
    emit(ReelUploadState());
  }

  @override
  Future<void> close() {
    _preferences.removeListener(_sessionChanged);
    _stop();
    _uploader.close();
    return super.close();
  }
}
