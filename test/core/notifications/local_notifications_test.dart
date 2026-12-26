import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travibe/core/notifications/local_notifications.dart';
import 'package:travibe/features/calls/data/call_notifications.dart';
import 'package:travibe/features/reels/data/reel_notifications.dart';

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  const call = '11111111-2222-4333-8444-555555555555';
  late List<MethodCall> sent;
  Map<String, Object?>? launch;

  setUp(() {
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    sent = [];
    launch = null;
    messenger.setMockMethodCallHandler(channel, (request) async {
      sent.add(request);
      return switch (request.method) {
        'initialize' => true,
        'getNotificationAppLaunchDetails' => launch,
        _ => null,
      };
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  /// A tap, as the plugin reports it to its one callback.
  Future<void> tap(String payload, [String? action]) =>
      messenger.handlePlatformMessage(
        channel.name,
        channel.codec.encodeMethodCall(
          MethodCall('didReceiveNotificationResponse', {
            'notificationId': 1,
            'actionId': action,
            'payload': payload,
            'notificationResponseType': action == null ? 0 : 1,
          }),
        ),
        (_) {},
      );

  for (final callsFirst in [true, false]) {
    test('calls and reels both get their taps (calls first: '
        '$callsFirst)', () async {
      final shared = LocalNotifications();
      final calls = <String>[], reels = <String>[];
      final starts = [
        () => AndroidCallNotifications(notifications: shared).start(
          (tap) => calls.add('${tap.callId} ${tap.accept}'),
          onOpen: () {},
          onHangUp: () {},
        ),
        () => LocalReelNotifications(notifications: shared).start(reels.add),
      ];
      for (final start in callsFirst ? starts : starts.reversed) {
        await start();
      }
      await tap(call, AndroidCallNotifications.acceptAction);
      await tap('reel-upload:7-0', LocalReelNotifications.continueAction);
      await tap('reel-upload:7-0'); // Only opens the app.
      expect(calls, ['$call true']);
      expect(reels, ['7-0']);
    });
  }

  test('the ongoing call: shown, opened, hung up and hidden', () async {
    const service = MethodChannel('travibe/ongoing_call');
    final asked = <MethodCall>[], events = <String>[];
    messenger.setMockMethodCallHandler(service, (request) async {
      asked.add(request);
      return request.method == 'takeOpen' ? true : null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(service, null));
    final notifications = AndroidCallNotifications(
      notifications: LocalNotifications(),
    );
    await notifications.start(
      (_) => events.add('tap'),
      onOpen: () => events.add('open'),
      onHangUp: () => events.add('hangUp'),
    );
    // The tap that opened the app.
    expect(events, ['open']);
    for (final method in ['open', 'hangUp']) {
      await messenger.handlePlatformMessage(
        service.name,
        service.codec.encodeMethodCall(MethodCall(method)),
        (_) {},
      );
    }
    expect(events, ['open', 'open', 'hangUp']);
    await notifications.showOngoing('Sara Ahmed');
    await notifications.hideOngoing();
    expect(asked.map((call) => call.method), ['takeOpen', 'show', 'hide']);
    expect(asked[1].arguments, {
      'name': 'Sara Ahmed',
      'body': 'Ongoing voice call',
      'hangUp': 'End',
      'channelName': 'Ongoing call',
      'channelDescription': 'Shown while you are in a call.',
    });
  });

  test('the tap that opened the app counts once', () async {
    launch = {
      'notificationLaunchedApp': true,
      'notificationResponse': {
        'notificationId': 1,
        'actionId': LocalReelNotifications.continueAction,
        'payload': 'reel-upload:7-0',
        'notificationResponseType': 1,
      },
    };
    final reels = <String>[];
    final notifications = LocalReelNotifications(
      notifications: LocalNotifications(),
    );
    await notifications.start(reels.add);
    notifications.stop();
    await notifications.start(reels.add);
    expect(reels, ['7-0']);
  });

  test('the paused notification has the button, and can be removed', () async {
    final notifications = LocalReelNotifications(
      notifications: LocalNotifications(),
    );
    await notifications.showPaused('1766700000000000-0');
    final shown = sent.singleWhere((call) => call.method == 'show');
    final arguments = shown.arguments as Map;
    expect(arguments['title'], 'Upload paused: waiting for Wi-Fi');
    expect(arguments['payload'], 'reel-upload:1766700000000000-0');
    final action =
        ((arguments['platformSpecifics'] as Map)['actions'] as List).single
            as Map;
    expect(action['title'], 'Continue on mobile data');
    await notifications.hidePaused('1766700000000000-0');
    expect(sent.last.method, 'cancel');
    expect((sent.last.arguments as Map)['id'], arguments['id']);
  });
}
