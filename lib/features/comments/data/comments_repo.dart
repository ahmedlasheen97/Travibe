import 'package:travibe/core/models/cursor_pagination.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/core/datasource/remotedata/api_service.dart';
import 'package:travibe/features/comments/data/comment_model.dart';
import 'package:travibe/features/home/data/report_reason.dart';
import 'package:travibe/l10n/l10n.dart';

class CommentsRepo {
  CommentsRepo({ApiService? apiService}) : _api = apiService ?? ApiService();
  final ApiService _api;

  Future<CommentsPage> list(
    int postId, {
    int? parentId,
    String? cursor,
    int perPage = 15,
  }) async {
    final query = cursorQuery(cursor: cursor, perPage: perPage);
    final response = await _api.get(
      'posts/$postId/comments',
      queryParameters: {
        ...query,
        if (parentId != null) 'parent_id': parentId.toString(),
      },
    );
    final result = CommentsPage.fromJson(response);
    if (result.comments.any(
      (c) => c.postId != postId || c.parentId != parentId,
    )) {
      throw ApiError(message: L10n.current.commentsReturnedDifferentThread);
    }
    return result;
  }

  CommentModel _comment(dynamic response, int postId, {int? id}) {
    if (response is! Map || response['data'] is! Map) {
      throw ApiError(message: L10n.current.invalidCommentResponse);
    }
    final result = CommentModel.fromJson(
      Map<String, dynamic>.from(response['data']),
    );
    if (result.postId != postId || (id != null && result.id != id)) {
      throw ApiError(message: L10n.current.commentReturnedDifferentResource);
    }
    return result;
  }

  Future<CommentModel> get(int postId, int id) async =>
      _comment(await _api.get('posts/$postId/comments/$id'), postId, id: id);

  Future<CommentModel> create(int postId, CommentTextRequest request) async {
    final result = _comment(
      await _api.post('posts/$postId/comments', request.toJson()),
      postId,
    );
    if (result.parentId != request.parentId) {
      throw ApiError(message: L10n.current.commentReturnedDifferentThread);
    }
    return result;
  }

  Future<CommentModel> edit(
    int postId,
    int id,
    CommentTextRequest request,
  ) async => _comment(
    await _api.put('posts/$postId/comments/$id', {
      'content': request.toJson()['content'],
    }),
    postId,
    id: id,
  );

  Future<void> delete(int postId, int id) async {
    final response = await _api.delete('posts/$postId/comments/$id');
    if (response is! Map || response['message'] is! String) {
      throw ApiError(message: L10n.current.invalidCommentDeletionResponse);
    }
  }

  /// `POST /reports` with `type: comment`. A duplicate pending report is a
  /// 422 (see [isAlreadyReported]).
  Future<void> report(int id, ReportReason reason, {String? description}) {
    if (id < 1) throw ArgumentError.value(id, 'id');
    return submitReport(
      _api,
      type: 'comment',
      id: id,
      reason: reason,
      description: description,
    );
  }

  Future<CommentModel> restore(int postId, int id) async => _comment(
    await _api.post('posts/$postId/comments/$id/restore', {}),
    postId,
    id: id,
  );

  /// Deletion can cascade, so only the backend can supply the resulting count.
  Future<int> commentCount(int postId) async {
    final response = await _api.get('posts/$postId');
    final data = response is Map ? response['data'] : null;
    if (data is! Map ||
        data['id'] != postId ||
        data['comments_count'] is! int ||
        (data['comments_count'] as int) < 0) {
      throw ApiError(message: L10n.current.serverDidNotReturnCommentCount);
    }
    return data['comments_count'] as int;
  }
}
