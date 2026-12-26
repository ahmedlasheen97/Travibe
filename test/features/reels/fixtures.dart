import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/media/media_upload_model.dart';
import 'package:travibe/core/models/cursor_pagination.dart';
import 'package:travibe/features/home/data/post_model.dart';
import 'package:travibe/features/reels/data/reel_limits.dart';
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
  ReelLimits uploadLimits = const ReelLimits();

  @override
  Future<CursorPage<PostModel>> feed({String? cursor, int perPage = 10}) async {
    feedCursors.add(cursor);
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
    if (answer is MediaStatus) return UploadMedia(id: mediaId, status: answer);
    throw answer;
  }

  @override
  Future<PostModel> create({required int mediaId, String caption = ''}) async {
    created.add((mediaId, caption));
    if (_next(createAnswers) case final error?) throw error;
    return PostModel.fromJson(reelJson(500, content: caption));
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
