import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:travibe/core/models/cursor_pagination.dart';
import 'package:dio/dio.dart';
import 'package:travibe/features/saved/data/saved_posts_page.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/core/datasource/remotedata/api_exceptions.dart';
import 'package:travibe/core/datasource/remotedata/api_service.dart';
import 'package:travibe/features/home/data/posts_page_model.dart';
import 'package:travibe/features/home/data/hidden_post_response.dart';
import 'package:travibe/features/home/data/post_model.dart';
import 'package:travibe/features/home/data/report_reason.dart';
import 'package:travibe/features/home/data/feed_page_cache.dart';

enum FeedType { explore, following }

/// Debug builds only: which follow fields [source] sends for each distinct
/// post author on a first page. Logs the author id and those flags only,
/// never names or other personal data.
// TODO(follow-flags): remove once the backend confirms `is_following` /
// `follow_status` on every post author (docs/BACKEND_REQUESTS.md, "Posts:
// always return the viewer's follow state for the post author").
void _logAuthors(String source, Object? data) {
  if (!kDebugMode || data is! List) return;
  final seen = <Object?>{};
  for (final post in data) {
    if (post is! Map || post['user'] is! Map) continue;
    final user = post['user'] as Map;
    if (!seen.add(user['id'])) continue;
    String field(String key) =>
        user.containsKey(key) ? jsonEncode(user[key]) : 'missing';
    debugPrint(
      '[post-author] $source user_id=${field('id')} '
      'is_following=${field('is_following')} '
      'follow_status=${field('follow_status')} '
      'follow_requested=${field('follow_requested')}',
    );
  }
}

class PostsRepo {
  PostsRepo({ApiService? apiService, FeedPageCache? feedCache})
    : _apiService = apiService ?? ApiService(),
      _feedCache = feedCache ?? FeedPageCache();

  final ApiService _apiService;
  final FeedPageCache _feedCache;

  /// The last first page of [feed] saved for this session, if any.
  CachedFeedPage? cachedFirstPage(FeedType feed) => _feedCache.read(feed);

  Future<PostsPageModel> getUserPosts({
    required int userId,
    String? cursor,
    int perPage = 15,
  }) => listPosts(userId: userId, cursor: cursor, perPage: perPage);

  /// GET /posts, with optional author scope; feed timelines have separate routes.
  Future<PostsPageModel> listPosts({
    int? userId,
    String? cursor,
    int perPage = 15,
  }) async {
    if (userId != null && userId < 1) {
      throw ArgumentError('Invalid author pagination');
    }
    final query = cursorQuery(cursor: cursor, perPage: perPage);
    try {
      final response = await _apiService.get(
        'posts',
        queryParameters: {'user_id': ?userId, ...query},
      );
      if (response is! Map<String, dynamic> ||
          response['data'] is! List ||
          response['meta'] is! Map) {
        throw ApiError(
          message: 'Unable to read profile posts. Please try again.',
        );
      }
      for (final raw in response['data'] as List) {
        if (raw is! Map ||
            raw['id'] is! int ||
            (raw['id'] as int) < 1 ||
            (userId != null &&
                (raw['user_id'] is! int || raw['user_id'] != userId))) {
          throw ApiError(
            message:
                'The server returned invalid author posts. Please try again.',
          );
        }
      }
      if (cursor == null) {
        _logAuthors(
          userId == null ? 'GET /posts' : 'GET /posts?user_id=',
          response['data'],
        );
      }
      return PostsPageModel.fromCursorJson(response);
    } on ApiError {
      rethrow;
    } on DioException catch (error) {
      throw ApiExceptions.handleError(error);
    } catch (_) {
      throw ApiError(
        message: 'Unable to load profile posts. Please try again.',
      );
    }
  }

  Future<bool> setSaved(String postId, bool saved) async {
    final id = int.tryParse(postId);
    if (id == null || id < 1) throw ArgumentError.value(postId, 'postId');
    try {
      final response = saved
          ? await _apiService.post('posts/$id/save', {})
          : await _apiService.delete('posts/$id/save');
      if (response is! Map ||
          response['is_saved'] is! bool ||
          response['is_saved'] != saved) {
        throw ApiError(
          message:
              'The server did not confirm the bookmark. Please refresh and try again.',
        );
      }
      return response['is_saved'] as bool;
    } on ApiError {
      rethrow;
    } on DioException catch (e) {
      throw ApiExceptions.handleError(e);
    } catch (_) {
      throw ApiError(
        message: 'Unable to update the bookmark. Please try again.',
      );
    }
  }

  Future<PostsPageModel> getSavedPosts({int page = 1, int perPage = 15}) async {
    if (page < 1 || perPage < 1 || perPage > 100) {
      throw ArgumentError('Invalid saved pagination');
    }
    try {
      final response = await _apiService.get(
        'users/me/saved',
        queryParameters: {'page': page, 'per_page': perPage},
      );
      return parseSavedPostsPage(response, requestedPage: page);
    } on ApiError {
      rethrow;
    } on DioException catch (e) {
      throw ApiExceptions.handleError(e);
    } catch (_) {
      throw ApiError(message: 'Unable to load saved posts. Please try again.');
    }
  }

  /// `DELETE /posts/{post}` (author only; soft delete).
  Future<void> deletePost(String postId) async {
    final id = int.tryParse(postId);
    if (id == null || id < 1) throw ArgumentError.value(postId, 'postId');
    try {
      await _apiService.delete('posts/$id');
      unawaited(_feedCache.removePost(postId));
    } on ApiError {
      rethrow;
    } on DioException catch (e) {
      throw ApiExceptions.handleError(e);
    } catch (_) {
      throw ApiError(message: 'Unable to delete the post. Please try again.');
    }
  }

  /// `PUT /posts/{post}` with `comments_disabled` (author only).
  Future<PostModel> setCommentsDisabled(String postId, bool disabled) async {
    final id = int.tryParse(postId);
    if (id == null || id < 1) throw ArgumentError.value(postId, 'postId');
    try {
      final response = await _apiService.put('posts/$id', {
        'comments_disabled': disabled,
      });
      final data = response is Map ? response['data'] : null;
      if (data is! Map || data['comments_disabled'] != disabled) {
        throw ApiError(
          message:
              'The server did not confirm the commenting change. Please refresh and try again.',
        );
      }
      return PostModel.fromJson(Map<String, dynamic>.from(data));
    } on ApiError {
      rethrow;
    } on DioException catch (e) {
      throw ApiExceptions.handleError(e);
    } catch (_) {
      throw ApiError(message: 'Unable to update commenting. Please try again.');
    }
  }

  /// `POST /reports` with `type: post`. A duplicate pending report is a 422
  /// (see [isAlreadyReported]).
  Future<void> reportPost(
    String postId,
    ReportReason reason, {
    String? description,
  }) async {
    final id = int.tryParse(postId);
    if (id == null || id < 1) throw ArgumentError.value(postId, 'postId');
    await submitReport(
      _apiService,
      type: 'post',
      id: id,
      reason: reason,
      description: description,
    );
  }

  Future<HiddenPostResponse> setHidden(String postId, bool hidden) async {
    final id = int.tryParse(postId);
    if (id == null) throw ArgumentError.value(postId, 'postId');
    final endpoint = 'posts/$id/hide';
    final response = hidden
        ? await _apiService.post(endpoint, {})
        : await _apiService.delete(endpoint);
    final result = HiddenPostResponse.fromJson(response);
    if (result.isHidden != hidden) {
      throw ApiError(
        message: 'The server did not confirm the requested hidden state',
      );
    }
    if (hidden) unawaited(_feedCache.removePost(postId));
    return result;
  }

  Future<PostsPageModel> getPosts({
    FeedType feed = FeedType.explore,
    String? cursor,
    int perPage = 15,
  }) async {
    final query = cursorQuery(cursor: cursor, perPage: perPage);
    final sessionRevision = _feedCache.sessionRevision;
    try {
      final response = await _apiService.get(
        'feed/${feed.name}',
        queryParameters: query,
      );
      if (response is! Map<String, dynamic> ||
          response['data'] is! List ||
          response['meta'] is! Map) {
        throw ApiError(message: 'Invalid feed response format');
      }
      final page = PostsPageModel.fromCursorJson(response);
      if (cursor == null) {
        _logAuthors('GET /feed/${feed.name}', response['data']);
        unawaited(
          _feedCache.write(feed, response, sessionRevision: sessionRevision),
        );
      }
      return page;
    } on ApiError {
      rethrow;
    } on DioException catch (e) {
      throw ApiExceptions.handleError(e);
    } catch (_) {
      throw ApiError(message: 'Unable to read the feed response');
    }
  }
}
