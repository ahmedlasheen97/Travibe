import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/network/reconnect_monitor.dart';
import 'package:travibe/core/theme/dark_theme.dart';
import 'package:travibe/features/chats/data/chat_reachability.dart';
import 'package:travibe/features/home/data/feed_page_cache.dart';
import 'package:travibe/features/home/data/post_model.dart';
import 'package:travibe/features/home/data/posts_page_model.dart';
import 'package:travibe/features/home/data/posts_repo.dart';
import 'package:travibe/root.dart';

import '../../helpers/cursor_fixtures.dart';
import 'home_experience_fixtures.dart' as home;
import 'home_toasts_test.dart' show OfflineStories;

PostsPageModel _page(List<String> contents) => PostsPageModel(
  pagination: fixtureMeta(current: 1, last: 1),
  posts: [
    for (final (i, content) in contents.indexed)
      PostModel.fromJson({
        'id': i + 1,
        'content': content,
        'user_id': 99,
        'user': {'id': 99, 'name': 'Friend', 'avatar_url': null},
      }),
  ],
  currentPage: 1,
  lastPage: 1,
  total: contents.length,
);

/// Counts feed requests; [cached] plays the role of the on-disk first page.
class _CountingFeeds extends PostsRepo {
  final requests = <FeedType>[];
  CachedFeedPage? cached;
  Completer<void>? gate;

  @override
  CachedFeedPage? cachedFirstPage(FeedType feed) =>
      feed == FeedType.explore ? cached : null;

  @override
  Future<PostsPageModel> getPosts({
    FeedType feed = FeedType.explore,
    String? cursor,
    int perPage = 15,
  }) async {
    requests.add(feed);
    await gate?.future;
    return _page(['Fresh post']);
  }
}

void main() {
  final preferences = PreferencesManager();
  late _CountingFeeds feeds;
  late OfflineStories stories;
  late home.AccountRepo account;
  late home.PeopleRepo people;
  late ReconnectMonitor monitor;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
    await preferences.init();
    await preferences.saveToken('token');
    feeds = _CountingFeeds();
    stories = OfflineStories();
    account = home.AccountRepo();
    people = home.PeopleRepo(account);
    monitor = ReconnectMonitor(
      status: () async => true,
      reachability: ChatReachability(),
    );
  });
  tearDown(() async {
    monitor.dispose();
    await preferences.clear();
  });

  /// Requests Home itself makes: feed, stories, suggestions, account.
  Map<String, int> homeRequests() => {
    'feed': feeds.requests.length,
    'stories': stories.calls,
    'suggestions': people.listCalls,
    'account': account.calls,
  };

  Future<void> pumpRoot(WidgetTester tester, {bool settle = true}) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => MaterialApp(
          theme: darkTheme,
          home: Root(
            postsRepo: feeds,
            homeAccountRepo: account,
            followRepo: people,
            storiesRepo: stories,
            homeReconnectMonitor: monitor,
          ),
        ),
      ),
    );
    if (settle) await tester.pumpAndSettle();
  }

  void tapTab(WidgetTester tester, int index) => tester
      .widget<BottomNavigationBar>(find.byType(BottomNavigationBar))
      .onTap!(index);

  testWidgets('cold open without a cache: one request per Home section', (
    tester,
  ) async {
    await pumpRoot(tester);
    expect(homeRequests(), {
      'feed': 1,
      'stories': 1,
      'suggestions': 1,
      'account': 1,
    });
    expect(feeds.requests, [FeedType.explore]);
  });

  testWidgets('an older cached feed shows on the first frame, then refreshes', (
    tester,
  ) async {
    feeds.cached = (
      page: _page(['Cached post']),
      savedAt: DateTime.now().subtract(const Duration(hours: 3)),
    );
    feeds.gate = Completer<void>();
    await pumpRoot(tester, settle: false);
    await tester.pump();
    expect(find.textContaining('Cached post'), findsOneWidget);
    expect(feeds.requests, hasLength(1)); // Refreshing in the background.
    feeds.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.textContaining('Fresh post'), findsOneWidget);
    expect(find.textContaining('Cached post'), findsNothing);
    expect(feeds.requests, hasLength(1));
  });

  testWidgets('a cache from seconds ago opens with no feed request', (
    tester,
  ) async {
    feeds.cached = (
      page: _page(['Cached post']),
      savedAt: DateTime.now().subtract(const Duration(seconds: 5)),
    );
    await pumpRoot(tester);
    expect(find.textContaining('Cached post'), findsOneWidget);
    expect(homeRequests()['feed'], 0);
  });

  testWidgets('quick tab switches make no Home requests', (tester) async {
    await pumpRoot(tester);
    final opened = homeRequests();
    for (var i = 0; i < 3; i++) {
      tapTab(tester, 3);
      await tester.pumpAndSettle();
      tapTab(tester, 0);
      await tester.pumpAndSettle();
    }
    expect(homeRequests(), opened);
  });

  testWidgets('re-tapping Home always refreshes the feed', (tester) async {
    await pumpRoot(tester);
    tapTab(tester, 0);
    await tester.pumpAndSettle();
    expect(feeds.requests, hasLength(2));
  });
}
