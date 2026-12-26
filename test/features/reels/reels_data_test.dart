import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/core/datasource/remotedata/api_service.dart';
import 'package:travibe/features/chats/data/chat_models.dart';
import 'package:travibe/features/home/data/post_model.dart';
import 'package:travibe/features/reels/data/reel_limits.dart';
import 'package:travibe/features/reels/data/reel_upload_job.dart';
import 'package:travibe/features/reels/data/reel_upload_session.dart';
import 'package:travibe/features/reels/data/reel_video_check.dart';
import 'package:travibe/features/reels/data/reels_repo.dart';
import '../../helpers/cursor_fixtures.dart';
import 'fixtures.dart';

class Api extends ApiService {
  final calls = <(String, String, Object?)>[];
  Object? response;

  Future<dynamic> _answer(String method, String endpoint, Object? data) async {
    calls.add((method, endpoint, data));
    if (response case final ApiError error) throw error;
    return response;
  }

  @override
  Future<dynamic> get(
    String endpoint, {
    Map<String, dynamic>? queryParameters,
  }) => _answer('GET', endpoint, queryParameters);
  @override
  Future<dynamic> delete(String endpoint) => _answer('DELETE', endpoint, null);
  @override
  Future<dynamic> post(String endpoint, Map<String, dynamic> data) =>
      _answer('POST', endpoint, data);
}

void main() {
  late Api api;
  late ReelsRepo repo;
  setUp(() {
    ReelsRepo.resetLimits();
    api = Api();
    repo = ReelsRepo(api: api);
  });

  group('repository', () {
    test('the feed drops posts and reels without a playable link', () async {
      final broken = reelJson(2);
      (broken['media'] as List).first['url'] = null;
      api.response = cursorEnvelope(
        data: [
          reelJson(1),
          broken,
          {...reelJson(3), 'type': 'post'},
        ],
        next: 'n',
      );
      final page = await repo.feed(cursor: 'c');
      expect(page.items.map((reel) => reel.id), ['1']);
      expect(page.pagination.nextCursor, 'n');
      expect(api.calls.single.$2, 'feed/reels');
      expect((api.calls.single.$3 as Map)['cursor'], 'c');
      expect(page.items.single.isReel, isTrue);
      expect(page.items.single.media.single.isVideo, isTrue);
    });

    test("one profile's reels use the posts list", () async {
      api.response = cursorEnvelope(data: [reelJson(1)]);
      await repo.ofUser(7);
      expect(api.calls.single.$2, 'posts');
      expect(api.calls.single.$3, containsPair('type', 'reel'));
      expect(api.calls.single.$3, containsPair('user_id', 7));
    });

    test('create sends the media, the caption and public visibility', () async {
      api.response = {'data': reelJson(9)};
      await repo.create(mediaId: 4, caption: '  Hi  ');
      await repo.create(mediaId: 4, caption: '  ');
      expect(
        api.calls.first,
        (
          'POST',
          'reels',
          {'media_id': 4, 'content': 'Hi', 'visibility': 'public'},
        ).matches,
      );
      expect((api.calls.last.$3 as Map).containsKey('content'), isFalse);
    });

    test('my own list keeps reels that are not published yet', () async {
      final broken = reelJson(3);
      (broken['media'] as List).first['url'] = null;
      api.response = cursorEnvelope(
        data: [
          pendingJson(1),
          pendingJson(2, status: 'failed'),
          broken,
          reelJson(4),
        ],
      );
      final items = (await repo.ofUser(7)).items;
      expect(items.map((reel) => reel.id), ['1', '2', '4']);
      expect(items.map((reel) => reel.status), [
        PostStatus.processing,
        PostStatus.failed,
        PostStatus.published,
      ]);
    });

    test('deleting a reel that is already gone succeeds', () async {
      api.response = ApiError(message: 'gone', statusCode: 404);
      await repo.delete('5');
      expect(api.calls.single.$2, 'posts/5');
      api.response = ApiError(message: 'no', statusCode: 403);
      await expectLater(repo.delete('5'), throwsA(isA<ApiError>()));
    });

    test('limits: documented ones, until the server sends others', () async {
      api.response = cursorEnvelope(data: []);
      expect((await repo.limits()).maxBytes, 1024 * 1024 * 1024);
      expect((await repo.limits()).maxDuration.inSeconds, 90);
      final envelope = cursorEnvelope(data: []);
      (envelope['meta'] as Map)['limits'] = {
        'max_bytes': 2 * 1024 * 1024 * 1024,
        'max_duration_seconds': 120,
      };
      api.response = envelope;
      await repo.feed();
      final limits = await repo.limits();
      expect(limits.sizeLabel, '2 GB');
      expect(limits.maxDuration.inSeconds, 120);
    });

    test('limits stay usable offline', () async {
      api.response = ApiError(message: 'offline', isConnectionError: true);
      expect((await repo.limits()).sizeLabel, '1 GB');
    });
  });

  test('upload links must be https and cover the whole file', () {
    Map<String, dynamic> json(List<String> urls) => {
      'media': {'id': 1, 'status': 'pending'},
      'part_size': 4,
      'part_urls': urls,
      'expires_at': '2026-12-26T10:00:00Z',
    };
    final session = ReelUploadSession.fromJson(
      json(['https://s.test/0', 'https://s.test/1']),
      size: 6,
    );
    expect(session.mediaId, 1);
    for (final urls in [
      ['https://s.test/0'],
      ['http://s.test/0', 'https://s.test/1'],
    ]) {
      expect(
        () => ReelUploadSession.fromJson(json(urls), size: 6),
        throwsFormatException,
      );
    }
  });

  test('a saved job survives a restart; a damaged one is dropped', () {
    final job =
        ReelUploadJob(
              id: 'a',
              draft: const ReelDraft(
                path: '/tmp/a.mp4',
                filename: 'reel.mp4',
                contentType: 'video/mp4',
                size: 6,
                caption: 'Hi',
                wifiOnly: true,
              ),
            )
            .started(
              ReelUploadSession(
                mediaId: 3,
                partSize: 4,
                partUrls: const ['https://s.test/0', 'https://s.test/1'],
                expiresAt: DateTime.utc(2026, 12, 27),
              ),
            )
            .copyWith(kept: true, reelId: '9', doneParts: {1}, replaces: {'8'});
    final copy = ReelUploadJob.tryParse(job.toJson())!;
    expect(copy.toJson(), job.toJson());
    expect(ReelUploadJob.tryParse({'id': 'a'}), isNull);
    expect(
      ReelUploadJob.tryParse(job.toJson()..remove('v')),
      isNull,
      reason: 'saved by a test build with the old flow',
    );
  });

  test('a shared reel card never uses the playlist as its image', () {
    Map<String, dynamic> card(String? thumbnail) => {
      'id': 1,
      'media': [
        {
          'type': 'video',
          'url': 'https://video.test/playlist.m3u8',
          'thumbnail_url': thumbnail,
        },
      ],
    };
    expect(ChatSharedPost.tryParse(card(null))!.imageUrl, isNull);
    expect(
      ChatSharedPost.tryParse(card('https://video.test/t.jpg'))!.imageUrl,
      Uri.parse('https://video.test/t.jpg'),
    );
  });

  group('video check', () {
    late Directory folder;
    setUp(() => folder = Directory.systemTemp.createTempSync('reel-check'));
    tearDown(() => folder.deleteSync(recursive: true));

    String file(List<int> bytes) =>
        (File('${folder.path}/IMG_private.bin')..writeAsBytesSync(bytes)).path;
    List<int> ftyp(String brand) => [
      0,
      0,
      0,
      24,
      ...'ftyp$brand'.codeUnits,
      ...Uint8List(40),
    ];
    Future<ReelDraft> check(
      String path, {
      int seconds = 10,
      ReelLimits limits = const ReelLimits(),
    }) => ReelVideoCheck(durationOf: (_) async => Duration(seconds: seconds))(
      path,
      limits,
    );
    Matcher rejects(String text) => throwsA(
      isA<ReelVideoRejected>().having(
        (e) => e.message,
        'message',
        contains(text),
      ),
    );

    test('reads the type from the file and renames it', () async {
      final mp4 = await check(file(ftyp('isom')));
      expect(mp4.contentType, 'video/mp4');
      expect(mp4.filename, matches(RegExp(r'^reel-\d+\.mp4$')));
      expect((await check(file(ftyp('qt  ')))).contentType, 'video/quicktime');
      expect(
        (await check(
          file([0x1A, 0x45, 0xDF, 0xA3, ...'....webm'.codeUnits]),
        )).contentType,
        'video/webm',
      );
    });

    test('rejects other files, long videos and large ones', () async {
      await expectLater(check(file([1, 2, 3])), rejects('MP4, MOV or WebM'));
      await expectLater(check(file(ftyp('3gp4'))), rejects('MP4, MOV or WebM'));
      await expectLater(
        check('${folder.path}/missing.mp4'),
        rejects('no longer on this phone'),
      );
      final path = file(ftyp('isom'));
      await check(path, seconds: 90);
      await expectLater(check(path, seconds: 91), rejects('up to 90 seconds'));
      await expectLater(
        check(path, limits: const ReelLimits(maxBytes: 10)),
        rejects('too large'),
      );
    });
  });
}

extension on (String, String, Object?) {
  Matcher get matches => predicate<(String, String, Object?)>(
    (call) =>
        call.$1 == $1 &&
        call.$2 == $2 &&
        equals($3).matches(call.$3, <Object?, Object?>{}),
    '$this',
  );
}
