import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/theme/dark_theme.dart';
import 'package:travibe/features/follow/cubit/follow_cubit.dart';
import 'package:travibe/features/home/screens/post_screen.dart';
import 'package:travibe/features/notifications/data/notification_model.dart';
import 'package:travibe/features/notifications/data/notification_targets.dart';
import 'package:travibe/features/notifications/screens/notification_navigation.dart';
import 'package:travibe/features/profile/cubit/current_user_cubit.dart';
import 'package:travibe/features/shares/screens/open_shared_post.dart';
import '../chats/message_requests_test.dart' show RequestsRepo;
import '../comments/fixtures.dart' show commentJson, MemoryCommentsRepo;
import '../follow/follow_cubit_test.dart' show FakeFollowRepo, user;
import '../profile/fixtures.dart' as profile;
import '../profile/profile_posts_fixtures.dart' show authorPostJson;
import 'notification_targets_flow_test.dart' show TargetAdapter, notice;

/// The viewer is 7; the post is by 8.
void main() {
  final preferences = PreferencesManager();
  late TargetAdapter adapter;
  late NotificationTargetsRepository targets;
  late FakeFollowRepo writes;
  late FollowCubit follow;
  late CurrentUserCubit me;

  void serverSays(Map<String, dynamic> flags) => adapter.values['posts/10'] = {
    'data': authorPostJson(10, 8)
      ..['media'] = []
      ..['user'] = {'id': 8, 'name': 'Rawan', ...flags},
  };

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await preferences.init();
    await preferences.saveToken('fixture-session');
    adapter = TargetAdapter();
    adapter.values['posts/10/comments/9'] = {
      'data': commentJson(9)..['post_id'] = 10,
    };
    targets = NotificationTargetsRepository(
      dio: Dio(BaseOptions(baseUrl: 'https://fixtures.invalid/api/v1/'))
        ..httpClientAdapter = adapter,
      chats: RequestsRepo(),
    );
    writes = FakeFollowRepo();
    follow = FollowCubit(repo: writes);
    me = CurrentUserCubit(
      profileRepo: profile.MemoryProfileRepo()..result = profile.profile(),
    );
    await me.load();
  });
  tearDown(() async {
    targets.dispose();
    await follow.close();
    await me.close();
    await preferences.clear();
  });

  const post = NotificationTarget(NotificationTargetKind.post, 10);
  const comment = NotificationTarget(
    NotificationTargetKind.comment,
    9,
    postId: 10,
  );
  final entries = <String, Future<void> Function(BuildContext)>{
    'a notification': (context) async {
      final content = await targets.resolve(post, fresh: true);
      if (!context.mounted) return;
      await openNotificationDestination(
        context,
        InboxNotification.fromJson(notice('post_liked')),
        content,
        comments: MemoryCommentsRepo(),
      );
    },
    'a comment notification': (context) async {
      final content = await targets.resolve(comment, fresh: true);
      if (!context.mounted) return;
      await openNotificationDestination(
        context,
        InboxNotification.fromJson(notice('post_commented')),
        content,
        comments: MemoryCommentsRepo(),
      );
    },
    'a shared link': (context) => openSharedPost(
      context,
      10,
      load: (_) => targets.resolve(post, fresh: true),
    ),
  };

  for (final MapEntry(key: name, value: open) in entries.entries) {
    group('a post opened from $name', () {
      Future<void> tap(WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider.value(value: follow),
              BlocProvider.value(value: me),
            ],
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => MaterialApp(
                theme: darkTheme,
                home: Scaffold(
                  body: Builder(
                    builder: (context) => TextButton(
                      // The notifications screen shows a toast instead.
                      onPressed: () =>
                          unawaited(open(context).catchError((_) {})),
                      child: const Text('Open'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open'));
        await tester.pump();
      }

      void shows(String? button) {
        expect(find.byType(PostScreen), findsOneWidget);
        for (final label in ['Follow', 'Requested']) {
          expect(
            find.text(label),
            label == button ? findsOneWidget : findsNothing,
          );
        }
      }

      testWidgets('replaces an old "Requested"', (tester) async {
        follow.acceptReads({
          '8': (following: false, requested: true),
        }, follow.startRead());
        serverSays({'follow_status': 'following', 'is_following': true});
        await tap(tester);
        await tester.pumpAndSettle();
        expect(follow.state.relationOf('8'), FollowRelation.following);
        shows(null);
      });

      testWidgets('shares a pending request and "none"', (tester) async {
        serverSays({'follow_status': 'requested', 'is_following': false});
        await tap(tester);
        await tester.pumpAndSettle();
        expect(follow.state.relationOf('8'), FollowRelation.requested);
        shows('Requested');
        follow.acceptReads({
          '8': (following: false, requested: false),
        }, follow.startRead());
        await tester.pumpAndSettle();
        shows('Follow');
      });

      testWidgets('without a flag it changes nothing', (tester) async {
        follow.acceptReads({
          '8': (following: true, requested: false),
        }, follow.startRead());
        serverSays({});
        await tap(tester);
        await tester.pumpAndSettle();
        expect(follow.state.relationOf('8'), FollowRelation.following);
        shows(null);
      });

      testWidgets('my follow during the request wins, also when the row had '
          'started it', (tester) async {
        serverSays({'follow_status': 'none', 'is_following': false});
        adapter.gate = Completer<void>();
        // The visible row asks first; the tap joins that request.
        unawaited(targets.resolve(post));
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 2)),
        );
        final request = follow.toggle('8', currentlyFollowing: false);
        writes.calls.single.result.complete(user('8', true));
        await request;
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 2)),
        );
        await tap(tester);
        adapter.gate!.complete();
        await tester.pumpAndSettle();
        expect(follow.state.relationOf('8'), FollowRelation.following);
        shows(null);
      });

      testWidgets('after an account switch nothing opens or is shared', (
        tester,
      ) async {
        serverSays({'follow_status': 'following', 'is_following': true});
        adapter.gate = Completer<void>();
        await tap(tester);
        await preferences.saveToken('account-b');
        adapter.gate!.complete();
        await tester.pump(const Duration(seconds: 1));
        expect(find.byType(PostScreen), findsNothing);
        expect(follow.state.knows('8'), isFalse);
      });
    });
  }
}
