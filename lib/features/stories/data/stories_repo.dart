import 'package:dio/dio.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/core/datasource/remotedata/api_exceptions.dart';
import 'package:travibe/core/datasource/remotedata/api_service.dart';
import 'package:travibe/core/datasource/remotedata/dio_client.dart';
import 'package:travibe/features/home/data/report_reason.dart';
import 'package:travibe/features/stories/data/story_audience.dart';
import 'package:travibe/features/stories/data/story_model.dart';

class StoryCreationUncertain extends ApiError {
  StoryCreationUncertain()
    : super(
        message:
            'We couldn’t confirm your story was posted. We’ll check before trying again.',
      );
}

/// A failed `POST /stories/{id}/reshare`, with plain wording for the toast.
class StoryReshareError extends ApiError {
  StoryReshareError({
    required super.message,
    super.statusCode,
    super.fieldErrors,
    super.isConnectionError,
    super.isTimeout,
    this.reshareGone = false,
  });

  static const fallback = 'Unable to reshare this story. Please try again.';

  factory StoryReshareError.from(ApiError error, Response<dynamic>? response) {
    final fields = error.fieldErrors;
    final already = error.statusCode == 422 && fields.containsKey('story');
    final limit = error.statusCode == 422 && fields.containsKey('stories');
    return StoryReshareError(
      statusCode: error.statusCode,
      fieldErrors: fields,
      isConnectionError: error.isConnectionError,
      isTimeout: error.isTimeout,
      reshareGone:
          already || error.statusCode == 403 || error.statusCode == 404,
      message: already
          ? 'You\'ve already reshared this story.'
          : limit
          ? fields['stories']!.first
          : switch (error.statusCode) {
              403 => 'You can\'t reshare this story.',
              404 => 'This story has expired.',
              _ => response == null ? error.message : fallback,
            },
    );
  }

  /// Resharing can't succeed later (already reshared, not allowed, or the
  /// story expired), so the Reshare button should go away.
  final bool reshareGone;
}

/// A failed `POST /stories/{id}/replies`, with plain wording for the toast.
class StoryReplyError extends ApiError {
  StoryReplyError({
    required super.message,
    super.statusCode,
    super.fieldErrors,
    super.isConnectionError,
    super.isTimeout,
  });

  static const fallback = 'Unable to send your reply. Please try again.';

  factory StoryReplyError.from(ApiError error, Response<dynamic>? response) =>
      StoryReplyError(
        statusCode: error.statusCode,
        fieldErrors: error.fieldErrors,
        isConnectionError: error.isConnectionError,
        isTimeout: error.isTimeout,
        message: switch (error.statusCode) {
          403 => 'You can\'t reply to this story.',
          404 => 'This story is no longer available.',
          _ => response == null ? error.message : fallback,
        },
      );

  /// The story expired or was deleted; replying can't succeed later.
  bool get storyGone => statusCode == 404;
}

class StoriesRepo {
  /// [apiService] sends `POST /reports`; defaults to one over [client].
  StoriesRepo({DioClient? client, ApiService? apiService})
    : this._(client ?? DioClient(), apiService);
  StoriesRepo._(DioClient client, ApiService? apiService)
    : _dio = client.dio,
      _api = apiService ?? ApiService(client: client) {
    _dio.options.connectTimeout ??= const Duration(seconds: 15);
  }
  final Dio _dio;
  final ApiService _api;

  /// `POST /reports` with `type: story`. A duplicate pending report is a 422
  /// (see [isAlreadyReported]).
  Future<void> report(int id, ReportReason reason, {String? description}) {
    if (id < 1) throw ArgumentError.value(id, 'id');
    return submitReport(
      _api,
      type: 'story',
      id: id,
      reason: reason,
      description: description,
    );
  }

  final _pendingViews = <(int, int), Future<void>>{};

  Future<StoriesPage> getStories({int page = 1}) async {
    try {
      final response = await _dio.get(
        'stories',
        queryParameters: {'page': page},
        options: Options(receiveTimeout: const Duration(seconds: 15)),
      );
      if (response.statusCode != 200) throw const FormatException();
      final result = StoriesPage.fromJson(response.data);
      if (result.page != page) throw const FormatException();
      return result;
    } on DioException catch (e) {
      throw ApiExceptions.handleError(e);
    } on FormatException {
      throw ApiError(message: 'Unable to read Stories. Please retry.');
    }
  }

  /// `GET /users/{user}/stories`: [author]'s active Stories the caller may
  /// open, as a group played oldest → newest. Null when there are none to
  /// show (empty list, a block, `403` or `404`). Tagged with the session
  /// revision so a response for a previous account is cancelled.
  Future<StoryGroup?> getUserStories(StoryAuthor author) async {
    storyId(author.id);
    try {
      final response = await _dio.get(
        'users/${author.id}/stories',
        options: Options(
          receiveTimeout: const Duration(seconds: 15),
          extra: {'sessionRevision': PreferencesManager().sessionRevision},
        ),
      );
      if (response.statusCode != 200) throw const FormatException();
      final data = storyObject(response.data)['data'];
      if (data is! List) throw const FormatException('Invalid Stories list');
      if (data.isEmpty) return null;
      return StoryGroup.ofNewestFirst(author, data.map(StorySummary.fromJson));
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 403 || status == 404) return null;
      throw ApiExceptions.handleError(e);
    } on FormatException {
      throw ApiError(message: 'Unable to read Stories. Please retry.');
    }
  }

  Future<StoryDetail> getStory(int id) async {
    storyId(id);
    try {
      final response = await _dio.get(
        'stories/$id',
        options: Options(receiveTimeout: const Duration(seconds: 15)),
      );
      if (response.statusCode != 200) throw const FormatException();
      final result = StoryDetail.fromJson(storyObject(response.data)['data']);
      if (result.id != id) throw const FormatException();
      return result;
    } on DioException catch (e) {
      throw ApiExceptions.handleError(e);
    } on FormatException {
      throw ApiError(message: 'Unable to read this Story. Please retry.');
    }
  }

  /// `POST /stories/{id}/reshare`: reshares a story the caller is mentioned
  /// in as a new story of theirs. [visibility] is omitted when null (the API
  /// defaults to `public`). Errors become a [StoryReshareError] with a
  /// user-facing message.
  Future<void> reshare(int id, {StoryAudience? visibility}) async {
    storyId(id);
    try {
      final response = await _dio.post(
        'stories/$id/reshare',
        data: {if (visibility != null) 'visibility': visibility.visibility},
        // JSON, so a 422's `errors` (story / stories) can be told apart.
        options: Options(receiveTimeout: const Duration(seconds: 15)),
      );
      final status = response.statusCode;
      if (status == null || status < 200 || status >= 300) {
        throw StoryReshareError(
          message: StoryReshareError.fallback,
          statusCode: status,
        );
      }
    } on DioException catch (e) {
      throw StoryReshareError.from(ApiExceptions.handleError(e), e.response);
    }
  }

  /// `POST /stories/{id}/replies`: sends [text] as a chat message to the
  /// story's owner (the resharer, for a reshare). Tagged with the session
  /// revision so a reply from a previous account is cancelled. Errors become
  /// a [StoryReplyError] with a user-facing message.
  Future<void> reply(int id, String text) async {
    storyId(id);
    final body = text.trim();
    if (body.isEmpty || body.length > 5000) {
      throw StoryReplyError(message: StoryReplyError.fallback);
    }
    try {
      final response = await _dio.post(
        'stories/$id/replies',
        data: {'type': 'text', 'body': body},
        options: Options(
          receiveTimeout: const Duration(seconds: 15),
          extra: {'sessionRevision': PreferencesManager().sessionRevision},
        ),
      );
      if (response.statusCode != 201) {
        throw StoryReplyError(
          message: StoryReplyError.fallback,
          statusCode: response.statusCode,
        );
      }
    } on DioException catch (e) {
      throw StoryReplyError.from(ApiExceptions.handleError(e), e.response);
    }
  }

  /// The view response envelope is not verified. Confirm transport success only;
  /// counts and flags are reconciled through the documented detail GET resource.
  Future<void> recordView(int id) {
    storyId(id);
    final key = (PreferencesManager().sessionRevision, id);
    final pending = _pendingViews[key];
    if (pending != null) return pending;
    late final Future<void> request;
    request = _sendView(id).whenComplete(() {
      if (identical(_pendingViews[key], request)) _pendingViews.remove(key);
    });
    _pendingViews[key] = request;
    return request;
  }

  Future<void> _sendView(int id) async {
    try {
      final response = await _dio.post(
        'stories/$id/view',
        options: Options(
          responseType: ResponseType.plain,
          receiveTimeout: const Duration(seconds: 15),
        ),
      );
      final status = response.statusCode;
      if (status == null || status < 200 || status >= 300) {
        throw ApiError(
          message: 'Unable to confirm this view.',
          statusCode: status,
        );
      }
    } on DioException catch (e) {
      throw ApiExceptions.handleError(e);
    }
  }

  /// Mutation bodies are unverified; accept HTTP success without decoding JSON.
  /// The caller reconciles flags/counts through the documented detail resource.
  Future<void> likeStory(int id, {CancelToken? cancelToken}) =>
      _setStoryLiked(id, true, cancelToken);

  Future<void> unlikeStory(int id, {CancelToken? cancelToken}) =>
      _setStoryLiked(id, false, cancelToken);

  Future<void> _setStoryLiked(int id, bool liked, CancelToken? token) async {
    storyId(id);
    try {
      final response = await _dio.request<dynamic>(
        'stories/$id/like',
        cancelToken: token,
        options: Options(
          method: liked ? 'POST' : 'DELETE',
          responseType: ResponseType.plain,
          receiveTimeout: const Duration(seconds: 15),
        ),
      );
      final status = response.statusCode;
      if (status == null || status < 200 || status >= 300) {
        throw ApiError(
          message: 'Unable to update this Story like.',
          statusCode: status,
        );
      }
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      throw ApiError(
        statusCode: status,
        message: switch (status) {
          401 => 'Your session has expired. Please sign in again.',
          403 => 'You do not have access to this Story.',
          404 => 'This Story has expired or is no longer available.',
          422 => 'This Story like could not be updated.',
          429 => 'Too many requests. Please wait before trying again.',
          _ =>
            error.response == null
                ? ApiExceptions.handleError(error).message
                : 'Unable to update this Story like. Please retry.',
        },
      );
    }
  }

  Future<void> deleteStory(int id) async {
    storyId(id);
    try {
      final response = await _dio.delete(
        'stories/$id',
        options: Options(receiveTimeout: const Duration(seconds: 15)),
      );
      if (response.statusCode != 200 ||
          storyObject(response.data)['message'] is! String) {
        throw const FormatException();
      }
    } on DioException catch (e) {
      throw ApiExceptions.handleError(e);
    } on FormatException {
      throw ApiError(
        message:
            'Deletion could not be confirmed. Refresh Stories before retrying.',
      );
    }
  }

  Future<StoryViewersPage> getViewers(
    int id, {
    int page = 1,
    int perPage = 15,
  }) async {
    storyId(id);
    try {
      final response = await _dio.get(
        'stories/$id/viewers',
        queryParameters: {'page': page, 'per_page': perPage},
        options: Options(receiveTimeout: const Duration(seconds: 15)),
      );
      if (response.statusCode != 200) throw const FormatException();
      final result = StoryViewersPage.fromJson(response.data);
      if (result.page != page) throw const FormatException();
      return result;
    } on DioException catch (e) {
      throw ApiExceptions.handleError(e);
    } on FormatException {
      throw ApiError(message: 'Unable to read Story viewers.');
    }
  }

  /// Read-only check after an uncertain `POST /stories`: returns the caller's
  /// Story that claimed [mediaId], or null if no Story was created. Throws if
  /// the answer cannot be determined (then nothing may be re-posted yet).
  ///
  /// `GET /media/{id}` reports `mediable_type`/`mediable_id` once media is
  /// claimed. Its docs name posts and comments only, so the caller's own
  /// active Stories are also checked by photo id.
  Future<StoryDetail?> findStoryByMedia(int mediaId) async {
    storyId(mediaId);
    try {
      final response = await _dio.get(
        'media/$mediaId',
        options: Options(receiveTimeout: const Duration(seconds: 15)),
      );
      if (response.statusCode != 200) throw const FormatException();
      final media = storyObject(storyObject(response.data)['data']);
      final type = media['mediable_type'];
      final owner = media['mediable_id'];
      if (type is String && owner is int && owner > 0) {
        if (!type.toLowerCase().contains('story')) return null;
        final story = await getStory(owner);
        return story.isMine && story.media.id == mediaId ? story : null;
      }
      // Fallback: the caller's group comes first and holds at most 10 Stories.
      final page = await getStories();
      if (page.groups.isEmpty) return null;
      for (final summary in page.groups.first.stories) {
        final story = await getStory(summary.id);
        if (!story.isMine) return null;
        if (story.media.id == mediaId) return story;
      }
      return null;
    } on DioException catch (e) {
      throw ApiExceptions.handleError(e);
    } on FormatException {
      throw ApiError(
        message: 'Unable to confirm whether the Story was posted.',
      );
    }
  }

  Future<StoryDetail> create(
    CreateStoryRequest request, {
    CancelToken? cancelToken,
  }) async {
    final payload = request.toJson();
    try {
      final response = await _dio.post(
        'stories',
        data: payload,
        cancelToken: cancelToken,
        options: Options(
          sendTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 30),
        ),
      );
      if (response.statusCode != 201) throw StoryCreationUncertain();
      final result = StoryDetail.fromJson(storyObject(response.data)['data']);
      if (result.media.id != request.mediaId ||
          result.visibility != request.draft.audience.visibility ||
          !result.isMine) {
        throw StoryCreationUncertain();
      }
      return result;
    } on FormatException {
      throw StoryCreationUncertain();
    } on DioException catch (e) {
      // A response timeout, lost connection after dispatch, server error or
      // cancellation may follow creation. No invented idempotency key/retry.
      if (e.response == null || (e.response?.statusCode ?? 0) >= 500) {
        throw StoryCreationUncertain();
      }
      throw ApiExceptions.handleError(e);
    }
  }
}
