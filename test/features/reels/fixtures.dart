import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/media/media_upload_model.dart';
import 'package:travibe/core/models/cursor_pagination.dart';
import 'package:travibe/features/home/data/post_model.dart';
import 'package:travibe/features/reels/data/reel_files.dart';
import 'package:travibe/features/reels/data/reel_limits.dart';
import 'package:travibe/features/reels/data/reel_notifications.dart';
import 'package:travibe/features/reels/data/reel_transport.dart';
import 'package:travibe/features/reels/data/reel_upload_job.dart';
import 'package:travibe/features/reels/data/reel_upload_session.dart';
import 'package:travibe/features/reels/data/reels_repo.dart';
import 'package:travibe/features/reels/playback/reel_playback.dart';
// Comes with video_player; only its fake below needs it.
// ignore: depend_on_referenced_packages
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

Future<void> signIn() async {
  SharedPreferences.setMockInitialValues({});
  await PreferencesManager().init();
  await PreferencesManager().saveToken('fixture-session');
}

Map<String, dynamic> reelJson(
  int id, {
  int author = 7,
  String token = 'a',
  String content = 'Bali was everything I needed',
}) => {
  'id': id,
  'type': 'reel',
  'user_id': author,
  'user': {
    'id': author,
    'name': 'Ahmed Adel',
    'username': 'ahmed',
    'avatar_url': null,
    'is_following': false,
  },
  'content': content,
  'media': [
    {
      'id': id * 10,
      'type': 'video',
      'status': 'ready',
      'url': 'https://video.test/$id/playlist.m3u8?token=$token',
      'mime_type': 'application/vnd.apple.mpegurl',
      'thumbnail_url': null,
      'duration_seconds': 12,
    },
  ],
  'visibility': 'public',
  'likes_count': 1200,
  'comments_count': 3,
  'is_liked': false,
  'is_saved': false,
  'comments_disabled': false,
  'created_at': '2026-12-25T10:00:00Z',
  'url': 'https://travibeapp.com/posts/$id',
};

PostModel reel(int id, {int author = 7, String token = 'a'}) =>
    PostModel.fromJson(reelJson(id, author: author, token: token));

/// A reel only its author sees: no links yet.
Map<String, dynamic> pendingJson(
  int id, {
  String status = 'processing',
  String content = 'Hi',
}) {
  final json = {...reelJson(id, content: content), 'status': status};
  (json['media'] as List).first
    ..['url'] = null
    ..['status'] = status;
  return json;
}

PostModel pending(int id, {String status = 'processing'}) =>
    PostModel.fromJson(pendingJson(id, status: status));

/// Stands in for the system's background uploads; the test ends each part.
class FakeTransport implements ReelTransport {
  final _events = StreamController<ReelPartEvent>.broadcast(sync: true);

  /// Queued parts: (media, part).
  final queue = <(int, int)>{};
  final sent = <(int, int)>[];

  /// Of the last queued parts.
  bool? wifiOnly;
  int starts = 0;
  bool accepts = true, stoppedAll = false;

  /// Reported by [start], as if they ended while the app was closed.
  List<ReelPartEvent> missed = [];

  /// Ends each part as soon as it is queued.
  ReelPartOutcome? Function(int mediaId, int part)? auto;

  void end(int mediaId, int part, [ReelPartOutcome outcome = .sent]) {
    queue.remove((mediaId, part));
    _events.add(ReelPartEvent(mediaId, part, outcome: outcome));
  }

  void progress(int mediaId, int part, double value) =>
      _events.add(ReelPartEvent(mediaId, part, progress: value));

  @override
  Stream<ReelPartEvent> get events => _events.stream;
  @override
  Future<void> start() async {
    starts++;
    for (final event in missed) {
      _events.add(event);
    }
    missed = [];
  }

  @override
  Future<Set<int>> active(int mediaId) async => {
    for (final (media, part) in queue)
      if (media == mediaId) part,
  };
  @override
  Future<bool> send(ReelUploadJob job, File video, Iterable<int> parts) async {
    if (!accepts) return false;
    wifiOnly = job.draft.wifiOnly;
    final mediaId = job.session!.mediaId;
    for (final part in parts) {
      sent.add((mediaId, part));
      queue.add((mediaId, part));
    }
    scheduleMicrotask(() {
      for (final part in parts) {
        final outcome = auto?.call(mediaId, part);
        if (outcome != null) end(mediaId, part, outcome);
      }
    });
    return true;
  }

  @override
  Future<void> cancel(int mediaId) async =>
      queue.removeWhere((task) => task.$1 == mediaId);
  @override
  Future<void> cancelAll() async {
    stoppedAll = true;
    queue.clear();
  }

  @override
  void close() => unawaited(_events.close());
}

class FakeReelNotifications implements ReelNotifications {
  final shown = <String>[], hidden = <String>[];
  void Function(String jobId)? onContinue;
  @override
  Future<void> start(void Function(String jobId) onContinue) async =>
      this.onContinue = onContinue;
  @override
  Future<void> showPaused(String jobId) async => shown.add(jobId);
  @override
  Future<void> hidePaused(String jobId) async => hidden.add(jobId);
  @override
  void stop() => onContinue = null;
}

/// [ReelFiles] in a test folder, with all the space it wants.
ReelFiles testFiles(Directory folder, {int? Function()? free}) => ReelFiles(
  folder: () async => '${folder.path}/reels',
  freeSpace: (_) async => free?.call(),
  copiesParts: true,
);

CursorPaginationMeta meta({String? next}) => CursorPaginationMeta(
  path: 'https://travibeapp.com/api/v1/feed/reels',
  perPage: 10,
  nextCursor: next,
  prevCursor: null,
);

class FakeReelsRepo extends ReelsRepo {
  FakeReelsRepo({List<PostModel>? reels}) : pages = {null: reels ?? []};

  /// Feed pages by cursor; a page points to the next key.
  final Map<String?, List<PostModel>> pages;
  List<PostModel> mine = [];
  final feedCursors = <String?>[];
  final userReads = <int>[];
  final renewed = <String>[];
  Object? feedError, renewError;

  /// Holds feed answers back until completed.
  Completer<void>? feedGate;

  /// The first page doesn't wait for [feedGate].
  bool gateOnlyMore = false;
  ReelLimits uploadLimits = const ReelLimits();

  @override
  Future<CursorPage<PostModel>> feed({String? cursor, int perPage = 10}) async {
    feedCursors.add(cursor);
    if (cursor != null || !gateOnlyMore) await feedGate?.future;
    if (feedError case final error?) throw error;
    final keys = [...pages.keys];
    final next = keys.indexOf(cursor) + 1;
    return CursorPage(
      items: pages[cursor]!,
      pagination: meta(next: next < keys.length ? keys[next] : null),
    );
  }

  @override
  Future<CursorPage<PostModel>> ofUser(
    int userId, {
    String? cursor,
    int perPage = 18,
  }) async {
    userReads.add(userId);
    return CursorPage(items: mine, pagination: meta());
  }

  @override
  Future<PostModel> reel(String postId) async {
    renewed.add(postId);
    if (renewError case final error?) throw error;
    if (statusAnswers.isNotEmpty) {
      return PostModel.fromJson(switch (_next(statusAnswers)) {
        'published' => reelJson(int.parse(postId)),
        final status => pendingJson(int.parse(postId), status: status),
      });
    }
    return PostModel.fromJson(reelJson(int.parse(postId), token: 'fresh'));
  }

  @override
  Future<ReelLimits> limits() async => uploadLimits;

  // Uploading. Each call takes the next answer; the last one repeats.
  int started = 0;
  int partSize = 4;
  DateTime expiresAt = DateTime.utc(2100);
  List<Object?> finalizeAnswers = [null];
  List<Object> mediaAnswers = [MediaStatus.ready];

  /// `status` of each reel read; empty reads a published reel.
  List<String> statusAnswers = [];
  final deleted = <String>[];
  Object? deleteError;
  List<Object?> createAnswers = [null];
  final finalized = <int>[];
  final created = <(int, String)>[];

  static T _next<T>(List<T> answers) =>
      answers.length > 1 ? answers.removeAt(0) : answers.first;

  @override
  Future<ReelUploadSession> startUpload({
    required String filename,
    required String contentType,
    required int size,
  }) async {
    started++;
    return ReelUploadSession(
      mediaId: 90 + started,
      partSize: partSize,
      partUrls: [
        for (var i = 0; i < (size / partSize).ceil(); i++)
          'https://storage.test/$started/$i',
      ],
      expiresAt: expiresAt,
    );
  }

  @override
  Future<void> finalize(int mediaId) async {
    finalized.add(mediaId);
    if (_next(finalizeAnswers) case final error?) throw error;
  }

  @override
  Future<UploadMedia> media(int mediaId) async {
    final answer = _next(mediaAnswers);
    if (answer is UploadMedia) return answer;
    if (answer is MediaStatus) return UploadMedia(id: mediaId, status: answer);
    throw answer;
  }

  /// One reel per video, 500 for media 91 and up from there.
  @override
  Future<PostModel> create({
    required int mediaId,
    String caption = '',
    String visibility = 'public',
  }) async {
    created.add((mediaId, caption));
    if (_next(createAnswers) case final error?) throw error;
    return PostModel.fromJson(pendingJson(409 + mediaId, content: caption));
  }

  @override
  Future<void> delete(String postId) async {
    if (deleteError case final error?) throw error;
    deleted.add(postId);
  }
}

class FakeVideo {
  FakeVideo(this.uri);
  final String uri;
  // An own cancel future, so disposing finishes inside a widget test's zone.
  final events = StreamController<VideoEvent>(onCancel: () async {});
  bool playing = false, looping = false, disposed = false;
  double volume = 1, speed = 1;
  Duration position = Duration.zero;
}

/// Records every player; [failing] decides which links do not load.
class FakeVideoPlatform extends VideoPlayerPlatform {
  static FakeVideoPlatform install() {
    final fake = FakeVideoPlatform();
    VideoPlayerPlatform.instance = fake;
    ReelPlayback.muted.value = false;
    return fake;
  }

  final videos = <FakeVideo>[];
  bool Function(String uri) failing = (_) => false;
  Duration duration = const Duration(seconds: 12);

  List<FakeVideo> get alive => [
    for (final video in videos)
      if (!video.disposed) video,
  ];

  /// The link of the one playing video.
  String? get playing {
    final list = [
      for (final video in alive)
        if (video.playing) video.uri,
    ];
    if (list.length > 1) throw StateError('Two videos play: $list');
    return list.firstOrNull;
  }

  void fail(FakeVideo video) => video.events.addError(
    PlatformException(code: 'VideoError', message: '403'),
  );

  @override
  Future<void> init() async {}

  @override
  Future<int?> createWithOptions(VideoCreationOptions options) async {
    final video = FakeVideo(options.dataSource.uri ?? '');
    videos.add(video);
    if (failing(video.uri)) {
      fail(video);
    } else {
      video.events.add(
        VideoEvent(
          eventType: VideoEventType.initialized,
          duration: duration,
          size: const Size(1080, 1920),
        ),
      );
    }
    return videos.length - 1;
  }

  @override
  Future<int?> create(DataSource dataSource) => createWithOptions(
    VideoCreationOptions(
      dataSource: dataSource,
      viewType: VideoViewType.textureView,
    ),
  );

  @override
  Stream<VideoEvent> videoEventsFor(int playerId) =>
      videos[playerId].events.stream;
  @override
  Future<void> dispose(int playerId) async => videos[playerId]
    ..disposed = true
    ..playing = false;
  @override
  Future<void> setLooping(int playerId, bool looping) async =>
      videos[playerId].looping = looping;
  @override
  Future<void> play(int playerId) async => videos[playerId].playing = true;
  @override
  Future<void> pause(int playerId) async => videos[playerId].playing = false;
  @override
  Future<void> setVolume(int playerId, double volume) async =>
      videos[playerId].volume = volume;
  @override
  Future<void> seekTo(int playerId, Duration position) async =>
      videos[playerId].position = position;
  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) async =>
      videos[playerId].speed = speed;
  @override
  Future<Duration> getPosition(int playerId) async => videos[playerId].position;
  @override
  Future<void> setMixWithOthers(bool mixWithOthers) async {}
  @override
  Widget buildView(int playerId) => const SizedBox.expand();
  @override
  Widget buildViewWithOptions(VideoViewOptions options) =>
      const SizedBox.expand();
}
