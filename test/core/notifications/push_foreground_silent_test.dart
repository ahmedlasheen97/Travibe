import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/notifications/push_message.dart';
import 'package:travibe/core/notifications/push_notification_service.dart';
import 'package:travibe/core/notifications/push_notifications_host.dart';
import 'package:travibe/core/widgets/travibe_toast.dart';
import 'package:travibe/features/notifications/data/notification_model.dart';
import 'package:travibe/features/notifications/screens/notifications_screen.dart';

import '../../features/notifications/notifications_screen_test.dart'
    show InboxRepo;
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

  Future<void> pumpRoot(WidgetTester tester) async {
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
    coordinator.attach(Object(), rootContext);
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
}
