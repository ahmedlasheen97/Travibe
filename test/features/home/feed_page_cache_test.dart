import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/core/datasource/remotedata/api_service.dart';
import 'package:travibe/features/home/cubit/posts_cubit.dart';
import 'package:travibe/features/home/data/feed_page_cache.dart';
import 'package:travibe/features/home/data/posts_page_model.dart';
import 'package:travibe/features/home/data/posts_repo.dart';

import '../../helpers/cursor_fixtures.dart';

Map<String, dynamic> _post(int id, {bool? liked}) => {
  'id': id,
  'content': 'Post $id',
  if (liked != null) ...{'is_liked': liked, 'likes_count': liked ? 3 : 0},
};

Map<String, dynamic> _envelope(List<int> ids, {String? next}) => {
  ...cursorEnvelope(data: [for (final id in ids) _post(id)], next: next),
};

/// Serves `feed/*` from [pages] (or [error]) and records every request.
class _Api extends ApiService {
  final requests = <String>[];
  final deletes = <String>[];
  Map<String, dynamic> Function(String endpoint, String? cursor) pages =
      (_, _) => _envelope([1, 2], next: 'next/+opaque==');
  Object? error;
  Completer<void>? gate;

  @override
  Future<dynamic> get(
    String endpoint, {
    Map<String, dynamic>? queryParameters,
  }) async {
    requests.add(endpoint);
    await gate?.future;
    if (error != null) throw error!;
    return pages(endpoint, queryParameters?['cursor'] as String?);
  }

  @override
  Future<dynamic> delete(String endpoint) async {
    deletes.add(endpoint);
    return null;
  }
}

List<String> _ids(PostsCubit cubit) =>
    (cubit.state as PostsLoaded).posts.map((post) => post.id).toList();

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  late PreferencesManager prefs;
  late DateTime now;
  DateTime clock() => now;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = PreferencesManager();
    await prefs.init();
    await prefs.clearSession();
    await prefs.saveToken('token-a');
    now = DateTime(2026, 11, 30, 12);
  });

  FeedPageCache cache() => FeedPageCache(preferences: prefs, clock: clock);

  group('FeedPageCache', () {
    test('round-trips the raw page, including presence-based flags', () async {
      final store = cache();
      await store.write(FeedType.explore, {
        ...cursorEnvelope(data: [_post(1, liked: true), _post(2)]),
      }, sessionRevision: store.sessionRevision);
      final cached = store.read(FeedType.explore)!;
      expect(cached.savedAt, now);
      expect(cached.page.posts.map((p) => p.id), ['1', '2']);
      expect(cached.page.posts[0].hasLikeState, isTrue);
      expect(cached.page.posts[0].isLiked, isTrue);
      expect(cached.page.posts[1].hasLikeState, isFalse);
      expect(store.read(FeedType.following), isNull);
    });

    test('another account never reads it', () async {
      final store = cache();
      await store.write(
        FeedType.explore,
        _envelope([1]),
        sessionRevision: store.sessionRevision,
      );
      await prefs.saveToken('token-b');
      expect(store.read(FeedType.explore), isNull);
    });

    test('a response that outlived its session is not written', () async {
      final store = cache();
      final revision = store.sessionRevision;
      await prefs.saveToken('token-b');
      await store.write(
        FeedType.explore,
        _envelope([1]),
        sessionRevision: revision,
      );
      expect(prefs.getString(FeedPageCache.keyFor(FeedType.explore)), isNull);
    });

    test('logout removes it', () async {
      final store = cache();
      await store.write(
        FeedType.explore,
        _envelope([1]),
        sessionRevision: store.sessionRevision,
      );
      await prefs.clearSession();
      await prefs.saveToken('token-a');
      expect(store.read(FeedType.explore), isNull);
    });

    test('removePost drops a post from every cached feed', () async {
      final store = cache();
      for (final feed in FeedType.values) {
        await store.write(
          feed,
          _envelope([1, 2]),
          sessionRevision: store.sessionRevision,
        );
      }
      await store.removePost('1');
      for (final feed in FeedType.values) {
        expect(store.read(feed)!.page.posts.map((p) => p.id), ['2']);
      }
    });

    test('a corrupt entry reads as empty', () async {
      await prefs.setString(FeedPageCache.keyFor(FeedType.explore), '{oops');
      expect(cache().read(FeedType.explore), isNull);
    });
  });

  group('PostsRepo', () {
    test('saves only first pages, and deletes drop the post', () async {
      final api = _Api();
      final repo = PostsRepo(apiService: api, feedCache: cache());
      await repo.getPosts(feed: FeedType.following);
      await _settle();
      expect(
        repo.cachedFirstPage(FeedType.following)!.page.posts,
        hasLength(2),
      );

      api.pages = (_, _) => _envelope([9]);
      await repo.getPosts(feed: FeedType.following, cursor: 'next/+opaque==');
      await _settle();
      expect(
        repo.cachedFirstPage(FeedType.following)!.page.posts.map((p) => p.id),
        ['1', '2'],
      );

      await repo.deletePost('1');
      await _settle();
      expect(
        repo.cachedFirstPage(FeedType.following)!.page.posts.map((p) => p.id),
        ['2'],
      );
    });
  });

  group('PostsCubit with a cached first page', () {
    late _Api api;
    late PostsRepo repo;

    Future<void> seed(List<int> ids, {required Duration age}) async {
      final store = FeedPageCache(
        preferences: prefs,
        clock: () => now.subtract(age),
      );
      await store.write(
        FeedType.explore,
        _envelope(ids, next: 'next/+opaque=='),
        sessionRevision: store.sessionRevision,
      );
    }

    PostsCubit build() {
      final cubit = PostsCubit(
        postsRepo: repo,
        cacheFirstPage: true,
        clock: clock,
      );
      addTearDown(cubit.close);
      return cubit;
    }

    setUp(() {
      api = _Api();
      repo = PostsRepo(apiService: api, feedCache: cache());
    });

    test(
      'shows the cache at once, then replaces it with fresh posts',
      () async {
        await seed([7, 8], age: const Duration(hours: 1));
        api.gate = Completer<void>();
        final cubit = build();
        final load = cubit.loadPosts();
        final shown = cubit.state as PostsLoaded;
        expect(_ids(cubit), ['7', '8']);
        expect(shown.isRefreshing, isTrue);
        expect(api.requests, ['feed/explore']);

        api.gate!.complete();
        await load;
        expect(_ids(cubit), ['1', '2']);
        expect((cubit.state as PostsLoaded).isRefreshing, isFalse);
      },
    );

    test('a cache younger than 30 s needs no request', () async {
      await seed([7], age: const Duration(seconds: 10));
      final cubit = build();
      await cubit.loadPosts();
      expect(_ids(cubit), ['7']);
      expect((cubit.state as PostsLoaded).isRefreshing, isFalse);
      expect((cubit.state as PostsLoaded).hasMore, isTrue);
      expect(api.requests, isEmpty);
    });

    test('offline: cached posts stay with a refresh error', () async {
      await seed([7], age: const Duration(hours: 1));
      api.error = ApiError(message: 'No internet connection');
      final cubit = build();
      await cubit.loadPosts();
      final state = cubit.state as PostsLoaded;
      expect(_ids(cubit), ['7']);
      expect(state.refreshError?.message, 'No internet connection');
    });

    test('pull-to-refresh always fetches, even with a fresh cache', () async {
      await seed([7], age: const Duration(seconds: 1));
      final cubit = build();
      await cubit.loadPosts();
      expect(api.requests, isEmpty);
      await cubit.refresh();
      expect(api.requests, ['feed/explore']);
      expect(_ids(cubit), ['1', '2']);
    });

    test('refreshIfStale skips recent data and refreshes old data', () async {
      final cubit = build();
      await cubit.loadPosts();
      expect(api.requests, hasLength(1));

      now = now.add(const Duration(seconds: 90));
      await cubit.refreshIfStale(const Duration(minutes: 2));
      expect(api.requests, hasLength(1));

      now = now.add(const Duration(minutes: 1));
      await cubit.refreshIfStale(const Duration(minutes: 2));
      expect(api.requests, hasLength(2));
    });

    test('a different account does not see the cache', () async {
      await seed([7], age: const Duration(hours: 1));
      await prefs.saveToken('token-b');
      api.gate = Completer<void>();
      final cubit = build();
      final load = cubit.loadPosts();
      expect(cubit.state, isA<PostsLoading>());
      api.gate!.complete();
      await load;
      expect(_ids(cubit), ['1', '2']);
    });

    test('profile and other non-Home cubits ignore the cache', () async {
      await seed([7], age: const Duration(seconds: 1));
      final cubit = PostsCubit(postsRepo: repo, clock: clock);
      addTearDown(cubit.close);
      await cubit.loadPosts();
      expect(api.requests, ['feed/explore']);
    });
  });

  test('PostsPageModel stays parseable from the stored shape', () {
    final page = PostsPageModel.fromCursorJson(_envelope([1]));
    expect(page.posts.single.id, '1');
  });
}
