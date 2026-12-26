import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/core/models/cursor_pagination.dart';
import 'package:travibe/core/models/public_user_model.dart';
import 'package:travibe/features/follow/cubit/follow_cubit.dart';
import 'package:travibe/features/home/cubit/posts_cubit.dart';
import 'package:travibe/features/home/data/feed_page_cache.dart';
import 'package:travibe/features/home/data/post_model.dart';
import 'package:travibe/features/home/data/posts_page_model.dart';
import 'package:travibe/features/home/data/posts_repo.dart';
import 'package:travibe/features/follow/data/follow_repo.dart';
import 'package:travibe/features/reels/cubit/reels_list_cubit.dart';
import 'package:travibe/features/reels/data/reels_repo.dart';
import 'package:travibe/features/saved/cubit/saved_posts_cubit.dart';
import 'package:travibe/features/saved/cubit/saves_cubit.dart';
import 'package:travibe/features/search/cubit/search_cubit.dart';
import 'package:travibe/features/search/data/users_page_model.dart';
import '../../helpers/cursor_fixtures.dart';
import '../reels/fixtures.dart' show meta;
import '../saved/fixtures.dart' show SavedRepo;
import '../search/search_fixtures.dart' show SearchFixture;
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

/// Reel pages, of the feed or a profile, answered by the test.
class GatedReels extends ReelsRepo {
  final open = <Completer<CursorPage<PostModel>>>[];
  Future<CursorPage<PostModel>> _next() {
    open.add(Completer());
    return open.last.future;
  }

  @override
  Future<CursorPage<PostModel>> feed({String? cursor, int perPage = 10}) =>
      _next();
  @override
  Future<CursorPage<PostModel>> ofUser(
    int userId, {
    String? cursor,
    int perPage = 18,
  }) => _next();
}

/// Saved, a Search tab or a reel list, answered by the test one page at a time.
class Listing {
  Listing(this.load, this.more, this.answer, this.close);
  final void Function() load, more;

  /// Completes the oldest open request with users (id 7 unless given).
  final void Function(List<Map<String, dynamic>> users, {bool hasMore}) answer;
  final Future<void> Function() close;

  static PostsPageModel _posts(
    List<Map<String, dynamic>> users,
    int page,
    bool hasMore,
  ) => PostsPageModel(
    posts: [
      for (final (i, user) in users.indexed)
        PostModel.fromJson({
          'id': page * 10 + i,
          'user_id': 7,
          'user': {'id': 7, 'name': 'Maya', ...user},
          'content': 'Post',
          'is_saved': true,
        }),
    ],
    currentPage: page,
    lastPage: hasMore ? page + 1 : page,
    total: users.length,
  );

  factory Listing.saved(FollowCubit follows) {
    final repo = SavedRepo()..holdReads = true;
    final saves = SavesCubit(repo: repo);
    final cubit = SavedPostsCubit(saves: saves, follows: follows);
    return Listing(
      () => unawaited(cubit.refresh()),
      () => unawaited(cubit.loadMore()),
      (users, {hasMore = false}) {
        final read = repo.reads.firstWhere((read) => !read.result.isCompleted);
        read.result.complete(_posts(users, read.page, hasMore));
      },
      () async {
        await cubit.close();
        await saves.close();
      },
    );
  }

  factory Listing.reels(FollowCubit follows, {int? userId}) {
    final repo = GatedReels();
    final cubit = userId == null
        ? ReelsListCubit.feed(repo: repo, follows: follows)
        : ReelsListCubit.ofUser(userId, repo: repo, follows: follows);
    var page = 0;
    return Listing(
      () => unawaited(cubit.load()),
      () => unawaited(cubit.more()),
      (users, {hasMore = false}) {
        page++;
        repo.open
            .removeAt(0)
            .complete(
              CursorPage(
                items: _posts(users, page, hasMore).posts,
                pagination: meta(next: hasMore ? 'page-$page' : null),
              ),
            );
      },
      cubit.close,
    );
  }

  factory Listing.search(FollowCubit follows, {required bool people}) {
    final open = <void Function(List<Map<String, dynamic>>, bool)>[];
    final repo = SearchFixture()
      ..postsHandler = (_, page) {
        final result = Completer<PostsPageModel>();
        open.add((users, more) => result.complete(_posts(users, page, more)));
        return result.future;
      }
      ..handler = (_, page) {
        final result = Completer<UsersPageModel>();
        open.add(
          (users, more) => result.complete(
            UsersPageModel(
              users: [
                for (final user in users)
                  PublicUserModel.fromJson({'id': 7, 'name': 'Maya', ...user}),
              ],
              currentPage: page,
              lastPage: more ? page + 1 : page,
              total: users.length,
            ),
          ),
        );
        return result.future;
      };
    final cubit = SearchCubit(repo: repo, follows: follows);
    return Listing(
      () {
        cubit.onQueryChanged(people ? '@maya' : 'maya');
        cubit.submit();
      },
      () => unawaited(people ? cubit.loadMorePeople() : cubit.loadMorePosts()),
      (users, {hasMore = false}) => open.removeAt(0)(users, hasMore),
      cubit.close,
    );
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

  final listings = <String, Listing Function(FollowCubit)>{
    'Saved': Listing.saved,
    'Search posts': (follows) => Listing.search(follows, people: false),
    'Search people': (follows) => Listing.search(follows, people: true),
    'Reels tab': Listing.reels,
    'Profile reels': (follows) => Listing.reels(follows, userId: 7),
  };
  for (final MapEntry(key: name, value: create) in listings.entries) {
    group('$name seeds by the same rules:', () {
      late Listing list;
      setUp(() {
        list = create(cubit);
        addTearDown(list.close);
      });
      const following = {'follow_status': 'following', 'is_following': true};
      const none = {'follow_status': 'none', 'is_following': false};

      test('the server flag replaces an old "Requested"', () async {
        cubit.acceptReads({
          '7': (following: false, requested: true),
        }, cubit.startRead());
        clock.tick();
        list.load();
        list.answer([following]);
        await pumpEventQueue();
        expect(cubit.state.relationOf('7'), FollowRelation.following);
      });

      test('a pending request is seeded', () async {
        list.load();
        list.answer([
          {
            'follow_status': 'requested',
            'is_following': false,
            'follow_requested': true,
          },
        ]);
        await pumpEventQueue();
        expect(cubit.state.relationOf('7'), FollowRelation.requested);
      });

      test('a missing flag changes nothing', () async {
        list.load();
        list.answer([{}]);
        await pumpEventQueue();
        expect(cubit.state.knows('7'), isFalse);
        cubit.acceptReads({'7': yes}, cubit.startRead());
        clock.tick();
        list.load();
        list.answer([{}]);
        await pumpEventQueue();
        expect(cubit.state.following['7'], isTrue);
      });

      test('my action during the request wins', () async {
        list.load();
        clock.tick();
        final follow = cubit.toggle('7', currentlyFollowing: false);
        repo.calls.single.result.complete(user('7', true));
        await follow;
        list.answer([none]);
        await pumpEventQueue();
        expect(cubit.state.following['7'], isTrue);
      });

      test('the next page follows the same rules', () async {
        list.load();
        list.answer([none], hasMore: true);
        await pumpEventQueue();
        clock.tick();
        list.more();
        list.answer([following], hasMore: true);
        await pumpEventQueue();
        expect(cubit.state.following['7'], isTrue);

        clock.tick();
        list.more(); // starts before my unfollow
        clock.tick();
        final unfollow = cubit.toggle('7', currentlyFollowing: true);
        repo.calls.single.result.complete(user('7', false));
        await unfollow;
        list.answer([following]);
        await pumpEventQueue();
        expect(cubit.state.following['7'], isFalse);
      });

      test('logout clears it, and a late answer of the old account is '
          'dropped', () async {
        list.load();
        list.answer([following]);
        await pumpEventQueue();
        expect(cubit.state.knows('7'), isTrue);
        list.load();
        await prefs.saveToken('account-b');
        expect(cubit.state.following, isEmpty);
        clock.tick();
        list.answer([following]);
        await pumpEventQueue();
        expect(cubit.state.knows('7'), isFalse);
      });
    });
  }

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
