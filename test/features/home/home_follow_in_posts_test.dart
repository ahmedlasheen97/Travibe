import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travibe/core/widgets/app_refresh_scroll_view.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/core/models/public_user_model.dart';
import 'package:travibe/core/navigation/app_cubits.dart';
import 'package:travibe/core/theme/dark_theme.dart';
import 'package:travibe/core/widgets/post_card.dart';
import 'package:travibe/features/home/data/post_model.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:travibe/features/follow/cubit/follow_cubit.dart';
import 'package:travibe/features/follow/data/follow_repo.dart';
import 'package:travibe/root.dart';
import 'home_experience_fixtures.dart';

PostModel post(
  int id,
  int author,
  String name, {
  bool? following = false,
  String? status,
}) => PostModel.fromJson({
  'id': id,
  'user_id': author,
  'user': {
    'id': author,
    'name': name,
    // Null: the API left the flag out.
    'is_following': ?following,
    'follow_status': ?status,
  },
  'content': 'Post $id by $name',
});

Finder cardFor(String id) =>
    find.byWidgetPredicate((w) => w is PostCard && w.postId == id);

PostCard card(WidgetTester tester, String id) =>
    tester.widget<PostCard>(cardFor(id));

Finder inCard(String id, Finder finder) =>
    find.descendant(of: cardFor(id), matching: finder);

void main() {
  late AccountRepo account;
  late PeopleRepo people;
  late EmptyPostsRepo posts;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PreferencesManager().init();
    await PreferencesManager().saveToken('follow-in-posts');
    account = AccountRepo(); // Viewer is user 1.
    people = PeopleRepo(account)..suggestions = [];
    posts = EmptyPostsRepo()
      ..explorePosts = [
        post(11, 7, 'Maya', following: true),
        post(12, 8, 'Omar'),
        post(13, 7, 'Maya', following: true),
        post(14, 1, 'Viewer'),
      ];
  });
  tearDown(() => PreferencesManager().clear());

  Future<void> show(WidgetTester tester) async {
    // Tall enough for every card without scrolling.
    tester.view.physicalSize = const Size(390, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => MaterialApp(
          theme: darkTheme,
          home: Root(
            postsRepo: posts,
            homeAccountRepo: account,
            followRepo: people,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final id in ['11', '12', '13', '14']) {
      expect(cardFor(id), findsOneWidget, reason: 'post $id');
    }
  }

  Future<void> openMenu(WidgetTester tester, String id) async {
    await tester.tap(inCard(id, find.byKey(const ValueKey('post-more'))));
    await tester.pumpAndSettle();
  }

  Future<void> unfollowMaya(WidgetTester tester) async {
    await openMenu(tester, '11');
    await tester.tap(find.text('Unfollow'));
    await tester.pumpAndSettle();
    expect(find.text('Unfollow Maya?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Unfollow').last);
    await tester.pump();
  }

  testWidgets('followed authors and my own posts show no Follow button', (
    tester,
  ) async {
    await show(tester);
    expect(card(tester, '11').showFollowButton, isFalse);
    expect(card(tester, '13').showFollowButton, isFalse);
    expect(inCard('11', find.text('Follow')), findsNothing);
    expect(inCard('12', find.text('Follow')), findsOneWidget);
    expect(inCard('14', find.text('Follow')), findsNothing);
    // ⋮ stays on every card.
    for (final id in ['11', '12', '13', '14']) {
      expect(inCard(id, find.byKey(const ValueKey('post-more'))), findsOne);
    }
  });

  testWidgets('Saved shares the follow state of Home', (tester) async {
    await show(tester);
    final shared = AppCubits.current!;
    expect(shared.savedPosts.follows, same(shared.follow));
  });

  testWidgets('⋮ offers "Unfollow" only for authors I follow', (tester) async {
    await show(tester);
    await openMenu(tester, '11');
    expect(find.text('Unfollow'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await openMenu(tester, '12');
    expect(find.byKey(const ValueKey('post-option-unfollow')), findsNothing);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await openMenu(tester, '14');
    expect(find.byKey(const ValueKey('post-option-unfollow')), findsNothing);
  });

  testWidgets('cancelling the confirm dialog changes nothing', (tester) async {
    await show(tester);
    await openMenu(tester, '11');
    await tester.tap(find.text('Unfollow'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(people.mutations, 0);
    expect(card(tester, '11').showFollowButton, isFalse);
  });

  testWidgets('unfollow updates all of the author\'s posts before the '
      'server answers', (tester) async {
    await show(tester);
    final gate = people.mutationGate = Completer<PublicUserModel>();
    await unfollowMaya(tester);
    await tester.pump();
    expect(people.mutations, 1);
    expect(card(tester, '11').showFollowButton, isTrue);
    expect(card(tester, '13').showFollowButton, isTrue);
    expect(card(tester, '11').isFollowing, isFalse);
    expect(card(tester, '13').isFollowing, isFalse);
    expect(card(tester, '12').showFollowButton, isTrue); // unrelated author

    gate.complete(suggested('7', name: 'Maya').copyWith(isFollowing: false));
    await tester.pumpAndSettle();
    expect(inCard('11', find.text('Follow')), findsOneWidget);
    expect(inCard('13', find.text('Follow')), findsOneWidget);
  });

  testWidgets('a failed unfollow rolls every post back and shows a toast', (
    tester,
  ) async {
    await show(tester);
    final gate = people.mutationGate = Completer<PublicUserModel>();
    await unfollowMaya(tester);
    await tester.pump();
    expect(card(tester, '13').showFollowButton, isTrue);

    gate.completeError(ApiError(message: 'Network down', statusCode: 503));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(card(tester, '11').showFollowButton, isFalse);
    expect(card(tester, '13').showFollowButton, isFalse);
    expect(find.text('Network down'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('following from a post hides Follow on all of that author\'s '
      'posts at once', (tester) async {
    posts.explorePosts = [post(21, 9, 'Lina'), post(22, 9, 'Lina')];
    tester.view.physicalSize = const Size(390, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => MaterialApp(
          theme: darkTheme,
          home: Root(
            postsRepo: posts,
            homeAccountRepo: account,
            followRepo: people,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final gate = people.mutationGate = Completer<PublicUserModel>();
    await tester.tap(inCard('21', find.text('Follow')));
    await tester.pump();
    expect(card(tester, '21').showFollowButton, isFalse);
    expect(card(tester, '22').showFollowButton, isFalse);
    gate.complete(suggested('9', name: 'Lina').copyWith(isFollowing: true));
    await tester.pumpAndSettle();
    expect(card(tester, '22').showFollowButton, isFalse);
  });

  Future<void> showFeeds(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => MaterialApp(
          theme: darkTheme,
          home: Root(
            postsRepo: posts,
            homeAccountRepo: account,
            followRepo: people,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('For You, no follow flag, unknown author: Follow shows', (
    tester,
  ) async {
    posts.explorePosts = [post(31, 5, 'Sami', following: null)];
    await showFeeds(tester);
    expect(card(tester, '31').showFollowButton, isTrue);
    expect(inCard('31', find.text('Follow')), findsOneWidget);
    await openMenu(tester, '31');
    expect(find.byKey(const ValueKey('post-option-unfollow')), findsNothing);
  });

  testWidgets('For You, no follow flag, author known as followed: only ⋮; '
      'my unfollow brings Follow back', (tester) async {
    posts.explorePosts = [post(31, 5, 'Sami', following: null)];
    await showFeeds(tester);
    // Known from elsewhere, e.g. their profile.
    tester
        .element(cardFor('31'))
        .read<FollowCubit>()
        .seed('5', following: true);
    await tester.pumpAndSettle();
    expect(card(tester, '31').showFollowButton, isFalse);
    expect(inCard('31', find.text('Follow')), findsNothing);
    expect(inCard('31', find.byKey(const ValueKey('post-more'))), findsOne);

    final gate = people.mutationGate = Completer<PublicUserModel>();
    await openMenu(tester, '31');
    await tester.tap(find.text('Unfollow'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Unfollow').last);
    await tester.pump();
    expect(card(tester, '31').showFollowButton, isTrue);
    gate.complete(suggested('5', name: 'Sami').copyWith(isFollowing: false));
    await tester.pumpAndSettle();
    expect(inCard('31', find.text('Follow')), findsOneWidget);
  });

  testWidgets('For You, no follow flag: my Follow tap wins', (tester) async {
    posts.explorePosts = [post(31, 5, 'Sami', following: null)];
    await showFeeds(tester);
    final gate = people.mutationGate = Completer<PublicUserModel>();
    await tester.tap(inCard('31', find.text('Follow')));
    await tester.pump();
    expect(card(tester, '31').showFollowButton, isFalse);
    gate.complete(suggested('5', name: 'Sami').copyWith(isFollowing: true));
    await tester.pumpAndSettle();
    expect(card(tester, '31').showFollowButton, isFalse);
  });

  testWidgets('Following feed with no flag counts as followed, on both tabs', (
    tester,
  ) async {
    posts
      ..explorePosts = [post(31, 5, 'Sami', following: null)]
      ..followingPosts = [post(41, 5, 'Sami', following: null)];
    await showFeeds(tester);
    await tester.tap(find.text('Following'));
    await tester.pumpAndSettle();
    expect(card(tester, '41').showFollowButton, isFalse);
    await tester.tap(find.text('For You'));
    await tester.pumpAndSettle();
    expect(card(tester, '31').showFollowButton, isFalse);
  });

  group('rawan: private account, request accepted later', () {
    // For You sends no follow flag; rawan (6) is private.
    setUp(() {
      posts.explorePosts = [
        post(51, 6, 'Rawan', following: null),
        post(52, 8, 'Omar', following: null),
        post(53, 7, 'Maya', following: true),
      ];
    });

    Future<FollowCubit> requestRawan(WidgetTester tester) async {
      await showFeeds(tester);
      final follows = tester.element(cardFor('51')).read<FollowCubit>();
      // My request to her private account is pending.
      follows.seed('6', following: false, requested: true);
      await tester.pumpAndSettle();
      expect(inCard('51', find.text('Requested')), findsOneWidget);
      return follows;
    }

    Future<void> pullToRefresh(WidgetTester tester) async {
      final refresh = tester.widget<AppRefreshScrollView>(
        find.byType(AppRefreshScrollView),
      );
      await refresh.onRefresh();
      await tester.pumpAndSettle();
    }

    testWidgets('pull-to-refresh, she accepted: only ⋮, with Unfollow', (
      tester,
    ) async {
      await requestRawan(tester);
      people.statuses['6'] = const FollowStatus(userId: '6', isFollowing: true);
      await pullToRefresh(tester);
      // Only rawan: Omar is unknown and Maya is known as followed.
      expect(people.statusChecks, ['6']);
      expect(card(tester, '51').showFollowButton, isFalse);
      expect(inCard('51', find.text('Requested')), findsNothing);
      await openMenu(tester, '51');
      expect(find.text('Unfollow'), findsOneWidget);
    });

    testWidgets('Home re-tap, she declined: Follow shows', (tester) async {
      await requestRawan(tester);
      people.statuses['6'] = const FollowStatus(
        userId: '6',
        isFollowing: false,
      );
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(people.statusChecks, ['6']);
      expect(inCard('51', find.text('Follow')), findsOneWidget);
      expect(inCard('51', find.text('Requested')), findsNothing);
    });

    testWidgets('still pending: Requested stays; checked again next refresh', (
      tester,
    ) async {
      await requestRawan(tester);
      people.statuses['6'] = const FollowStatus(
        userId: '6',
        isFollowing: false,
        followRequested: true,
      );
      await pullToRefresh(tester);
      expect(inCard('51', find.text('Requested')), findsOneWidget);
      await pullToRefresh(tester);
      expect(people.statusChecks, ['6', '6']);
    });

    testWidgets('no status check when nobody is "requested"', (tester) async {
      await showFeeds(tester);
      await pullToRefresh(tester);
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(people.statusChecks, isEmpty);
    });

    for (final (status, label) in [('following', null), ('none', 'Follow')]) {
      testWidgets('the feed sends follow_status "$status": no status check', (
        tester,
      ) async {
        PostModel rawan(String status) =>
            post(51, 6, 'Rawan', following: null, status: status);
        posts.explorePosts = [rawan('requested')];
        await showFeeds(tester);
        expect(inCard('51', find.text('Requested')), findsOneWidget);
        // Still pending on the server: nothing to ask either.
        await pullToRefresh(tester);
        expect(inCard('51', find.text('Requested')), findsOneWidget);
        posts.explorePosts = [rawan(status)];
        await pullToRefresh(tester);
        expect(inCard('51', find.text('Requested')), findsNothing);
        expect(
          inCard('51', find.text('Follow')),
          label == null ? findsNothing : findsOneWidget,
        );
        expect(people.statusChecks, isEmpty);
      });
    }

    testWidgets('accepted notification: following at once', (tester) async {
      final follows = await requestRawan(tester);
      follows.requestAccepted('6');
      await tester.pumpAndSettle();
      expect(card(tester, '51').showFollowButton, isFalse);
      expect(people.statusChecks, isEmpty);
    });
  });
}
