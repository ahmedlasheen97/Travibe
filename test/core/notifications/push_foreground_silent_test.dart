import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/notifications/push_message.dart';
import 'package:travibe/core/notifications/push_notification_service.dart';
import 'package:travibe/core/notifications/push_notifications_host.dart';
import 'package:travibe/core/widgets/travibe_toast.dart';
import 'package:travibe/features/follow/cubit/follow_cubit.dart';
import 'package:travibe/features/follow/data/follow_repo.dart';
import 'package:travibe/features/notifications/data/notification_model.dart';
import 'package:travibe/features/notifications/screens/notifications_screen.dart';

import '../../features/notifications/notifications_screen_test.dart'
    show InboxRepo;
import '../../features/follow/follow_requested_recheck_test.dart'
    show StatusRepo;
import 'push_fakes.dart';

class _CountingInbox extends InboxRepo {
  int counts = 0;
  @override
  Future<NotificationUnreadCount> unreadCount() {
    counts++;
    return super.unreadCount();
  }
}

/// Android must match iOS: a push received while the app is open shows no
/// SnackBar, toast or banner; it only refreshes counts. Taps on a system
/// notification still open the inbox.
void main() {
  final prefs = PreferencesManager();
  late FakeMessagingClient client;
  late PushNotificationService service;
  late _CountingInbox repo;
  late PushNotificationsCoordinator coordinator;
  late BuildContext rootContext;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'_token': 'auth-a'});
    await prefs.init();
    client = FakeMessagingClient();
    service = PushNotificationService(
      client: client,
      repository: FakePushRepository(),
    );
    repo = _CountingInbox();
    coordinator = PushNotificationsCoordinator(service, repository: repo);
  });

  tearDown(() async {
    coordinator.dispose();
    service.dispose();
    await client.close();
    await prefs.clear();
  });

  Future<void> pumpRoot(
    WidgetTester tester, {
    FollowCubit? follow,
    void Function()? onActivity,
  }) async {
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                rootContext = context;
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      ),
    );
    await service.updateAccount('1', expectedSession: prefs.sessionRevision);
    await service.start();
    await drainPush();
    coordinator.attach(
      Object(),
      rootContext,
      follow: follow,
      onActivity: onActivity,
    );
    await tester.pump();
  }

  testWidgets('foreground push is silent and only refreshes the bell count', (
    tester,
  ) async {
    // The old SnackBar only showed while resumed; make that the case here.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await pumpRoot(tester);
    final before = repo.counts;
    client.messages.add(
      PushMessage(id: 'fg-1', title: 'Ahmed', body: 'Ahmed followed you'),
    );
    await drainPush();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(SnackBar), findsNothing);
    expect(find.byType(TravibeToastView), findsNothing);
    expect(find.text('New notification'), findsNothing);
    expect(find.text('Ahmed followed you'), findsNothing);
    expect(find.byType(NotificationsScreen), findsNothing);
    expect(repo.counts, greaterThan(before));
  });

  testWidgets('push and realtime notifications tell Root, until it detaches', (
    tester,
  ) async {
    var calls = 0;
    await pumpRoot(tester, onActivity: () => calls++);
    client.messages.add(PushMessage(id: 'reel-1'));
    await drainPush();
    await tester.pump();
    expect(calls, 1);
    coordinator.notifications.invalidateFromRealtime();
    await tester.pump();
    expect(calls, 2);
    coordinator.detachAll();
    client.messages.add(PushMessage(id: 'reel-2'));
    await drainPush();
    await tester.pump();
    expect(calls, 2);
  });

  testWidgets('tapping a system notification still opens the inbox', (
    tester,
  ) async {
    await pumpRoot(tester);
    client.taps.add(PushMessage(id: 'tap-1', body: 'Sara sent you a message'));
    await drainPush();
    await tester.pumpAndSettle();

    expect(find.byType(NotificationsScreen), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  group(
    'a push or realtime notification re-checks pending follow requests',
    () {
      late StatusRepo follows;
      late FollowCubit follow;
      setUp(() {
        follows = StatusRepo()
          ..answers['6'] = const FollowStatus(userId: '6', isFollowing: true);
        follow = FollowCubit(repo: follows);
        follow.seed('6', following: false, requested: true); // rawan
        follow.seed('8', following: true);
      });
      tearDown(() => follow.close());

      testWidgets('push: rawan accepted → following', (tester) async {
        await pumpRoot(tester, follow: follow);
        client.messages.add(PushMessage(id: 'accepted-1'));
        await drainPush();
        await tester.pump();
        // The coordinator listens from setUp, outside fake async: let the
        // status answer arrive on the real event loop.
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        expect(follows.checks, ['6']);
        expect(follow.state.relationOf('6'), FollowRelation.following);
      });

      testWidgets('realtime notification: rawan accepted → following', (
        tester,
      ) async {
        await pumpRoot(tester, follow: follow);
        coordinator.notifications.invalidateFromRealtime();
        await tester.pump();
        // The coordinator listens from setUp, outside fake async: let the
        // status answer arrive on the real event loop.
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        expect(follows.checks, ['6']);
        expect(follow.state.relationOf('6'), FollowRelation.following);
      });

      testWidgets('nothing pending: no status request', (tester) async {
        // Her profile says she declined: nothing is pending any more.
        follow.seed('6', following: false, requested: false);
        expect(follow.state.requestedIds, isEmpty);
        await pumpRoot(tester, follow: follow);
        client.messages.add(PushMessage(id: 'other-1'));
        await drainPush();
        await tester.pump();
        expect(follows.checks, isEmpty);
      });
    },
  );
}
