import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/core/media/media_upload_model.dart';
import 'package:travibe/features/reels/cubit/reel_upload_cubit.dart';
import 'package:travibe/features/reels/data/reel_job_store.dart';
import 'package:travibe/features/reels/data/reel_part_uploader.dart';
import 'package:travibe/features/reels/data/reel_upload_job.dart';
import 'fixtures.dart';

/// Signed storage: keeps what each link received.
class Storage implements HttpClientAdapter {
  final received = <String, List<int>>{};
  final requests = <RequestOptions>[];
  int Function(String path, int attempt) status = (_, _) => 200;
  Completer<void>? gate;
  final _attempts = <String, int>{};

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? body,
    Future<void>? cancelled,
  ) async {
    requests.add(options);
    final path = options.uri.path;
    final bytes = <int>[
      if (body != null)
        await for (final chunk in body) ...chunk,
    ];
    await gate?.future;
    final code = status(
      path,
      _attempts.update(path, (n) => n + 1, ifAbsent: () => 1),
    );
    if (code == 0) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
    if (code == 200) received[path] = bytes;
    return ResponseBody.fromString('', code);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late FakeReelsRepo repo;
  late Storage storage;
  late File video;
  late ReelDraft draft;
  final open = <ReelUploadCubit>[];

  setUp(() async {
    await signIn();
    repo = FakeReelsRepo();
    storage = Storage();
    video = File('${Directory.systemTemp.createTempSync('reel').path}/clip.mp4')
      ..writeAsBytesSync([1, 2, 3, 4, 5, 6, 7, 8, 9, 10]);
    draft = ReelDraft(
      path: video.path,
      filename: 'reel.mp4',
      contentType: 'video/mp4',
      size: 10,
      caption: 'Hi',
    );
  });
  tearDown(() async {
    for (final cubit in open) {
      await cubit.close();
    }
    open.clear();
    await PreferencesManager().clearSession();
    if (video.parent.existsSync()) video.parent.deleteSync(recursive: true);
  });

  ReelUploadCubit cubit({DateTime Function()? now}) {
    final cubit = ReelUploadCubit(
      repo: repo,
      uploader: ReelPartUploader(adapter: storage, wait: (_) async {}),
      viewerId: () => '7',
      now: now,
      wait: (_) => Future<void>.delayed(const Duration(milliseconds: 1)),
    );
    open.add(cubit);
    return cubit;
  }

  Future<ReelUploadState> until(
    ReelUploadCubit cubit,
    bool Function(ReelUploadState) test,
  ) async => test(cubit.state)
      ? cubit.state
      : await cubit.stream.firstWhere(test).timeout(const Duration(seconds: 5));
  Future<ReelUploadState> live(ReelUploadCubit cubit) =>
      until(cubit, (state) => state.published != null);
  Future<ReelJobStatus> failed(ReelUploadCubit cubit) async => (await until(
    cubit,
    (s) => s.jobs.any((job) => job.phase == ReelJobPhase.failed),
  )).jobs.single;

  test('sends every part from disk, waits for processing, publishes', () async {
    repo.mediaAnswers = [
      MediaStatus.processing,
      ApiError(message: 'offline', isConnectionError: true),
      MediaStatus.processing,
      MediaStatus.ready,
    ];
    final uploads = cubit();
    final phases = <ReelJobPhase>{};
    uploads.stream.listen((s) => phases.addAll(s.jobs.map((job) => job.phase)));
    uploads.enqueue(draft);
    final state = await live(uploads);
    expect(storage.received, {
      '/1/0': [1, 2, 3, 4],
      '/1/1': [5, 6, 7, 8],
      '/1/2': [9, 10],
    });
    expect(
      storage.requests.every((r) => !r.headers.containsKey('Authorization')),
      isTrue,
      reason: 'the bearer token never reaches storage',
    );
    expect(repo.finalized, [91]);
    expect(repo.created, [(91, 'Hi')]);
    expect(phases, {ReelJobPhase.uploading, ReelJobPhase.processing});
    expect(state.jobs, isEmpty);
    expect(await const ReelJobStore().read(), isEmpty);
    expect(video.existsSync(), isFalse, reason: 'the temporary copy is gone');
  });

  test('a dropped connection resumes with the missing part only', () async {
    storage.status = (path, attempt) =>
        path == '/1/1' && attempt <= 3 ? 0 : 200;
    final uploads = cubit()..enqueue(draft);
    final job = await failed(uploads);
    expect(job.canRetry, isTrue);
    storage.requests.clear();
    uploads.retry(job.id);
    await live(uploads);
    expect(storage.requests.map((r) => r.uri.path), ['/1/1']);
    expect(repo.started, 1);
  });

  test('continues after a restart of the app', () async {
    storage.status = (path, _) => path == '/1/2' ? 0 : 200;
    final first = cubit()..enqueue(draft);
    await failed(first);
    await first.close();
    storage
      ..status = ((_, _) => 200)
      ..requests.clear();
    final second = cubit();
    await second.restore();
    await live(second);
    expect(storage.requests.map((r) => r.uri.path), ['/1/2']);
    expect(repo.created, [(91, 'Hi')]);
  });

  test('expired links start a new upload', () async {
    storage.status = (path, _) => path.startsWith('/1/') ? 403 : 200;
    repo.mediaAnswers = [MediaStatus.pending, MediaStatus.ready];
    final uploads = cubit()..enqueue(draft);
    await live(uploads);
    expect(repo.started, 2);
    expect(repo.created, [(92, 'Hi')]);
  });

  test('finalize: 409 counts as done, a missing part is sent again', () async {
    repo.finalizeAnswers = [
      ApiError(message: 'missing', statusCode: 422),
      ApiError(message: 'done', statusCode: 409),
    ];
    repo.mediaAnswers = [MediaStatus.pending, MediaStatus.ready];
    final uploads = cubit()..enqueue(draft);
    await live(uploads);
    expect(repo.started, 1);
    expect(storage.requests, hasLength(6));
  });

  test('a video the server cannot process cannot be retried', () async {
    repo.mediaAnswers = [MediaStatus.failed];
    final uploads = cubit()..enqueue(draft);
    final job = await failed(uploads);
    expect(job.canRetry, isFalse);
    expect(repo.created, isEmpty);
  });

  test('uploads turned off (503) can be retried', () async {
    repo.createAnswers = [ApiError(message: 'Down', statusCode: 503), null];
    final uploads = cubit()..enqueue(draft);
    final job = await failed(uploads);
    expect(job.message, isNotEmpty);
    uploads.retry(job.id);
    await live(uploads);
  });

  test('a lost publish answer finds the reel instead of failing', () async {
    repo.createAnswers = [ApiError(message: 'lost', isTimeout: true)];
    repo.mine = [reel(9, author: 7)]; // its media id is 90
    final uploads = cubit();
    repo.started = -1; // so the first upload gets media id 90
    uploads.enqueue(draft);
    final state = await live(uploads);
    expect(state.published!.id, '9');
    expect(repo.created, hasLength(1));
  });

  test('discard stops the upload and forgets the video', () async {
    storage.gate = Completer();
    final uploads = cubit()..enqueue(draft);
    final state = await until(uploads, (s) => s.jobs.isNotEmpty);
    uploads.discard(state.jobs.single.id);
    storage.gate!.complete();
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(uploads.state.jobs, isEmpty);
    expect(repo.finalized, isEmpty);
    expect(video.existsSync(), isFalse);
  });

  test('signing out drops every job and its links', () async {
    storage.gate = Completer();
    final uploads = cubit()..enqueue(draft);
    await until(uploads, (s) => s.jobs.isNotEmpty);
    await PreferencesManager().clearSession();
    storage.gate!.complete();
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(uploads.state.jobs, isEmpty);
    expect(repo.created, isEmpty);
    expect(await const ReelJobStore().read(), isEmpty);
  });

  test('nothing is polled in the background', () async {
    final uploads = cubit()
      ..pause()
      ..enqueue(draft);
    await until(
      uploads,
      (s) => s.jobs.any((job) => job.phase == ReelJobPhase.processing),
    );
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(repo.created, isEmpty);
    uploads.resume();
    await live(uploads);
  });
}
