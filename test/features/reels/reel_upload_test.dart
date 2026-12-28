import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/core/media/media_upload_model.dart';
import 'package:travibe/features/reels/cubit/reel_upload_cubit.dart';
import 'package:travibe/features/reels/data/reel_job_store.dart';
import 'package:travibe/features/reels/data/reel_transport.dart';
import 'package:travibe/features/reels/data/reel_upload_job.dart';
import 'fixtures.dart';

void main() {
  late FakeReelsRepo repo;
  late FakeTransport transport;
  late Directory folder;
  late File video;
  late ReelDraft draft;
  int? free;
  late StreamController<bool> network;
  late FakeReelNotifications notifications;
  late bool background;
  final open = <ReelUploadCubit>[];

  setUp(() async {
    await signIn();
    free = null;
    network = StreamController<bool>.broadcast(sync: true);
    notifications = FakeReelNotifications();
    background = false;
    repo = FakeReelsRepo()..statusAnswers = ['processing'];
    transport = FakeTransport();
    folder = Directory.systemTemp.createTempSync('reel');
    video = File('${folder.path}/clip.mp4')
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
    if (folder.existsSync()) folder.deleteSync(recursive: true);
  });

  ReelUploadCubit cubit({DateTime Function()? now}) {
    final current = transport;
    final cubit = ReelUploadCubit(
      repo: repo,
      transport: () => current,
      files: testFiles(folder, free: () => free),
      now: now,
      wait: (_) async {},
      mobileData: () => network.stream,
      notifications: notifications,
      inBackground: () => background,
    );
    open.add(cubit);
    return cubit;
  }

  Future<void> idle() => Future<void>.delayed(const Duration(milliseconds: 40));
  List<String> stored() => [
    if (Directory('${folder.path}/reels').existsSync())
      for (final entry in Directory('${folder.path}/reels').listSync())
        entry.path,
  ];
  ReelJobStatus only(ReelUploadCubit cubit) => cubit.state.jobs.single;

  /// Uploads everything; the reel is processing on the server.
  Future<ReelUploadCubit> uploaded() async {
    transport.auto = (_, _) => .sent;
    final uploads = cubit()..enqueue(draft);
    await idle();
    expect(only(uploads).phase, ReelJobPhase.processing);
    return uploads;
  }

  test(
    'saves the reel before any part, then finalizes without polling',
    () async {
      final uploads = cubit()..enqueue(draft);
      await idle();
      expect(repo.created, [(91, 'Hi')]);
      expect(transport.sent, [(91, 0), (91, 1), (91, 2)]);
      expect(only(uploads).reelId, '500');
      expect(video.existsSync(), isFalse, reason: 'moved to the app storage');
      expect(File(only(uploads).videoPath!).readAsBytesSync(), hasLength(10));

      transport.progress(91, 0, .5);
      expect(only(uploads).progress, closeTo(.2, .001));
      transport
        ..end(91, 0)
        ..end(91, 2);
      await idle();
      expect(only(uploads).progress, closeTo(.6, .001));
      expect(repo.finalized, isEmpty);
      transport.end(91, 1);
      await idle();
      expect(repo.finalized, [91]);
      expect(only(uploads).phase, ReelJobPhase.processing);
      expect(repo.renewed, isEmpty, reason: 'nothing asks for the status');
      expect(stored(), hasLength(1), reason: 'kept until it is published');
    },
  );

  test('asking about one reel leaves the others alone', () async {
    final uploads = await uploaded();
    transport.auto = null;
    final id = only(uploads).id;
    uploads.check(id);
    await idle();
    expect(repo.renewed, ['500']);
    uploads.check('unknown');
    video.writeAsBytesSync([1, 2, 3, 4, 5, 6, 7, 8, 9, 10]);
    uploads.enqueue(draft);
    await idle();
    final sent = transport.sent.length;
    uploads.check(uploads.state.jobs.last.id); // Still uploading.
    await idle();
    expect(repo.renewed, ['500']);
    expect(transport.sent, hasLength(sent));
  });

  test('a notification: published, so the local video goes', () async {
    final uploads = await uploaded();
    uploads.refresh();
    await idle();
    expect(only(uploads).phase, ReelJobPhase.processing);
    repo.statusAnswers = ['published'];
    uploads.refresh();
    await idle();
    expect(uploads.state.published!.id, '500');
    expect(uploads.state.publishedRevision, 1);
    expect(uploads.state.jobs, isEmpty);
    expect(stored(), isEmpty);
    expect(await const ReelJobStore().read(), isEmpty);
  });

  test(
    'a notification: failed, with the reason; trying again replaces it',
    () async {
      final uploads = await uploaded();
      repo
        ..statusAnswers = ['failed']
        ..mediaAnswers = [
          const UploadMedia(
            id: 91,
            status: MediaStatus.failed,
            error: 'Too dark',
          ),
        ];
      uploads.refresh();
      await idle();
      expect(only(uploads).phase, ReelJobPhase.failed);
      expect(only(uploads).message, 'Too dark');
      expect(only(uploads).canRetry, isTrue);

      // Opening the app again must not start it over by itself.
      uploads.refresh();
      await idle();
      expect(repo.started, 1);

      repo.statusAnswers = ['processing'];
      uploads.retry(only(uploads).id);
      await idle();
      expect(repo.created, [(91, 'Hi'), (92, 'Hi')]);
      expect(repo.deleted, ['500'], reason: 'the failed reel');
      expect(uploads.state.deleted, {'500'});
      expect(only(uploads).reelId, '501');
      expect(only(uploads).phase, ReelJobPhase.processing);
    },
  );

  test('a lost answer to POST /reels: sent again for the same video', () async {
    repo.createAnswers = [ApiError(message: 'lost', isTimeout: true), null];
    transport.auto = (_, _) => .sent;
    final uploads = cubit()..enqueue(draft);
    await idle();
    expect(only(uploads).phase, ReelJobPhase.failed);
    expect(transport.sent, isEmpty);
    uploads.refresh();
    await idle();
    expect(repo.started, 1);
    expect(repo.created, [(91, 'Hi'), (91, 'Hi')]);
    expect(only(uploads).phase, ReelJobPhase.processing);
  });

  test('a dropped connection resends the missing part only', () async {
    transport.auto = (_, part) => part == 1 ? .failed : .sent;
    final uploads = cubit()..enqueue(draft);
    await idle();
    expect(only(uploads).phase, ReelJobPhase.failed);
    transport
      ..sent.clear()
      ..auto = (_, _) => .sent;
    uploads.refresh();
    await idle();
    expect(transport.sent, [(91, 1)]);
    expect(repo.started, 1);
    expect(repo.finalized, [91]);
  });

  test(
    'after a restart: counts what ended meanwhile, resends the rest',
    () async {
      await (cubit()..enqueue(draft)).stream.firstWhere((_) => true);
      await idle();
      await open.last.close();

      transport = FakeTransport()
        ..queue.add((91, 1))
        ..missed = [const ReelPartEvent(91, 0, outcome: .sent)];
      final uploads = cubit();
      await uploads.restore();
      await idle();
      expect(transport.sent, [(91, 2)], reason: '0 arrived, 1 is still queued');
      expect(repo.created, hasLength(1));
      transport
        ..end(91, 1)
        ..end(91, 2);
      await idle();
      expect(repo.finalized, [91]);
      expect(only(uploads).videoPath, isNotNull);
    },
  );

  test('expired links: a new upload, and the old reel is deleted', () async {
    var now = DateTime.utc(2026, 12, 26, 10);
    repo.expiresAt = DateTime.utc(2026, 12, 26, 16);
    transport.auto = (_, part) => part == 0 ? .sent : .failed;
    final uploads = cubit(now: () => now)..enqueue(draft);
    await idle();
    now = DateTime.utc(2026, 12, 26, 17);
    repo.expiresAt = DateTime.utc(2026, 12, 26, 23);
    transport.auto = (_, _) => .sent;
    uploads.refresh();
    await idle();
    expect(repo.started, 2);
    expect(transport.sent.where((task) => task.$1 == 92), hasLength(3));
    expect(repo.deleted, ['500']);
    expect(repo.finalized, [92]);
  });

  test(
    'refused links are renewed once, however many parts report it',
    () async {
      transport.auto = (media, _) => media == 91 ? .refused : .sent;
      repo.mediaAnswers = [MediaStatus.pending];
      cubit().enqueue(draft);
      await idle();
      expect(repo.started, 2);
      expect(repo.finalized, [92]);
    },
  );

  test('a storage that refuses every link does not loop', () async {
    transport.auto = (_, _) => .refused;
    repo.mediaAnswers = [MediaStatus.pending];
    final uploads = cubit()..enqueue(draft);
    await idle();
    expect(repo.started, 3);
    expect(only(uploads).phase, ReelJobPhase.failed);
  });

  test('a refused link of an upload the server finalized is fine', () async {
    transport.auto = (_, part) => part == 2 ? .refused : .sent;
    repo.mediaAnswers = [MediaStatus.processing];
    final uploads = cubit()..enqueue(draft);
    await idle();
    expect(repo.started, 1);
    expect(repo.finalized, isEmpty);
    expect(only(uploads).phase, ReelJobPhase.processing);
  });

  group('finalize', () {
    ApiError error(int code) => ApiError(message: '$code', statusCode: code);

    test('409 counts as done', () async {
      repo.finalizeAnswers = [error(409)];
      await uploaded();
      expect(repo.finalized, [91]);
      expect(repo.renewed, ['500'], reason: 'it may be decided already');
    });

    test('409 after the server published: done at once', () async {
      repo
        ..finalizeAnswers = [error(409)]
        ..statusAnswers = ['published'];
      transport.auto = (_, _) => .sent;
      final uploads = cubit()..enqueue(draft);
      await idle();
      expect(uploads.state.published!.id, '500');
      expect(stored(), isEmpty);
    });

    test('422 with a failed video shows the reason at once', () async {
      repo
        ..finalizeAnswers = [error(422)]
        ..statusAnswers = ['failed']
        ..mediaAnswers = [
          const UploadMedia(
            id: 91,
            status: MediaStatus.failed,
            error: 'Not a video',
          ),
        ];
      transport.auto = (_, _) => .sent;
      final uploads = cubit()..enqueue(draft);
      await idle();
      expect(only(uploads).message, 'Not a video');
    });

    test('503 is tried again', () async {
      repo.finalizeAnswers = [error(503), null];
      await uploaded();
      expect(repo.finalized, [91, 91]);
    });

    test('422 with a missing part sends the parts again', () async {
      repo
        ..finalizeAnswers = [error(422), null]
        ..mediaAnswers = [MediaStatus.pending];
      await uploaded();
      expect(transport.sent, hasLength(6));
      expect(repo.started, 1);
    });

    test('404: the reel was deleted, so everything stops', () async {
      repo.finalizeAnswers = [error(404)];
      transport.auto = (_, _) => .sent;
      final uploads = cubit()..enqueue(draft);
      await idle();
      expect(uploads.state.jobs, isEmpty);
      expect(stored(), isEmpty);
    });
  });

  test(
    'not enough space: nothing starts, and the message says how much',
    () async {
      free = 0;
      final uploads = cubit()..enqueue(draft);
      await idle();
      expect(repo.started, 0);
      expect(only(uploads).message, contains('Not enough space'));
      expect(only(uploads).message, contains('51 MB'));
      expect(only(uploads).canRetry, isTrue);
      free = 1 << 40;
      uploads.retry(only(uploads).id);
      await idle();
      expect(transport.sent, hasLength(3));
    },
  );

  test('Wait for Wi-Fi is kept, until another answer on Try again', () async {
    transport.auto = (_, _) => .failed;
    final uploads = cubit()..enqueue(draft.copyWith(wifiOnly: true));
    await idle();
    expect(transport.wifiOnly, isTrue);
    expect(only(uploads).size, 10);
    expect(only(uploads).phase, ReelJobPhase.failed);
    uploads.retry(only(uploads).id);
    await idle();
    expect(transport.wifiOnly, isTrue, reason: 'nothing was asked');
    transport.auto = null;
    uploads.retry(only(uploads).id, wifiOnly: false);
    await idle();
    expect(transport.wifiOnly, isFalse);
  });

  group('a large video leaves Wi-Fi', () {
    /// Uploading on Wi-Fi, one of three parts sent.
    Future<ReelUploadCubit> onWifi() async {
      final uploads = cubit()..enqueue(draft.copyWith(wifiOnly: true));
      await idle();
      network.add(false);
      transport.end(91, 0);
      expect(transport.wifiOnly, isTrue);
      expect(only(uploads).paused, isFalse);
      return uploads;
    }

    test('pauses, and goes on when Wi-Fi is back', () async {
      final uploads = await onWifi();
      network.add(true);
      expect(only(uploads).phase, ReelJobPhase.uploading);
      expect(only(uploads).paused, isTrue);
      expect(only(uploads).progress, closeTo(.4, .001));
      expect(notifications.shown, isEmpty, reason: 'the app is on screen');
      network.add(false);
      expect(only(uploads).paused, isFalse);
      transport
        ..end(91, 1)
        ..end(91, 2);
      await idle();
      expect(only(uploads).phase, ReelJobPhase.processing);
      expect(transport.sent, hasLength(3), reason: 'the system held them');
      expect(network.hasListener, isFalse);
    });

    test('Continue sends only the rest, on mobile data', () async {
      final uploads = await onWifi();
      network.add(true);
      transport.sent.clear();
      await uploads.continueOnMobileData(only(uploads).id);
      expect(only(uploads).paused, isFalse);
      expect(transport.wifiOnly, isFalse);
      expect(transport.sent, [(91, 1), (91, 2)]);
      expect(network.hasListener, isFalse, reason: 'never pauses again');
      transport
        ..end(91, 1)
        ..end(91, 2);
      await idle();
      expect(only(uploads).phase, ReelJobPhase.processing);
    });

    test('Continue while the parts are being queued', () async {
      final uploads = cubit()..enqueue(draft.copyWith(wifiOnly: true));
      await uploads.continueOnMobileData(only(uploads).id);
      await idle();
      expect(transport.wifiOnly, isFalse);
      expect(transport.queue, {(91, 0), (91, 1), (91, 2)});
    });

    test('in the background it notifies once, with the same button', () async {
      final uploads = await onWifi();
      final id = only(uploads).id;
      background = true;
      network
        ..add(true)
        ..add(true);
      expect(notifications.shown, [id]);
      notifications.onContinue!(id);
      await idle();
      expect(notifications.hidden, [id]);
      expect(transport.wifiOnly, isFalse);
    });

    test('the notification goes when Wi-Fi or the app is back', () async {
      final uploads = await onWifi();
      final id = only(uploads).id;
      background = true;
      network
        ..add(true)
        ..add(false);
      expect(notifications.hidden, [id]);
      network.add(true);
      expect(notifications.shown, [id, id]);
      uploads.refresh();
      expect(notifications.hidden, [id, id]);
      expect(only(uploads).paused, isTrue);
    });

    test('no notification when it waited from the start', () async {
      final uploads = cubit()..enqueue(draft.copyWith(wifiOnly: true));
      background = true;
      await idle();
      network.add(true);
      expect(only(uploads).paused, isTrue);
      expect(notifications.shown, isEmpty);
    });

    test('a part that gave up meanwhile is sent again on Wi-Fi', () async {
      final uploads = await onWifi();
      network.add(true);
      transport.end(91, 1, .failed);
      expect(only(uploads).paused, isTrue, reason: 'not an error');
      network.add(false);
      await idle();
      expect(only(uploads).phase, ReelJobPhase.uploading);
      expect(transport.queue, {(91, 1), (91, 2)});
    });

    test('a failure reported before the network change shows paused', () async {
      final uploads = await onWifi();
      transport.end(91, 1, .failed);
      expect(only(uploads).phase, ReelJobPhase.failed);
      network.add(true);
      expect(only(uploads).paused, isTrue);
    });

    test('it still pauses after a restart of the app', () async {
      await onWifi();
      await open.removeLast().close();
      transport = FakeTransport()..queue.addAll({(91, 1), (91, 2)});
      network = StreamController<bool>.broadcast(sync: true);
      final uploads = cubit();
      await uploads.restore();
      await idle();
      network.add(true);
      expect(only(uploads).paused, isTrue);
    });

    test('signing out removes the notification', () async {
      final uploads = await onWifi();
      final id = only(uploads).id;
      background = true;
      network.add(true);
      await PreferencesManager().clearSession();
      await idle();
      expect(notifications.hidden, [id]);
      expect(network.hasListener, isFalse);
    });
  });

  test('a small or agreed video ignores the network', () async {
    final uploads = cubit()..enqueue(draft);
    await idle();
    expect(network.hasListener, isFalse);
    expect(only(uploads).paused, isFalse);
  });

  test('a video that is gone cannot be retried', () async {
    video.deleteSync();
    final uploads = cubit()..enqueue(draft);
    await idle();
    expect(only(uploads).canRetry, isFalse);
    expect(repo.started, 0);
  });

  test('the upload quota (429) waits for the user', () async {
    repo.createAnswers = [ApiError(message: 'Slow down', statusCode: 429)];
    final uploads = cubit()..enqueue(draft);
    await idle();
    expect(only(uploads).message, 'Slow down');
    uploads.refresh();
    await idle();
    expect(repo.created, hasLength(1));
  });

  test('discard deletes the reel, the parts and the video', () async {
    final uploads = cubit()..enqueue(draft);
    await idle();
    repo.deleteError = ApiError(message: 'offline', isConnectionError: true);
    expect(await uploads.discard(only(uploads).id), isNotNull);
    expect(uploads.state.jobs, hasLength(1), reason: 'still on the server');
    repo.deleteError = null;
    expect(await uploads.discard(only(uploads).id), isNull);
    expect(repo.deleted, ['500']);
    expect(uploads.state.jobs, isEmpty);
    expect(transport.queue, isEmpty);
    expect(stored(), isEmpty);
  });

  test('signing out stops the uploads and deletes the videos', () async {
    final uploads = cubit()..enqueue(draft);
    await idle();
    await PreferencesManager().clearSession();
    await idle();
    expect(uploads.state.jobs, isEmpty);
    expect(transport.stoppedAll, isTrue);
    expect(stored(), isEmpty);
    expect(await const ReelJobStore().read(), isEmpty);
  });

  test('without uploads the background service is never started', () async {
    final uploads = cubit();
    await uploads.restore();
    uploads.refresh();
    await PreferencesManager().clearSession();
    await idle();
    expect(transport.starts, 0);
    expect(transport.stoppedAll, isFalse);
  });
}
