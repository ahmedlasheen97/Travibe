import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travibe/features/reels/widgets/reel_skeleton.dart';
import 'package:travibe/features/reels/cubit/reels_list_cubit.dart';
import 'package:travibe/core/widgets/app_loaders.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/core/theme/dark_theme.dart';
import 'package:travibe/core/widgets/tap_target_region.dart';
import 'package:travibe/features/comments/screens/comments_screen.dart';
import 'package:travibe/features/follow/cubit/follow_cubit.dart';
import 'package:travibe/features/home/cubit/hidden_posts_cubit.dart';
import 'package:travibe/features/home/cubit/post_activity_cubit.dart';
import 'package:travibe/features/home/data/hidden_post_response.dart';
import 'package:travibe/features/home/data/post_model.dart';
import 'package:travibe/features/home/data/posts_repo.dart';
import 'package:travibe/features/home/data/report_reason.dart';
import 'package:travibe/features/home/screens/post_screen.dart';
import 'package:travibe/features/likes/cubit/likes_cubit.dart';
import 'package:travibe/features/likes/data/like_model.dart';
import 'package:travibe/features/likes/widgets/liked_by_sheet.dart';
import 'package:travibe/features/notifications/data/notification_model.dart';
import 'package:travibe/features/notifications/data/notification_targets.dart';
import 'package:travibe/features/notifications/screens/notification_navigation.dart';
import 'package:travibe/features/profile/cubit/current_user_cubit.dart';
import 'package:travibe/features/profile/data/profile_model.dart';
import 'package:travibe/features/reels/playback/reel_playback.dart';
import 'package:travibe/features/reels/screens/reel_viewer_screen.dart';
import 'package:travibe/features/reels/screens/reels_screen.dart';
import 'package:travibe/features/shares/screens/open_shared_post.dart';
import 'package:travibe/l10n/app_localizations.dart';
import '../comments/fixtures.dart' show comment, MemoryCommentsRepo;
import '../home/home_experience_fixtures.dart' as home;
import '../likes/fixtures.dart' show PendingLikesRepo;
import '../likes/likers_fixtures.dart';
import '../notifications/notification_targets_flow_test.dart' show notice;
import 'fixtures.dart';

class Viewer extends CurrentUserCubit {
  Viewer(int id) {
    emit(
      CurrentUserState(
        profile: ProfileModel.fromJson({'id': id, 'name': 'Me'}),
      ),
    );
  }
  @override
  Future<void> load() async {}
}

class Posts extends PostsRepo {
  final hiddenIds = <String>[], reports = <String>[];
  @override
  Future<HiddenPostResponse> setHidden(String postId, bool hidden) async {
    if (hidden) hiddenIds.add(postId);
    return HiddenPostResponse(isHidden: hidden, message: '');
  }

  @override
  Future<void> reportPost(
    String postId,
    ReportReason reason, {
    String? description,
  }) async => reports.add(postId);
}

void main() {
  late FakeVideoPlatform platform;
  late FakeReelsRepo repo;
  late Posts posts;
  late PendingLikesRepo likeWrites;
  late home.PeopleRepo people;
  late PostActivityCubit activity;

  setUp(() async {
    await signIn();
    platform = FakeVideoPlatform.install();
    repo = FakeReelsRepo(reels: [for (var i = 1; i <= 5; i++) reel(i)]);
    posts = Posts();
    likeWrites = PendingLikesRepo();
    people = home.PeopleRepo(home.AccountRepo());
    activity = PostActivityCubit();
  });
  tearDown(PreferencesManager().clearSession);

  Future<void> show(
    WidgetTester tester,
    Widget child, {
    int viewer = 1,
    Locale locale = const Locale('en'),
    bool ticking = true,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => MultiBlocProvider(
          providers: [
            BlocProvider<CurrentUserCubit>(create: (_) => Viewer(viewer)),
            BlocProvider(create: (_) => LikesCubit(repo: likeWrites)),
            BlocProvider(create: (_) => FollowCubit(repo: people)),
            BlocProvider.value(value: activity),
            BlocProvider(
              create: (_) => HiddenPostsCubit(repo: posts, feeds: []),
            ),
          ],
          child: MaterialApp(
            theme: darkTheme,
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: TickerMode(
              enabled: ticking,
              child: Scaffold(body: child),
            ),
          ),
        ),
      ),
    );
    await settle(tester);
  }

  Future<void> swipe(WidgetTester tester, {bool up = true}) async {
    await tester.fling(
      find.byKey(const ValueKey('reel-pages')),
      Offset(0, up ? -500 : 500),
      2000,
    );
    await settle(tester);
  }

  String? playing() => platform.playing == null
      ? null
      : Uri.parse(platform.playing!).pathSegments.first;
  Set<String> loaded() => {
    for (final video in platform.alive) Uri.parse(video.uri).pathSegments.first,
  };

  testWidgets('one reel plays, its neighbours are loaded, others released', (
    tester,
  ) async {
    await show(tester, ReelsScreen(repo: repo));
    expect(playing(), '1');
    expect(loaded(), {'1', '2'});
    await swipe(tester);
    expect(playing(), '2');
    expect(loaded(), {'1', '2', '3'});
    await swipe(tester);
    expect(playing(), '3');
    expect(loaded(), {'2', '3', '4'});
    await swipe(tester, up: false);
    expect(playing(), '2');
    expect(platform.videos.every((video) => video.looping), isTrue);
    expect(repo.renewed, isEmpty);
    await close(tester);
    expect(platform.alive, isEmpty);
  });

  testWidgets('pauses on a tap, off its tab, in the background', (
    tester,
  ) async {
    final screen = ReelsScreen(key: GlobalKey(), repo: repo);
    await show(tester, screen);
    await tester.tapAt(const Offset(150, 300));
    await settle(tester);
    expect(playing(), isNull);
    expect(find.byKey(const ValueKey('reel-paused')), findsOneWidget);
    await tester.tapAt(const Offset(150, 300));
    await settle(tester);
    expect(playing(), '1');

    await show(tester, screen, ticking: false);
    expect(playing(), isNull);
    await show(tester, screen);
    expect(playing(), '1');

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await settle(tester);
    expect(playing(), isNull);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settle(tester);
    expect(playing(), '1');

    // Covered by an opaque route.
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(MaterialPageRoute<void>(builder: (_) => const Scaffold()));
    await settle(tester);
    expect(playing(), isNull);
    navigator.pop();
    await settle(tester);
    expect(playing(), '1');
    await close(tester);
  });

  testWidgets('mute covers every reel', (tester) async {
    await show(tester, ReelsScreen(repo: repo));
    await tester.tap(find.byKey(const ValueKey('reel-mute')));
    await settle(tester);
    expect(ReelPlayback.muted.value, isTrue);
    expect(platform.alive.every((video) => video.volume == 0), isTrue);
    await swipe(tester);
    expect(platform.alive.every((video) => video.volume == 0), isTrue);
    await tester.tap(find.byKey(const ValueKey('reel-mute')));
    await settle(tester);
    expect(platform.alive.every((video) => video.volume == 1), isTrue);
    await close(tester);
  });

  testWidgets('an expired link is renewed once, then offers Retry', (
    tester,
  ) async {
    platform.failing = (uri) => uri.contains('token=a') && uri.contains('/1/');
    await show(tester, ReelsScreen(repo: repo));
    expect(repo.renewed, ['1']);
    expect(platform.playing, contains('token=fresh'));

    // It expires while playing, and the new link does not work either.
    platform.failing = (uri) => uri.contains('/1/');
    platform.fail(platform.alive.firstWhere((video) => video.playing));
    await settle(tester);
    expect(find.text("This reel couldn't be played."), findsOneWidget);
    final renewals = repo.renewed.length;
    expect(renewals, lessThanOrEqualTo(2));

    platform.failing = (_) => false;
    await tester.tap(find.text('Retry'));
    await settle(tester);
    expect(playing(), '1');
    await close(tester);
  });

  testWidgets('loads the next page before the end', (tester) async {
    repo.pages['next'] = [reel(6), reel(7)];
    await show(tester, ReelsScreen(repo: repo));
    expect(repo.feedCursors, [null]);
    await swipe(tester);
    await swipe(tester);
    expect(repo.feedCursors, [null, 'next']);
    await close(tester);
  });

  testWidgets('pulling down or tapping the tab again spins below the title', (
    tester,
  ) async {
    final refresh = ValueNotifier(0);
    addTearDown(refresh.dispose);
    await show(tester, ReelsScreen(repo: repo, refreshSignal: refresh));
    final spinner = find.byKey(AppRefreshIndicator.spinnerKey);
    for (final start in [
      () => tester.drag(
        find.byKey(const ValueKey('reel-pages')),
        const Offset(0, 500),
      ),
      () async => refresh.value++,
    ]) {
      final reads = repo.feedCursors.length;
      repo.feedGate = Completer();
      await start();
      await settle(tester);
      expect(repo.feedCursors, hasLength(reads + 1));
      expect(tester.widget<AppSpinner>(spinner).large, isTrue);
      expect(
        tester.getTopLeft(spinner).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(find.text('Reels')).dy),
      );
      repo.feedGate!.complete();
      repo.feedGate = null;
      await settle(tester);
      expect(spinner, findsNothing);
    }
    await close(tester);
  });

  group('loading', () {
    final skeleton = find.byType(ReelSkeleton);
    String page(int index) => 'page$index';

    for (final (language, detailsLeft) in [('en', true), ('ar', false)]) {
      testWidgets('starts with a reel-shaped skeleton ($language)', (
        tester,
      ) async {
        repo.feedGate = Completer();
        await show(tester, ReelsScreen(repo: repo), locale: Locale(language));
        expect(skeleton, findsOneWidget);
        expect(find.byType(AppSpinner), findsNothing);
        final details = tester.getCenter(
          find.byKey(const ValueKey('reel-skeleton-details')),
        );
        final actions = tester.getCenter(
          find.byKey(const ValueKey('reel-skeleton-actions')),
        );
        expect(details.dx < actions.dx, detailsLeft);
        expect(tester.takeException(), isNull);
        repo.feedGate!.complete();
        await settle(tester);
        expect(skeleton, findsNothing);
        expect(playing(), '1');
        await close(tester);
      });
    }

    /// Two reels, then a second page that waits for [FakeReelsRepo.feedGate].
    Future<void> toTheEnd(WidgetTester tester) async {
      repo.pages[null] = [reel(1), reel(2)];
      repo.pages[page(2)] = [reel(3), reel(4)];
      repo.gateOnlyMore = true;
      repo.feedGate = Completer();
      await show(tester, ReelsScreen(repo: repo));
      await swipe(tester);
      expect(playing(), '2');
      await swipe(tester);
      expect(skeleton, findsOneWidget);
      expect(playing(), isNull);
    }

    testWidgets('the next reel replaces the skeleton and plays', (
      tester,
    ) async {
      await toTheEnd(tester);
      repo.feedGate!.complete();
      await settle(tester);
      expect(skeleton, findsNothing);
      expect(playing(), '3');
      expect(find.byKey(const ValueKey('reel-3')), findsOneWidget);
      await swipe(tester, up: false);
      expect(playing(), '2');
      await close(tester);
    });

    testWidgets('swiping back from the skeleton plays the last reel', (
      tester,
    ) async {
      await toTheEnd(tester);
      await swipe(tester, up: false);
      expect(playing(), '2');
      repo.feedGate!.complete();
      await settle(tester);
      expect(playing(), '2');
      await close(tester);
    });

    testWidgets('a failure offers Retry in its place', (tester) async {
      await toTheEnd(tester);
      repo.feedGate!.completeError(ApiError(message: 'Offline'));
      await settle(tester);
      expect(find.text('Offline'), findsOneWidget);
      final reads = repo.feedCursors.length;
      repo.feedGate = null;
      await tester.tap(find.text('Retry'));
      await settle(tester);
      expect(repo.feedCursors, hasLength(reads + 1));
      expect(playing(), '3');
      await close(tester);
    });

    testWidgets('no more reels: back to the last one', (tester) async {
      await toTheEnd(tester);
      repo.pages[page(2)] = [];
      repo.feedGate!.complete();
      await settle(tester);
      expect(skeleton, findsNothing);
      expect(find.byKey(const ValueKey('reel-2')), findsOneWidget);
      expect(playing(), '2');
      await close(tester);
    });

    testWidgets('refreshing from the skeleton starts at the first reel', (
      tester,
    ) async {
      final refresh = ValueNotifier(0);
      addTearDown(refresh.dispose);
      repo.pages[null] = [reel(1), reel(2)];
      repo.pages[page(2)] = [reel(3)];
      repo.gateOnlyMore = true;
      repo.feedGate = Completer();
      await show(tester, ReelsScreen(repo: repo, refreshSignal: refresh));
      await swipe(tester);
      await swipe(tester);
      refresh.value++;
      await settle(tester);
      expect(playing(), '1');
      repo.feedGate!.complete();
      await settle(tester);
      expect(playing(), '1');
      await close(tester);
    });

    testWidgets('a profile reel shows it too', (tester) async {
      repo.pages[null] = [reel(1)];
      repo.pages[page(2)] = [reel(2)];
      final list = ReelsListCubit.feed(repo: repo);
      addTearDown(list.close);
      await list.load();
      repo.feedGate = Completer();
      await show(tester, ReelViewerScreen(reel: reel(1), list: list));
      await swipe(tester);
      expect(skeleton, findsOneWidget);
      repo.feedGate!.complete();
      await settle(tester);
      expect(playing(), '2');
      await close(tester);
    });
  });

  testWidgets('empty, failed and retried', (tester) async {
    repo.pages[null] = [];
    await show(tester, ReelsScreen(repo: repo));
    expect(find.text('No reels yet'), findsOneWidget);
    await close(tester);

    repo
      ..feedError = ApiError(message: 'Offline')
      ..pages[null] = [reel(1)];
    await show(tester, ReelsScreen(repo: repo));
    expect(find.text('Offline'), findsOneWidget);
    repo.feedError = null;
    await tester.tap(find.text('Retry'));
    await settle(tester);
    expect(playing(), '1');
    await close(tester);
  });

  testWidgets('author, caption, counts; Follow turns into nothing', (
    tester,
  ) async {
    await show(tester, ReelsScreen(repo: repo));
    expect(find.text('Ahmed Adel'), findsOneWidget);
    expect(
      find.text('1.2K').evaluate().length + find.text('1.2k').evaluate().length,
      1,
    );
    await tester.tap(find.byKey(const ValueKey('reel-follow')));
    await settle(tester);
    expect(people.following, {'7'});
    expect(find.byKey(const ValueKey('reel-follow')), findsNothing);
    await close(tester);
  });

  testWidgets('an old "Requested" goes when the tab loads or refreshes', (
    tester,
  ) async {
    PostModel from(String status) => PostModel.fromJson({
      ...reelJson(1),
      'user': {'id': 7, 'name': 'Ahmed Adel', 'follow_status': status},
    });
    repo.pages[null] = [from('requested')];
    final refresh = ValueNotifier(0);
    addTearDown(refresh.dispose);
    await show(tester, ReelsScreen(repo: repo, refreshSignal: refresh));
    final follow = tester.element(find.byType(ReelsScreen)).read<FollowCubit>();
    expect(follow.state.relationOf('7'), FollowRelation.requested);
    expect(find.text('Requested'), findsOneWidget);
    // They accepted meanwhile.
    repo.pages[null] = [from('following')];
    refresh.value++;
    await settle(tester);
    expect(follow.state.relationOf('7'), FollowRelation.following);
    expect(find.byKey(const ValueKey('reel-follow')), findsNothing);
    await close(tester);
  });

  testWidgets('likes are shared with the rest of the app', (tester) async {
    await show(tester, ReelsScreen(repo: repo));
    final likes = tester.element(find.byType(ReelsScreen)).read<LikesCubit>();
    await tester.tap(find.byKey(const ValueKey('reel-like')));
    await tester.pump();
    expect(likes.value(const LikeTarget.post(1))?.isLiked, isTrue);
    await settle(tester);
    await close(tester);
  });

  group('double tap', () {
    const middle = Offset(150, 300);
    final heart = find.byKey(const ValueKey('reel-heart'));
    Future<void> taps(WidgetTester tester, int count) async {
      for (var i = 0; i < count; i++) {
        await tester.tapAt(middle);
        await tester.pump(const Duration(milliseconds: 80));
      }
    }

    LikeValue? like(WidgetTester tester) => tester
        .element(find.byType(ReelsScreen))
        .read<LikesCubit>()
        .value(const LikeTarget.post(1));

    testWidgets('likes with a heart, never unlikes, never pauses', (
      tester,
    ) async {
      await show(tester, ReelsScreen(repo: repo));
      await taps(tester, 2);
      expect(heart, findsOneWidget);
      expect(tester.getCenter(heart).dx, 195);
      expect(likeWrites.writes.single.liked, isTrue);
      expect(like(tester)!.isLiked, isTrue);
      await settle(tester);
      expect(heart, findsNothing);
      expect(playing(), '1');

      // While the like is still being saved, and after.
      await taps(tester, 2);
      expect(heart, findsOneWidget);
      await settle(tester);
      likeWrites.writes.single.result.complete(
        const LikeValue(isLiked: true, count: 1201),
      );
      await settle(tester);
      await taps(tester, 2);
      expect(heart, findsOneWidget);
      await settle(tester);
      expect(likeWrites.writes, hasLength(1));
      expect(like(tester)!.isLiked, isTrue);
      expect(playing(), '1');
      expect(find.byKey(const ValueKey('reel-paused')), findsNothing);
      await close(tester);
    });

    testWidgets('a third quick tap does not pause; a later one does', (
      tester,
    ) async {
      await show(tester, ReelsScreen(repo: repo));
      await taps(tester, 3);
      await settle(tester);
      expect(playing(), '1');
      expect(likeWrites.writes, hasLength(1));
      await taps(tester, 1);
      await settle(tester);
      expect(playing(), isNull);
      // A paused reel can be liked without starting it.
      await taps(tester, 2);
      await settle(tester);
      expect(playing(), isNull);
      await close(tester);
    });
  });

  for (final (language, title, follow) in [
    ('en', 'Liked by', 'Follow'),
    ('ar', 'أعجب به', 'متابعة'),
  ]) {
    testWidgets('the like count opens who liked, the heart does not '
        '($language)', (tester) async {
      await PreferencesManager().saveLanguage(language);
      addTearDown(() => PreferencesManager().saveLanguage('en'));
      final likers = LikersRepo([
        [liker(21), liker(22, following: true)],
      ]);
      await show(
        tester,
        ReelsScreen(repo: repo, likers: likers),
        locale: Locale(language),
      );
      final heart = find.byKey(const ValueKey('reel-like'));
      final count = find.byKey(const ValueKey('reel-likes-count'));
      expect(tester.getCenter(count).dx, tester.getCenter(heart).dx);
      expect(
        tester.getTopLeft(count).dy,
        closeTo(tester.getBottomLeft(heart).dy, .01),
      );

      // 44×44, down into the empty space above the comments icon.
      final corner = tester.getTopLeft(count);
      final region = tester.renderObject<RenderTapTargetRegion>(
        find.byType(TapTargetRegion).first,
      );
      expect(region.tapArea!.width, greaterThanOrEqualTo(44));
      expect(region.tapArea!.height, greaterThanOrEqualTo(44));
      await tester.tapAt(corner + const Offset(2, 43));
      await settle(tester);
      expect(find.byType(LikedBySheet), findsOneWidget);
      expect(find.byType(CommentsScreen), findsNothing);
      expect(find.text(title), findsOneWidget);
      expect(likers.requests.single.target, const LikeTarget.post(1));
      expect(likeWrites.writes, isEmpty);
      // The reel keeps playing behind the sheet.
      expect(playing(), '1');
      final button = find.descendant(
        of: find.byKey(const ValueKey('liker-21')),
        matching: find.text(follow),
      );
      expect(button, findsOneWidget);
      await tester.tap(button);
      await settle(tester);
      expect(people.following, {'21'});
      expect(tester.takeException(), isNull);

      await tester.tapAt(const Offset(195, 60));
      await settle(tester);
      expect(find.byType(LikedBySheet), findsNothing);
      await tester.tap(heart);
      await settle(tester);
      expect(find.byType(LikedBySheet), findsNothing);
      expect(likeWrites.writes, hasLength(1));
      await close(tester);
    });
  }

  testWidgets("others' menu: speed, hide with undo, report", (tester) async {
    await show(tester, ReelsScreen(repo: repo));
    Future<void> menu() async {
      await tester.tap(find.byKey(const ValueKey('reel-more')));
      await settle(tester);
    }

    await menu();
    expect(playing(), '1', reason: 'keeps playing behind a sheet');
    expect(find.text('Hide reel'), findsOneWidget);
    expect(find.text('Delete reel'), findsNothing);
    expect(find.text('Download'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('reel-speed-1.5')));
    await settle(tester);
    expect(platform.alive.firstWhere((v) => v.playing).speed, 1.5);

    await tester.tap(find.text('Hide reel'));
    await settle(tester);
    expect(posts.hiddenIds, ['1']);
    expect(playing(), '2');
    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect(playing(), '2', reason: 'stays on the reel being watched');
    await swipe(tester, up: false);
    expect(playing(), '1');

    await menu();
    await tester.tap(find.text('Report'));
    await settle(tester);
    expect(find.text('Hide reel'), findsNothing);
    await close(tester);
  });

  testWidgets('my reel: delete and commenting instead of hide and report', (
    tester,
  ) async {
    await show(tester, ReelsScreen(repo: repo), viewer: 7);
    expect(find.byKey(const ValueKey('reel-follow')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('reel-more')));
    await settle(tester);
    expect(find.text('Turn off commenting'), findsOneWidget);
    expect(find.text('Report'), findsNothing);
    await tester.tap(find.text('Delete reel'));
    await settle(tester);
    expect(find.text('Delete this reel?'), findsOneWidget);
    expect(find.text("A deleted reel can't be restored."), findsOneWidget);
    await close(tester);
  });

  testWidgets('a shared reel opens the viewer and closes when it is gone', (
    tester,
  ) async {
    await show(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => openSharedPost(
            context,
            1,
            load: (_) async => NotificationContent(
              const NotificationTarget(NotificationTargetKind.post, 1),
              post: reel(1),
            ),
          ),
          child: const Text('Open'),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await settle(tester);
    expect(find.byType(ReelViewerScreen), findsOneWidget);
    expect(playing(), '1');
    activity.postDeleted('1');
    await settle(tester);
    expect(find.byType(ReelViewerScreen), findsNothing);
    expect(platform.alive, isEmpty);
    await close(tester);
  });

  group('a reel opened from', () {
    NotificationContent content(NotificationTarget target) =>
        NotificationContent(
          target,
          post: PostModel.fromJson({
            ...reelJson(1),
            'user': {
              'id': 7,
              'name': 'Ahmed Adel',
              'follow_status': 'following',
              'is_following': true,
            },
          }),
          comment: target.kind == NotificationTargetKind.comment
              ? comment(1, content: 'Bali is magic')
              : null,
          postReadAt: DateTime.now(),
        );
    const post = NotificationTarget(NotificationTargetKind.post, 1);
    const reply = NotificationTarget(
      NotificationTargetKind.comment,
      1,
      postId: 1,
    );
    Future<void> notified(BuildContext context, NotificationTarget target) =>
        openNotificationDestination(
          context,
          InboxNotification.fromJson(notice('post_liked')),
          content(target),
          comments: MemoryCommentsRepo()
            ..items[1] = comment(1, content: 'Bali is magic'),
        );
    final entries = <String, Future<void> Function(BuildContext)>{
      'a notification': (context) => notified(context, post),
      'a comment notification': (context) => notified(context, reply),
      'a shared link': (context) =>
          openSharedPost(context, 1, load: (_) async => content(post)),
    };
    for (final MapEntry(key: name, value: open) in entries.entries) {
      testWidgets('$name plays in the reel viewer and updates the shared '
          'follow state', (tester) async {
        late FollowCubit follow;
        await show(
          tester,
          Builder(
            builder: (context) {
              follow = context.read<FollowCubit>();
              return TextButton(
                onPressed: () => open(context),
                child: const Text('Open'),
              );
            },
          ),
        );
        // What the app still remembers from before they accepted.
        follow.acceptReads({
          '7': (following: false, requested: true),
        }, follow.startRead());
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 2)),
        );
        await tester.tap(find.text('Open'));
        await settle(tester);
        expect(find.byType(ReelViewerScreen), findsOneWidget);
        expect(find.byType(PostScreen), findsNothing);
        expect(follow.state.relationOf('7'), FollowRelation.following);
        expect(find.byKey(const ValueKey('reel-follow')), findsNothing);
        final comments = name == 'a comment notification';
        expect(
          find.descendant(
            of: find.byType(CommentsScreen),
            matching: find.byType(TextField),
          ),
          comments ? findsOneWidget : findsNothing,
        );
        await close(tester);
      });
    }
  });

  testWidgets('Arabic mirrors the rail and the author', (tester) async {
    await show(tester, ReelsScreen(repo: repo), locale: const Locale('ar'));
    expect(tester.getCenter(find.text('ريلز')).dx, closeTo(195, .5));
    expect(
      tester.getCenter(find.byKey(const ValueKey('reel-mute'))).dx,
      lessThan(60),
    );
    expect(
      tester.getCenter(find.byKey(const ValueKey('reel-like'))).dx,
      lessThan(60),
    );
    expect(tester.getCenter(find.text('Ahmed Adel')).dx, greaterThan(195));
    await tester.tap(find.byKey(const ValueKey('reel-more')));
    await settle(tester);
    expect(find.text('إخفاء الريل'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await close(tester);
  });
}

/// Loading rings never settle, so pump a fixed time instead.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 24; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

Future<void> close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 10));
}
