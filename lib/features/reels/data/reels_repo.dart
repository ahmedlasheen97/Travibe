import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/core/datasource/remotedata/api_service.dart';
import 'package:travibe/core/media/media_upload_model.dart';
import 'package:travibe/core/models/cursor_pagination.dart';
import 'package:travibe/features/home/data/post_model.dart';
import 'package:travibe/features/reels/data/reel_limits.dart';
import 'package:travibe/features/reels/data/reel_upload_session.dart';
import 'package:travibe/l10n/l10n.dart';

/// Reel endpoints. A reel is a post, so like, save, hide, report, delete and
/// comments go through the post repositories with its id.
class ReelsRepo {
  ReelsRepo({ApiService? api}) : _api = api ?? ApiService();
  final ApiService _api;

  /// Last limits the server sent, shared by every instance.
  static ReelLimits? _limits;
  static void resetLimits() => _limits = null;

  /// `GET /feed/reels`: public reels, newest first.
  Future<CursorPage<PostModel>> feed({String? cursor, int perPage = 10}) =>
      _page('feed/reels', cursorQuery(cursor: cursor, perPage: perPage));

  /// `GET /posts?user_id=&type=reel`: one profile's reels. My own list also
  /// has the ones that are processing or failed.
  Future<CursorPage<PostModel>> ofUser(
    int userId, {
    String? cursor,
    int perPage = 18,
  }) => _page('posts', {
    'user_id': userId,
    'type': 'reel',
    ...cursorQuery(cursor: cursor, perPage: perPage),
  });

  /// `GET /posts/{post}`: its status, and new signed playback links.
  Future<PostModel> reel(String postId) => _guard(() async {
    final response = await _api.get('posts/$postId');
    final reel = _parse(response is Map ? response['data'] : null);
    if (reel == null) throw const FormatException('Not a reel');
    return reel;
  });

  /// Current upload limits; asks the feed once when none are known yet.
  Future<ReelLimits> limits() async {
    if (_limits == null) {
      try {
        await feed(perPage: 1);
      } catch (_) {
        // Offline or refused: the documented limits apply.
      }
    }
    return _limits ?? const ReelLimits();
  }

  Future<ReelUploadSession> startUpload({
    required String filename,
    required String contentType,
    required int size,
  }) => _guard(
    () async => ReelUploadSession.fromJson(
      await _api.post('reels/uploads', {
        'filename': filename,
        'content_type': contentType,
        'size': size,
      }),
      size: size,
    ),
  );

  Future<void> finalize(int mediaId) =>
      _api.post('media/$mediaId/finalize', {});

  Future<UploadMedia> media(int mediaId) => _guard(
    () async => UploadMedia.fromEnvelope(
      await _api.get('media/$mediaId'),
      expectedType: 'video',
    ),
  );

  /// `POST /reels`, right after [startUpload]: the server publishes the reel
  /// when its video is ready. Sending it again returns the same reel.
  Future<PostModel> create({
    required int mediaId,
    String caption = '',
    String visibility = 'public',
  }) => _guard(() async {
    final text = caption.trim();
    final response = await _api.post('reels', {
      'media_id': mediaId,
      if (text.isNotEmpty) 'content': text,
      'visibility': visibility,
    });
    final reel = _parse(response is Map ? response['data'] : null);
    if (reel == null) throw const FormatException('Not a reel');
    return reel;
  });

  /// `DELETE /posts/{post}`; a reel that is already gone counts as deleted.
  Future<void> delete(String postId) async {
    try {
      await _api.delete('posts/$postId');
    } on ApiError catch (error) {
      if (error.statusCode != 404) rethrow;
    }
  }

  Future<CursorPage<PostModel>> _page(
    String endpoint,
    Map<String, dynamic> query,
  ) => _guard(() async {
    final response = await _api.get(endpoint, queryParameters: query);
    if (response is! Map || response['data'] is! List) {
      throw const FormatException('Invalid reels page');
    }
    if (endpoint == 'feed/reels') {
      _limits = ReelLimits.fromMeta(
        response['meta'],
        fallback: _limits ?? const ReelLimits(),
      );
    }
    return CursorPage(
      // One unplayable row must not hide the rest of the page.
      items: (response['data'] as List).map(_parse).nonNulls,
      pagination: CursorPaginationMeta.fromJson(response['meta']),
    );
  });

  static PostModel? _parse(Object? json) {
    if (json is! Map || json['id'] is! int) return null;
    final post = PostModel.fromJson(Map<String, dynamic>.from(json));
    // A reel that is not published yet has no video link.
    return post.isReel && (!post.isPublished || reelVideoUri(post) != null)
        ? post
        : null;
  }

  Future<T> _guard<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on ApiError {
      rethrow;
    } catch (_) {
      throw ApiError(message: L10n.current.unableLoadReelsTryAgain);
    }
  }
}

/// The reel's playlist, https only.
Uri? reelVideoUri(PostModel reel) {
  final uri = reel.media.isEmpty ? null : Uri.tryParse(reel.media.first.url);
  return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty
      ? uri
      : null;
}
