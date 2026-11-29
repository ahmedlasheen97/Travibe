import 'dart:convert';

import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/features/home/data/posts_page_model.dart';
import 'package:travibe/features/home/data/posts_repo.dart';

typedef CachedFeedPage = ({PostsPageModel page, DateTime savedAt});

/// Last first page of each Home feed for the signed-in session, so Home opens
/// on real posts and refreshes in the background.
///
/// Stores the server's own JSON (not re-serialized models) so presence-based
/// flags like `hasLikeState` survive exactly. Owned by the session token: a
/// different account never reads it, and logout's `clearSession` removes it.
class FeedPageCache {
  FeedPageCache({PreferencesManager? preferences, DateTime Function()? clock})
    : _prefs = preferences ?? PreferencesManager(),
      _clock = clock ?? DateTime.now;

  static const keyPrefix = 'home_feed_cache_v1_';
  static String keyFor(FeedType feed) => '$keyPrefix${feed.name}';

  final PreferencesManager _prefs;
  final DateTime Function() _clock;
  int get sessionRevision => _prefs.sessionRevision;

  CachedFeedPage? read(FeedType feed) {
    try {
      final data = _entry(feed);
      if (data == null || data['savedAt'] is! int || data['page'] is! Map) {
        return null;
      }
      return (
        page: PostsPageModel.fromCursorJson(
          Map<String, dynamic>.from(data['page'] as Map),
        ),
        savedAt: DateTime.fromMillisecondsSinceEpoch(data['savedAt'] as int),
      );
    } catch (_) {
      return null;
    }
  }

  /// Saves [page] (a raw `feed/*` response) unless [sessionRevision] is stale,
  /// so a response that outlived its account is never stored for the next.
  Future<void> write(
    FeedType feed,
    Map<String, dynamic> page, {
    required int sessionRevision,
  }) async {
    final owner = _prefs.sessionToken;
    if (owner == null ||
        owner.isEmpty ||
        sessionRevision != _prefs.sessionRevision) {
      return;
    }
    try {
      await _prefs.setString(
        keyFor(feed),
        jsonEncode({
          'owner': owner,
          'savedAt': _clock().millisecondsSinceEpoch,
          'page': {'data': page['data'], 'meta': page['meta']},
        }),
      );
    } catch (_) {
      // Best effort: the cache only speeds up the next open.
    }
  }

  /// Drops a deleted or hidden post from every cached feed.
  Future<void> removePost(String postId) async {
    for (final feed in FeedType.values) {
      try {
        final data = _entry(feed);
        final page = data?['page'];
        if (page is! Map || page['data'] is! List) continue;
        final posts = page['data'] as List;
        final kept = [
          for (final post in posts)
            if (post is! Map || '${post['id']}' != postId) post,
        ];
        if (kept.length == posts.length) continue;
        page['data'] = kept;
        await _prefs.setString(keyFor(feed), jsonEncode(data));
      } catch (_) {
        // Best effort, like write.
      }
    }
  }

  Map<String, dynamic>? _entry(FeedType feed) {
    final owner = _prefs.sessionToken;
    if (owner == null || owner.isEmpty) return null;
    final raw = _prefs.getString(keyFor(feed));
    if (raw == null) return null;
    final data = jsonDecode(raw);
    if (data is! Map<String, dynamic> || data['owner'] != owner) return null;
    return data;
  }
}
