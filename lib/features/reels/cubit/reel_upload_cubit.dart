import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/core/media/media_upload_model.dart';
import 'package:travibe/features/home/data/post_model.dart';
import 'package:travibe/features/reels/data/reel_files.dart';
import 'package:travibe/features/reels/data/reel_job_store.dart';
import 'package:travibe/features/reels/data/reel_network.dart';
import 'package:travibe/features/reels/data/reel_notifications.dart';
import 'package:travibe/features/reels/data/reel_transport.dart';
import 'package:travibe/features/reels/data/reel_upload_job.dart';
import 'package:travibe/features/reels/data/reels_repo.dart';
import 'package:travibe/l10n/l10n.dart';

part 'reel_upload_state.dart';

/// [canRetry] is false when only a new video can help. [interrupted] ones
/// continue by themselves when the app is opened again.
class _JobFailure implements Exception {
  const _JobFailure(
    this.message, {
    this.canRetry = true,
    this.interrupted = false,
  });
  factory _JobFailure.interrupted() =>
      _JobFailure(L10n.current.reelUploadInterrupted, interrupted: true);
  final String message;
  final bool canRetry, interrupted;
}

enum _Finalize {
  done,

  /// An earlier call, or the server itself, already ended the upload.
  earlier,

  /// A part did not arrive.
  incomplete,
}

/// Saves each reel on the server first, then sends its video in the background
/// and finalizes it; the server publishes it. The video stays on the phone
/// until then: it is what the author watches, and what "Try again" sends.
class ReelUploadCubit extends Cubit<ReelUploadState> {
  ReelUploadCubit({
    ReelsRepo? repo,
    ReelTransport Function()? transport,
    ReelFiles? files,
    ReelJobStore? store,
    PreferencesManager? preferences,
    DateTime Function()? now,
    Future<void> Function(Duration)? wait,
    Stream<bool> Function()? mobileData,
    ReelNotifications? notifications,
    bool Function()? inBackground,
  }) : _repo = repo ?? ReelsRepo(),
       _createTransport = transport ?? BackgroundReelTransport.new,
       _files = files ?? ReelFiles(),
       _store = store ?? const ReelJobStore(),
       _preferences = preferences ?? PreferencesManager(),
       _now = now ?? DateTime.now,
       _wait = wait ?? Future<void>.delayed,
       _mobileData = mobileData ?? mobileDataChanges,
       _notifications = notifications ?? LocalReelNotifications(),
       _inBackground = inBackground ?? _appInBackground,
       super(ReelUploadState()) {
    _session = _preferences.sessionRevision;
    _preferences.addListener(_sessionChanged);
  }

  final ReelsRepo _repo;
  final ReelTransport Function() _createTransport;
  final ReelFiles _files;
  final ReelJobStore _store;
  final PreferencesManager _preferences;
  final DateTime Function() _now;
  final Future<void> Function(Duration) _wait;
  final Stream<bool> Function() _mobileData;
  final ReelNotifications _notifications;
  final bool Function() _inBackground;

  static bool _appInBackground() => const {
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.detached,
  }.contains(WidgetsBinding.instance.lifecycleState);

  final _jobs = <String, ReelUploadJob>{};
  final _status = <String, ReelJobStatus>{};
  final _running = <String>{}, _again = <String>{};

  /// The upload whose link was refused, by job, and how often each job got
  /// new links.
  final _refused = <String, int>{};
  final _renewals = <String, int>{};
  final _interrupted = <String>{};

  /// Running jobs with a part that failed after it was queued.
  final _broken = <String>{};

  /// Jobs whose reel the server marked `failed`.
  final _rejected = <String>{};
  final _progress = <String, Map<int, double>>{};

  /// Watched only while a job may not use mobile data. Null: not known yet.
  StreamSubscription<bool>? _network;
  bool? _onMobileData;

  /// Jobs with a "paused" notification.
  final _notified = <String>{};
  ReelTransport? _transportOrNull;
  late int _session;
  int _sequence = 0;

  /// Created with the first upload, so other users of the app never start it.
  ReelTransport get _transport =>
      _transportOrNull ??= _createTransport()..events.listen(_onPart);

  bool _live(String id, int session) =>
      !isClosed && session == _session && _jobs.containsKey(id);

  // ---------------- Commands ----------------

  /// Continues the jobs saved by an earlier run of the app.
  Future<void> restore() async {
    final session = _session;
    final saved = await _store.read();
    if (isClosed || session != _session || saved.isEmpty) return;
    for (final job in saved) {
      _jobs.putIfAbsent(job.id, () => job);
    }
    _watchNetwork();
    final names = {
      for (final job in _jobs.values)
        if (job.kept) job.draft.path,
    };
    await _files.keepOnly(names);
    if (isClosed || session != _session) return;
    for (final job in saved) {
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

  /// "Try again". A reel the server refused starts over as a new one.
  /// [wifiOnly] is the author's new answer, if they were asked.
  void retry(String id, {bool? wifiOnly}) {
    if (_status[id]?.canRetry != true) return;
    _renewals.remove(id);
    if (_rejected.remove(id)) _update(_jobs[id]!.restarted());
    if (wifiOnly == null || wifiOnly == _jobs[id]!.draft.wifiOnly) {
      unawaited(_run(id));
    } else {
      unawaited(_setWifiOnly(id, wifiOnly));
    }
  }

  /// "Continue on mobile data": for the rest of this video.
  Future<void> continueOnMobileData(String id) async {
    if (_jobs[id]?.draft.wifiOnly == true) await _setWifiOnly(id, false);
  }

  /// Queues the unsent parts again with the new rule: the system does not
  /// change it for parts it already has.
  Future<void> _setWifiOnly(String id, bool wifiOnly) async {
    final session = _session;
    final job = _jobs[id]!;
    _update(job.copyWith(draft: job.draft.copyWith(wifiOnly: wifiOnly)));
    _hidePaused(id);
    if (_status[id]?.phase == ReelJobPhase.uploading) _showUploading(id);
    if (job.session?.mediaId case final mediaId?) {
      await _transport.start();
      await _transport.cancel(mediaId);
      if (!_live(id, session)) return;
      _progress.remove(id);
    }
    await _run(id);
  }

  /// The app is in the foreground again, or a notification arrived: continue
  /// what was interrupted and ask once what became of the finished uploads.
  void refresh() {
    [..._notified].forEach(_hidePaused); // The app itself shows it now.
    for (final job in [..._jobs.values]) {
      final waiting = job.finalized && !_rejected.contains(job.id);
      if (waiting || _interrupted.contains(job.id)) unawaited(_run(job.id));
    }
  }

  /// Asks once what became of one finished upload.
  void check(String id) {
    if (_jobs[id]?.finalized == true && !_rejected.contains(id)) {
      unawaited(_run(id));
    }
  }

  /// Deletes the reel here and on the server. Returns why it could not.
  Future<ApiError?> discard(String id) async {
    final job = _jobs[id];
    final session = _session;
    if (isClosed || job == null) return null;
    try {
      if (job.reelId case final reelId?) await _repo.delete(reelId);
    } catch (error) {
      return error is ApiError
          ? error
          : ApiError(message: L10n.current.couldntDeleteReel);
    }
    if (!_live(id, session)) return null;
    // Saved while the delete ran.
    final reelId = _jobs[id]!.reelId;
    if (reelId != job.reelId) return discard(id);
    await _forget(id, deleted: reelId);
    return null;
  }

  // ---------------- One job ----------------

  Future<void> _run(String id) async {
    if (!_running.add(id)) {
      _again.add(id);
      return;
    }
    final session = _session;
    try {
      do {
        _again.remove(id);
        _interrupted.remove(id);
        await _advance(id, session);
      } while (_live(id, session) && _again.contains(id));
      // Never resent at once: the system already retried the part.
      if (_broken.remove(id) && _live(id, session) && !_jobs[id]!.finalized) {
        _fail(id, _JobFailure.interrupted());
      }
    } catch (error) {
      if (_live(id, session)) _fail(id, _failureOf(error));
    } finally {
      if (session == _session) {
        _running.remove(id);
        _again.remove(id);
      }
    }
  }

  static _JobFailure _failureOf(Object error) => switch (error) {
    _JobFailure() => error,
    ApiError(:final statusCode, :final isConnectionError, :final isTimeout) =>
      isConnectionError || isTimeout || (statusCode ?? 0) >= 500
          ? _JobFailure(
              statusCode == null
                  ? L10n.current.reelUploadInterrupted
                  : ApiError.messageOf(error),
              interrupted: true,
            )
          : _JobFailure(ApiError.messageOf(error)),
    _ => _JobFailure.interrupted(),
  };

  Future<void> _advance(String id, int session) async {
    if (!_jobs[id]!.kept) {
      _showUploading(id);
      final draft = _jobs[id]!.draft;
      if (!File(draft.path).existsSync()) throw _gone();
      final name = await _files.keep(id, draft);
      if (!_live(id, session)) return _files.delete(name);
      _update(
        // Its answer about mobile data may have changed while copying.
        _jobs[id]!.copyWith(
          draft: _jobs[id]!.draft.copyWith(path: name),
          kept: true,
        ),
      );
    }
    final video = await _files.file(_jobs[id]!.draft.path);
    if (!_live(id, session)) return;
    if (_jobs[id]!.finalized) return _check(id, session);
    if (!video.existsSync()) throw _gone();
    _videoPaths[id] = video.path;
    _showUploading(id);

    await _transport.start();
    if (!_live(id, session)) return;
    final refused = _refused.remove(id);
    if (refused != null && refused == _jobs[id]!.session?.mediaId) {
      await _renew(id, session);
    }

    // A second round only sends what the server says is missing.
    for (var round = 0; round < 3 && _live(id, session); round++) {
      if (_jobs[id]!.finalized) return _check(id, session);
      await _prepare(id, session);
      if (!_live(id, session)) return;
      if (_jobs[id]!.finalized) return _check(id, session);
      if (!_jobs[id]!.allSent) return _send(id, video, session);
      final result = await _finalize(id, session);
      if (!_live(id, session)) return;
      if (result != _Finalize.incomplete) {
        _update(_jobs[id]!.copyWith(finalized: true));
        _show(id, ReelJobPhase.processing);
        // Decided earlier: its notification may have come and gone.
        return result == _Finalize.earlier ? _check(id, session) : null;
      }
      // The server does not say which part is missing: send them all again.
      _progress.remove(id);
      _update(_jobs[id]!.copyWith(doneParts: const {}));
    }
    if (_live(id, session)) throw _JobFailure.interrupted();
  }

  static _JobFailure _gone() =>
      _JobFailure(L10n.current.reelVideoGone, canRetry: false);

  /// Upload links, then the saved reel, before any byte is sent.
  Future<void> _prepare(String id, int session) async {
    final links = _jobs[id]!.session;
    if (links != null &&
        !_jobs[id]!.allSent &&
        !links.expiresAt.isAfter(_now().toUtc())) {
      await _restart(id);
      if (!_live(id, session)) return;
    }
    if (_jobs[id]!.session == null) {
      final draft = _jobs[id]!.draft;
      await _requireSpace(draft.size);
      if (!_live(id, session)) return;
      final started = await _repo.startUpload(
        filename: draft.filename,
        contentType: draft.contentType,
        size: draft.size,
      );
      if (!_live(id, session)) return;
      _update(_jobs[id]!.started(started));
    }
    if (_jobs[id]!.reelId == null) {
      final job = _jobs[id]!;
      // Safe to repeat: the same video always gives the same reel.
      final reel = await _repo.create(
        mediaId: job.session!.mediaId,
        caption: job.draft.caption,
        visibility: job.draft.visibility,
      );
      if (!_live(id, session)) return;
      _update(
        // A repeated request can find the reel already decided.
        _jobs[id]!.copyWith(
          reelId: reel.id,
          finalized: reel.status != PostStatus.processing,
        ),
      );
    }
    await _deleteReplaced(id, session);
  }

  Future<void> _requireSpace(int bytes) async {
    final missing = await _files.missingSpace(bytes);
    if (missing > 0) {
      const mb = 1024 * 1024;
      throw _JobFailure(
        L10n.current.reelNotEnoughSpace('${(missing / mb).ceil()} MB'),
      );
    }
  }

  Future<void> _send(String id, File video, int session) async {
    final mediaId = _jobs[id]!.session!.mediaId;
    final active = await _transport.active(mediaId);
    if (!_live(id, session)) return;
    _broken.remove(id); // Failed before this point: queued again below.
    final job = _jobs[id]!;
    final missing = [
      for (var part = 0; part < job.session!.partUrls.length; part++)
        if (!job.doneParts.contains(part) && !active.contains(part)) part,
    ];
    if (missing.isNotEmpty) {
      await _requireSpace(
        missing.fold(0, (sum, part) => sum + job.lengthOf(part)),
      );
      if (!_live(id, session)) return;
      if (!await _transport.send(job, video, missing)) {
        throw _JobFailure.interrupted();
      }
      // Signed out or discarded meanwhile: nothing may keep uploading.
      if (_jobs[id]?.session?.mediaId != mediaId) {
        return _transport.cancel(mediaId);
      }
      // Another answer about mobile data meanwhile: queue them again.
      if (_jobs[id]!.draft.wifiOnly != job.draft.wifiOnly) {
        await _transport.cancel(mediaId);
        if (_live(id, session)) _again.add(id);
        return;
      }
    }
    _showUploading(id);
  }

  void _onPart(ReelPartEvent event) {
    if (isClosed) return;
    final job = _jobs.values
        .where((job) => job.session?.mediaId == event.mediaId)
        .firstOrNull;
    if (job == null || job.finalized) return;
    // The system may send a part twice; the second one changes nothing.
    if (job.doneParts.contains(event.part)) return;
    final id = job.id;
    switch (event.outcome) {
      case null:
        (_progress[id] ??= {})[event.part] = event.progress;
        if (_status[id]?.phase == ReelJobPhase.uploading) _showUploading(id);
      case ReelPartOutcome.sent:
        _renewals.remove(id);
        _progress[id]?.remove(event.part);
        final next = _update(
          job.copyWith(doneParts: {...job.doneParts, event.part}),
        );
        if (_status[id]?.phase == ReelJobPhase.uploading) _showUploading(id);
        if (next.allSent) unawaited(_run(id));
      case ReelPartOutcome.refused:
        _progress[id]?.remove(event.part);
        if (_refused[id] == event.mediaId) return;
        _refused[id] = event.mediaId;
        unawaited(_run(id));
      case ReelPartOutcome.failed:
        _progress[id]?.remove(event.part);
        if (_running.contains(id)) {
          _broken.add(id);
        } else {
          _fail(id, _JobFailure.interrupted());
        }
    }
  }

  /// A link was refused: either the upload is complete, or it needs new links.
  Future<void> _renew(String id, int session) async {
    MediaStatus status;
    try {
      status = (await _repo.media(_jobs[id]!.session!.mediaId)).status;
    } on ApiError catch (error) {
      if (error.statusCode != 404 && error.statusCode != 403) rethrow;
      status = MediaStatus.failed;
    }
    if (!_live(id, session)) return;
    if (status == MediaStatus.processing || status == MediaStatus.ready) {
      _update(_jobs[id]!.copyWith(finalized: true));
      return;
    }
    // A storage that refuses every link must not loop.
    if (_renewals.update(id, (n) => n + 1, ifAbsent: () => 1) > 2) {
      throw _JobFailure.interrupted();
    }
    await _restart(id);
  }

  Future<void> _restart(String id) async {
    final mediaId = _jobs[id]!.session?.mediaId;
    _progress.remove(id);
    _update(_jobs[id]!.restarted());
    if (mediaId != null) await _transport.cancel(mediaId);
  }

  Future<_Finalize> _finalize(String id, int session) async {
    final mediaId = _jobs[id]!.session!.mediaId;
    for (var attempt = 1; ; attempt++) {
      try {
        await _repo.finalize(mediaId);
        return _Finalize.done;
      } on ApiError catch (error) {
        if (!_live(id, session)) return _Finalize.incomplete;
        final code = error.statusCode;
        // 409: an earlier call, or the server itself, already did it.
        if (code == 409) return _Finalize.earlier;
        if (code == 404) {
          await _forget(id, deleted: _jobs[id]!.reelId);
          return _Finalize.incomplete;
        }
        if (code == 422) {
          final media = await _repo.media(mediaId);
          if (!_live(id, session)) return _Finalize.incomplete;
          return switch (media.status) {
            MediaStatus.pending => _Finalize.incomplete,
            // Its reel failed too; [_check] reads the reason.
            _ => _Finalize.earlier,
          };
        }
        if (code != null && code < 500) rethrow;
        if (attempt >= 3) rethrow;
        await _wait(Duration(seconds: attempt * 2));
        if (!_live(id, session)) return _Finalize.incomplete;
      }
    }
  }

  /// What became of a complete upload. Asked once per [refresh] or [check].
  Future<void> _check(String id, int session) async {
    final job = _jobs[id]!;
    final video = await _files.file(job.draft.path);
    if (!_live(id, session)) return;
    if (video.existsSync()) _videoPaths[id] = video.path;
    if (_status[id] == null) _show(id, ReelJobPhase.processing);
    await _deleteReplaced(id, session);
    if (!_live(id, session)) return;
    final PostModel reel;
    try {
      reel = await _repo.reel(job.reelId!);
    } on ApiError catch (error) {
      if (_live(id, session) && error.statusCode == 404) {
        await _forget(id, deleted: job.reelId);
      }
      return; // Offline: the next refresh asks again.
    }
    if (!_live(id, session)) return;
    switch (reel.status) {
      case PostStatus.published:
        await _forget(id, published: reel);
      case PostStatus.processing:
        _show(id, ReelJobPhase.processing);
      case PostStatus.failed:
        String? reason;
        try {
          reason = (await _repo.media(job.session!.mediaId)).error;
        } on ApiError {
          // The general message will do.
        }
        if (!_live(id, session)) return;
        // The author may have edited the reel since.
        _update(
          job.copyWith(
            draft: job.draft.copyWith(
              caption: reel.content ?? '',
              visibility: reel.visibility,
            ),
          ),
        );
        _rejected.add(id);
        _fail(
          id,
          _JobFailure(
            reason ?? L10n.current.reelProcessingFailed,
            canRetry: _videoPaths.containsKey(id),
          ),
        );
    }
  }

  /// Best effort: tried again with the job's next step.
  Future<void> _deleteReplaced(String id, int session) async {
    for (final reelId in _jobs[id]!.replaces) {
      try {
        await _repo.delete(reelId);
      } on ApiError {
        continue;
      }
      if (!_live(id, session)) return;
      _update(
        _jobs[id]!.copyWith(replaces: {..._jobs[id]!.replaces}..remove(reelId)),
      );
      _publishState(deleted: reelId);
    }
  }

  // ---------------- State ----------------

  final _videoPaths = <String, String>{};

  ReelUploadJob _update(ReelUploadJob job) {
    _jobs[job.id] = job;
    _save();
    return job;
  }

  void _save() {
    unawaited(_store.write([..._jobs.values]));
    _watchNetwork();
  }

  // ---------------- Wi-Fi ----------------

  static bool _needsWifi(ReelUploadJob job) =>
      job.draft.wifiOnly && !job.finalized && !job.allSent;

  bool _isPaused(String id) => _onMobileData == true && _needsWifi(_jobs[id]!);

  void _watchNetwork() {
    final needed = !isClosed && _jobs.values.any(_needsWifi);
    if (needed == (_network != null)) return;
    if (needed) {
      _network = _mobileData().listen(_networkChanged);
      unawaited(_notifications.start(continueOnMobileData));
    } else {
      unawaited(_network!.cancel());
      _network = null;
      _onMobileData = null;
    }
  }

  /// The system pauses and resumes the parts; this shows it, and restarts what
  /// ended while there was no Wi-Fi.
  void _networkChanged(bool onMobileData) {
    if (isClosed || onMobileData == _onMobileData) return;
    // Not for a video that already waited: its author knows.
    final lostWifi = _onMobileData == false;
    _onMobileData = onMobileData;
    for (final job in _jobs.values.where(_needsWifi).toList()) {
      final id = job.id;
      final interrupted = _interrupted.contains(id);
      if (!onMobileData) {
        _hidePaused(id);
        if (interrupted) {
          unawaited(_run(id));
          continue;
        }
      }
      if (interrupted || _status[id]?.phase == ReelJobPhase.uploading) {
        _showUploading(id);
        if (onMobileData && lostWifi && _inBackground()) {
          _notified.add(id);
          unawaited(_notifications.showPaused(id));
        }
      }
    }
  }

  void _hidePaused(String id) {
    if (_notified.remove(id)) unawaited(_notifications.hidePaused(id));
  }

  /// The job ended: published, or deleted.
  Future<void> _forget(String id, {PostModel? published, String? deleted}) {
    final job = _jobs.remove(id)!;
    _hidePaused(id);
    _interrupted.remove(id);
    _broken.remove(id);
    _rejected.remove(id);
    _refused.remove(id);
    _status.remove(id);
    _renewals.remove(id);
    _progress.remove(id);
    _videoPaths.remove(id);
    _save();
    _publishState(published: published, deleted: deleted);
    return Future.wait([
      if (job.session != null && !job.finalized)
        _transport.cancel(job.session!.mediaId),
      if (job.kept) _files.delete(job.draft.path),
    ]);
  }

  void _showUploading(String id) {
    final job = _jobs[id]!;
    var bytes = 0.0;
    if (job.session != null) {
      for (final part in job.doneParts) {
        bytes += job.lengthOf(part);
      }
      _progress[id]?.forEach((part, sent) {
        if (!job.doneParts.contains(part)) bytes += job.lengthOf(part) * sent;
      });
    }
    _show(
      id,
      ReelJobPhase.uploading,
      progress: (bytes / job.draft.size).clamp(0.0, 1.0),
    );
  }

  void _fail(String id, _JobFailure failure) {
    if (failure.interrupted) {
      _interrupted.add(id);
      if (_isPaused(id)) return _showUploading(id);
    }
    _show(
      id,
      ReelJobPhase.failed,
      message: failure.message,
      canRetry: failure.canRetry,
    );
  }

  void _show(
    String id,
    ReelJobPhase phase, {
    double progress = 0,
    String message = '',
    bool canRetry = false,
  }) {
    final job = _jobs[id]!;
    _status[id] = ReelJobStatus(
      id: id,
      phase: phase,
      progress: progress,
      message: message,
      canRetry: canRetry,
      reelId: job.reelId,
      videoPath: _videoPaths[id],
      caption: job.draft.caption,
      size: job.draft.size,
      paused: phase == ReelJobPhase.uploading && _isPaused(id),
    );
    _publishState();
  }

  void _publishState({PostModel? published, String? deleted}) {
    if (isClosed) return;
    emit(
      ReelUploadState(
        jobs: [for (final id in _jobs.keys) ?_status[id]],
        published: published ?? state.published,
        publishedRevision:
            state.publishedRevision + (published == null ? 0 : 1),
        deleted: {...state.deleted, ?deleted},
      ),
    );
  }

  /// Signing out stops every upload and deletes the videos: nothing of one
  /// account stays for the next.
  void _sessionChanged() {
    if (isClosed || _preferences.sessionRevision == _session) return;
    _session = _preferences.sessionRevision;
    final hadJobs = _jobs.isNotEmpty;
    [..._notified].forEach(_hidePaused);
    for (final set in [_running, _again, _interrupted, _broken, _rejected]) {
      set.clear();
    }
    for (final map in [
      _jobs,
      _status,
      _refused,
      _renewals,
      _progress,
      _videoPaths,
    ]) {
      map.clear();
    }
    _save();
    emit(ReelUploadState());
    if (hadJobs) {
      unawaited(_transport.cancelAll());
      unawaited(_files.keepOnly(const {}));
    }
  }

  /// Uploads go on without the cubit; only a sign-out or [discard] stops them.
  @override
  Future<void> close() {
    _preferences.removeListener(_sessionChanged);
    _transportOrNull?.close();
    if (_network case final network?) {
      unawaited(network.cancel());
      _notifications.stop();
    }
    return super.close();
  }
}
