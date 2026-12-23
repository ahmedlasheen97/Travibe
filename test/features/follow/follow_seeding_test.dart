import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/features/follow/cubit/follow_cubit.dart';
import 'package:travibe/features/home/cubit/posts_cubit.dart';
import 'package:travibe/features/home/data/feed_page_cache.dart';
import 'package:travibe/features/home/data/post_model.dart';
import 'package:travibe/features/home/data/posts_page_model.dart';
import 'package:travibe/features/home/data/posts_repo.dart';
import 'package:travibe/features/follow/data/follow_repo.dart';
import '../../helpers/cursor_fixtures.dart';
import 'follow_cubit_test.dart' show FakeFollowRepo, user;

/// Hand-advanced clock: every action and read gets a distinct time.
class Clock {
  DateTime now = DateTime(2026, 12, 1, 12);
  DateTime call() => now;
  DateTime tick([int seconds = 1]) => now = now.add(Duration(seconds: seconds));
}

const yes = (following: true, requested: false);
const no = (following: false, requested: false);

PostModel post(int id, {Object? following = _absent, int author = 7}) =>
    PostModel.fromJson({
      'id': id,
      'user_id': author,
      'user': {
        'id': author,
        'name': 'Maya',
        if (following != _absent) 'is_following': following,
      },
      'content': 'Post $id',
    });
const _absent = Object();

PostsPageModel page(List<PostModel> posts, {bool more = false}) =>
    PostsPageModel(
      pagination: fixtureMeta(current: 1, last: more ? 2 : 1),
      posts: posts,
      currentPage: 1,
      lastPage: more ? 2 : 1,
      total: posts.length,
    );

class GatedPosts extends PostsRepo {
  final pages = <Completer<PostsPageModel>>[];
  CachedFeedPage? cached;
  @override
  CachedFeedPage? cachedFirstPage(FeedType feed) => cached;
  @override
  Future<PostsPageModel> getPosts({
    FeedType feed = FeedType.explore,
    String? cursor,
    int perPage = 15,
  }) {
    final request = Completer<PostsPageModel>();
    pages.add(request);
    return request.future;
  }
}

void main() {
  late Clock clock;
  late FakeFollowRepo repo;
  late FollowCubit cubit;
  final prefs = PreferencesManager();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await prefs.init();
    await prefs.saveToken('account-a');
    clock = Clock();
    repo = FakeFollowRepo();
    cubit = FollowCubit(repo: repo, clock: clock.call);
  });
  tearDown(() async {
    await cubit.close();
    await prefs.clear();
  });

  group('rule 1: only fields the server sent are seeded', () {
    test('posts with is_following seed every card; missing ones never '
        'overwrite a known state', () async {
      final posts = GatedPosts();
      final feed = PostsCubit(postsRepo: posts, follows: cubit);
      addTearDown(feed.close);

      unawaited(feed.loadPosts());
      clock.tick();
      posts.pages.single.complete(page([post(1, following: true)]));
      await pumpEventQueue();
      expect(cubit.state.following['7'], isTrue);

      clock.tick();
      unawaited(feed.refresh());
      clock.tick();
      // Same author, flag left out (and once explicitly null).
      posts.pages.last.complete(page([post(2), post(3, following: null)]));
      await pumpEventQueue();
      expect(cubit.state.following['7'], isTrue);
    });

    test('an unknown author stays unknown (no entry) instead of "not '
        'following"', () async {
      final posts = GatedPosts();
      final feed = PostsCubit(postsRepo: posts, follows: cubit);
      addTearDown(feed.close);
      unawaited(feed.loadPosts());
      posts.pages.single.complete(page([post(1)]));
      await pumpEventQueue();
      expect(cubit.state.knows('7'), isFalse);
    });

    test('follow_status is seeded, including a pending request', () async {
      final posts = GatedPosts();
      final feed = PostsCubit(postsRepo: posts, follows: cubit);
      addTearDown(feed.close);
      unawaited(feed.loadPosts());
      clock.tick();
      posts.pages.single.complete(
        page([
          PostModel.fromJson({
            'id': 1,
            'user_id': 9,
            'user': {'id': 9, 'name': 'Lina', 'follow_status': 'requested'},
          }),
        ]),
      );
      await pumpEventQueue();
      expect(cubit.state.relationOf('9'), FollowRelation.requested);
    });
  });

  group('rule 2: my follow action wins over older data', () {
    test('a read is ignored while my action is in progress', () async {
      final request = cubit.toggle('7', currentlyFollowing: false);
      clock.tick();
      cubit.acceptReads({'7': no}, cubit.startRead());
      expect(cubit.state.following['7'], isTrue); // still my optimism
      repo.calls.single.result.complete(user('7', true));
      await request;
      expect(cubit.state.following['7'], isTrue);
    });

    test('a read that started before my action settled is ignored; one '
        'started after applies', () async {
      cubit.acceptReads({'7': yes}, cubit.startRead());
      clock.tick();
      final before = cubit.startRead(); // request in flight during my tap
      clock.tick();
      final unfollow = cubit.toggle('7', currentlyFollowing: true);
      clock.tick();
      repo.calls.single.result.complete(user('7', false));
      await unfollow;
      clock.tick();
      cubit.acceptReads({'7': yes}, before);
      expect(cubit.state.following['7'], isFalse);

      clock.tick();
      cubit.acceptReads({'7': yes}, cubit.startRead()); // e.g. followed on web
      expect(cubit.state.following['7'], isTrue);
    });

    test(
      'a rolled-back action also wins over reads started during it',
      () async {
        final before = cubit.startRead();
        clock.tick();
        final follow = cubit.toggle('7', currentlyFollowing: false);
        repo.calls.single.result.completeError(
          ApiError(message: 'Offline', statusCode: 503),
        );
        await follow;
        cubit.acceptReads({'7': yes}, before);
        expect(cubit.state.knows('7'), isFalse);
      },
    );

    test('an older read never overwrites a newer one', () async {
      final older = cubit.startRead();
      clock.tick();
      cubit.acceptReads({'7': yes}, cubit.startRead());
      cubit.acceptReads({'7': no}, older);
      expect(cubit.state.following['7'], isTrue);
    });

    test('a cached feed shown after I unfollowed does not bring Following '
        'back', () async {
      cubit.acceptReads({'7': yes}, cubit.startRead());
      final savedAt = clock.now; // the cache was written then
      clock.tick(60);
      final unfollow = cubit.toggle('7', currentlyFollowing: true);
      repo.calls.single.result.complete(user('7', false));
      await unfollow;
      clock.tick();

      // Following tab opens later, from its (older) cached first page.
      final posts = GatedPosts()
        ..cached = (page: page([post(1, following: true)]), savedAt: savedAt);
      final feed = PostsCubit(
        postsRepo: posts,
        follows: cubit,
        feed: FeedType.following,
        cacheFirstPage: true,
        clock: clock.call,
      );
      addTearDown(feed.close);
      unawaited(feed.loadPosts());
      await pumpEventQueue();
      expect(feed.state, isA<PostsLoaded>());
      expect(cubit.state.following['7'], isFalse);

      // Its network refresh started after my action: server truth applies.
      clock.tick();
      posts.pages.single.complete(page([post(1, following: false)]));
      await pumpEventQueue();
      expect(cubit.state.following['7'], isFalse);
    });

    test('loadMore pages follow the same rule', () async {
      final posts = GatedPosts();
      final feed = PostsCubit(postsRepo: posts, follows: cubit);
      addTearDown(feed.close);
      unawaited(feed.loadPosts());
      clock.tick();
      posts.pages.single.complete(page([post(1, following: true)], more: true));
      await pumpEventQueue();
      clock.tick();
      unawaited(feed.loadMore()); // starts before my unfollow
      clock.tick();
      final unfollow = cubit.toggle('7', currentlyFollowing: true);
      repo.calls.single.result.complete(user('7', false));
      await unfollow;
      posts.pages.last.complete(page([post(2, following: true)]));
      await pumpEventQueue();
      expect(cubit.state.following['7'], isFalse);
    });
  });

  group('rule 3: nothing leaks across accounts', () {
    test('logout clears every follow state', () async {
      cubit.acceptReads({'7': yes}, cubit.startRead());
      unawaited(cubit.toggle('8', currentlyFollowing: false)); // in flight
      expect(cubit.state.knows('7'), isTrue);
      expect(cubit.state.pending, {'8'});
      await prefs.clearSession();
      expect(cubit.state.following, isEmpty);
      expect(cubit.state.requested, isEmpty);
      expect(cubit.state.pending, isEmpty);
    });

    test('an account switch clears state, and reads from the previous '
        'account never apply', () async {
      final fromA = cubit.startRead();
      cubit.acceptReads({'7': yes}, cubit.startRead());
      await prefs.saveToken('account-b');
      expect(cubit.state.following, isEmpty);
      clock.tick();
      cubit.acceptReads({'7': yes}, fromA); // account A's late response
      expect(cubit.state.knows('7'), isFalse);
    });

    test("the previous account's action times don't block the new "
        "account's reads", () async {
      final unfollow = cubit.toggle('7', currentlyFollowing: true);
      repo.calls.single.result.complete(user('7', false));
      await unfollow;
      await prefs.saveToken('account-b');
      // Account B's read is stamped earlier than A's action (clock skew).
      clock.now = clock.now.subtract(const Duration(minutes: 5));
      cubit.acceptReads({'7': yes}, cubit.startRead());
      expect(cubit.state.following['7'], isTrue);
    });

    test(
      "a feed page requested by the previous account isn't seeded",
      () async {
        final posts = GatedPosts();
        final feed = PostsCubit(postsRepo: posts, follows: cubit);
        addTearDown(feed.close);
        unawaited(feed.loadPosts());
        await prefs.saveToken('account-b');
        clock.tick();
        posts.pages.first.complete(page([post(1, following: true)]));
        await pumpEventQueue();
        expect(cubit.state.knows('7'), isFalse);
      },
    );
  });

  test('a status check counts as a fresh read', () async {
    final before = cubit.startRead();
    clock.tick();
    final check = cubit.checkStatus('7');
    repo.statusResult.complete(
      const FollowStatus(userId: '7', isFollowing: false),
    );
    await check;
    cubit.acceptReads({'7': yes}, before);
    expect(cubit.state.following['7'], isFalse);
  });
}
