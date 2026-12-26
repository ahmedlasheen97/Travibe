import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/features/block/cubit/block_cubit.dart';
import 'package:travibe/features/calls/cubit/call_cubit.dart';
import 'package:travibe/features/calls/data/call_models.dart';
import 'package:travibe/features/calls/data/call_notifications.dart';
import 'package:travibe/features/calls/screens/call_screen.dart';
import 'package:travibe/features/calls/widgets/call_banner.dart';
import 'package:travibe/features/calls/widgets/call_chat_widgets.dart';
import 'package:travibe/features/calls/widgets/call_host.dart';
import 'package:travibe/features/calls/widgets/call_microphone.dart';
import 'package:travibe/features/chats/data/chat_models.dart';
import 'package:travibe/features/chats/data/chat_reverb_service.dart';
import 'package:travibe/features/chats/widgets/chat_reverb_host.dart';
import 'package:travibe/features/chats/widgets/chat_widgets.dart';
import 'package:travibe/features/follow/cubit/follow_cubit.dart';
import 'package:travibe/features/profile/cubit/current_user_cubit.dart';
import 'package:travibe/features/profile/data/profile_model.dart';

import 'call_fakes.dart';

class _StateCubit extends CallCubit {
  _StateCubit()
    : super(
        repo: FakeCallsRepo(),
        ringer: FakeCallRinger(),
        notifications: FakeCallNotifications(),
      );
  final taps = <String>[];
  void show(CallState state) => emit(state);
  @override
  Future<void> hangUp({bool lost = false}) async => taps.add('end');
  @override
  Future<void> toggleMute() async => taps.add('mute');
  @override
  Future<void> toggleSpeaker() async => taps.add('speaker');
  @override
  Future<void> retry() async => taps.add('retry');
}

class _Me extends CurrentUserCubit {
  @override
  Future<void> load() async {}
  void signIn() => emit(
    CurrentUserState(
      profile: ProfileModel(id: '5', emailVerifiedAt: '2026-01-01'),
    ),
  );
}

CallLive liveState(
  CallPhase phase, {
  bool outgoing = true,
  bool muted = false,
  bool reconnecting = false,
  DateTime? connectedAt,
}) => CallLive(
  peer: sara,
  conversationId: '42',
  phase: phase,
  outgoing: outgoing,
  since: DateTime(2026, 1, 1, 16, 1),
  callId: callId,
  muted: muted,
  reconnecting: reconnecting,
  connectedAt: connectedAt,
);

CallEnded endedState(
  CallOutcome outcome, {
  Duration? duration,
  bool canRetry = false,
  String? message,
}) => CallEnded(
  peer: sara,
  conversationId: '42',
  outcome: outcome,
  at: DateTime(2026, 1, 1, 16, 5),
  callId: callId,
  duration: duration,
  canRetry: canRetry,
  message: message,
);

/// Material icons, apart from the placeholder of a missing photo.
final materialIcons = find.byWidgetPredicate(
  (widget) => widget is Icon && widget.icon != Icons.person_rounded,
);

/// A Figma icon, by its name in `assets/images/icons/` and its tint.
Finder icon(String name, [Color? color]) => find.byWidgetPredicate((widget) {
  if (widget is! SvgPicture) return false;
  final loader = widget.bytesLoader;
  return loader is SvgAssetLoader &&
      loader.assetName == 'assets/images/icons/$name.svg' &&
      (color == null ||
          widget.colorFilter == ColorFilter.mode(color, BlendMode.srcIn));
});

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PreferencesManager().init();
    await PreferencesManager().saveToken('auth');
  });

  void phone(WidgetTester tester, [Size size = const Size(390, 844)]) {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Widget app(Widget home, {GlobalKey<NavigatorState>? key}) => ScreenUtilInit(
    designSize: const Size(390, 844),
    builder: (_, _) => MaterialApp(navigatorKey: key, home: home),
  );

  group('call screen', () {
    late _StateCubit cubit;
    late int accepts;
    final ratings = <bool>[];
    late bool ratingSaved;

    Future<void> show(
      WidgetTester tester,
      CallState state, {
      bool rating = false,
      Size size = const Size(390, 844),
    }) async {
      phone(tester, size);
      accepts = 0;
      ratings.clear();
      ratingSaved = true;
      cubit = _StateCubit()..show(state);
      addTearDown(cubit.close);
      await tester.pumpWidget(
        app(
          BlocProvider<CallCubit>.value(
            value: cubit,
            child: CallScreen(
              onAccept: () => accepts++,
              showRating: rating,
              onRated: (_, {required good}) async {
                ratings.add(good);
                return ratingSaved;
              },
            ),
          ),
        ),
      );
      await tester.pump();
    }

    Future<void> clear(WidgetTester tester) =>
        tester.pumpWidget(const SizedBox());

    testWidgets('outgoing', (tester) async {
      await show(tester, liveState(CallPhase.outgoing));
      expect(find.text('Voice Call'), findsOneWidget);
      expect(find.text('Sara Ahmed'), findsOneWidget);
      expect(find.text('Calling...'), findsOneWidget);
      for (final name in [
        'call_arrow_down',
        'call_mic_slash',
        'call_volume_high',
        'call_slash',
      ]) {
        expect(icon(name), findsOneWidget);
      }
      expect(materialIcons, findsNothing);
      for (final name in ['mute', 'speaker', 'end']) {
        await tester.tap(find.byKey(ValueKey('call-$name')));
      }
      expect(cubit.taps, ['mute', 'speaker', 'end']);
    });

    testWidgets('incoming', (tester) async {
      await show(tester, liveState(CallPhase.incoming, outgoing: false));
      expect(find.text('Incoming voice Call'), findsOneWidget);
      expect(find.text('Is calling you...'), findsOneWidget);
      expect(icon('call_slash'), findsOneWidget);
      expect(icon('call_outline'), findsOneWidget);
      expect(materialIcons, findsNothing);
      await tester.tap(find.byKey(const ValueKey('call-accept')));
      await tester.tap(find.byKey(const ValueKey('call-decline')));
      expect(accepts, 1);
      expect(cubit.taps, ['end']);
      expect(find.byKey(const ValueKey('call-mute')), findsNothing);
    });

    testWidgets('connecting, reconnecting and muted', (tester) async {
      await show(tester, liveState(CallPhase.connecting));
      expect(find.text('Connecting...'), findsOneWidget);
      cubit.show(liveState(CallPhase.active, reconnecting: true, muted: true));
      await tester.pump();
      await tester.pump();
      expect(find.text('Reconnecting...'), findsOneWidget);
      Color? color(String name) =>
          tester.widget<Material>(find.byKey(ValueKey('call-$name'))).color;
      expect(color('mute'), Colors.white);
      expect(color('speaker'), isNot(Colors.white));
    });

    testWidgets('active shows the talk time', (tester) async {
      await show(
        tester,
        liveState(
          CallPhase.active,
          connectedAt: DateTime.now().subtract(
            const Duration(minutes: 2, seconds: 41, milliseconds: 200),
          ),
        ),
      );
      expect(find.text('02:41'), findsOneWidget);
      await clear(tester);
    });

    testWidgets('completed stays open with its summary', (tester) async {
      await show(
        tester,
        endedState(
          CallOutcome.completed,
          duration: const Duration(minutes: 12, seconds: 35),
        ),
      );
      expect(find.text('Call ended'), findsOneWidget);
      expect(find.text('12:35'), findsOneWidget);
      expect(find.text('Voice call · Today, 4:05 PM'), findsOneWidget);
      expect(find.text('How was the call quality?'), findsNothing);
      await tester.pump(const Duration(seconds: 10));
      expect(cubit.state, isA<CallEnded>());
      await tester.tap(find.byTooltip('Back'));
      expect(cubit.state, isA<CallIdle>());
    });

    testWidgets('rating asks once when it is turned on', (tester) async {
      await show(
        tester,
        endedState(CallOutcome.completed, duration: const Duration(minutes: 1)),
        rating: true,
      );
      await tester.tap(find.byTooltip('Good'));
      await tester.pump();
      expect(ratings, [true]);
      expect(find.byKey(const ValueKey('call-rating')), findsNothing);
      cubit.show(endedState(CallOutcome.declined));
      await tester.pump();
      await tester.pump();
      expect(find.text('Thanks for your feedback'), findsNothing);
      await clear(tester);
    });

    testWidgets('a rating that was not saved can be tried again', (
      tester,
    ) async {
      await show(
        tester,
        endedState(CallOutcome.completed, duration: const Duration(minutes: 1)),
        rating: true,
      );
      ratingSaved = false;
      await tester.tap(find.byTooltip('Bad'));
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const ValueKey('call-rating')), findsOneWidget);
      ratingSaved = true;
      await tester.tap(find.byTooltip('Bad'));
      await tester.pump();
      await tester.pump();
      expect(ratings, [false, false]);
      expect(find.text('Thanks for your feedback'), findsOneWidget);
      await clear(tester);
    });

    testWidgets('no rating for a call nobody answered', (tester) async {
      await show(tester, endedState(CallOutcome.noAnswer), rating: true);
      expect(find.byKey(const ValueKey('call-rating')), findsNothing);
      await clear(tester);
    });

    for (final (outcome, text) in [
      (CallOutcome.declined, 'Call declined'),
      (CallOutcome.noAnswer, 'No answer'),
      (CallOutcome.busy, 'Line busy. Try again later.'),
      (CallOutcome.missed, 'Missed call'),
      (CallOutcome.answeredElsewhere, 'Answered on another device'),
    ]) {
      testWidgets('${outcome.name} closes by itself', (tester) async {
        await show(tester, endedState(outcome));
        expect(find.text(text), findsOneWidget);
        await tester.pump(const Duration(seconds: 4));
        expect(cubit.state, isA<CallIdle>());
      });
    }

    testWidgets('failed offers Try again', (tester) async {
      await show(
        tester,
        endedState(CallOutcome.failed, canRetry: true, message: 'No internet'),
      );
      expect(find.text('No internet'), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
      await tester.tap(find.byKey(const ValueKey('call-retry')));
      expect(cubit.taps, ['retry']);
    });

    testWidgets('fits a small phone', (tester) async {
      await show(
        tester,
        liveState(CallPhase.outgoing),
        size: const Size(320, 568),
      );
      expect(tester.takeException(), isNull);
      cubit.show(liveState(CallPhase.incoming, outgoing: false));
      await tester.pump();
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(
        tester.getBottomLeft(find.text('Decline')).dy,
        lessThanOrEqualTo(568),
      );
    });
  });

  group('host', () {
    late FakeCallsRepo repo;
    late FakeCallNotifications notifications;
    late CallCubit cubit;
    late BlockCubit blocks;
    late bool micAllowed;
    late int notificationAsks;
    Object? askFailure;
    late Future<void> Function() cleanup;
    final host = GlobalKey<CallHostState>();

    Future<void> pumpHost(WidgetTester tester, {bool root = true}) async {
      phone(tester);
      repo = FakeCallsRepo();
      notifications = FakeCallNotifications();
      micAllowed = true;
      notificationAsks = 0;
      askFailure = null;
      cubit = CallCubit(
        repo: repo,
        audio: FakeCallAudio.new,
        ringer: FakeCallRinger(),
        notifications: notifications,
      );
      blocks = BlockCubit(follow: FollowCubit());
      final me = _Me()..signIn();
      final reverb = ChatReverbService();
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        BlocProvider<CurrentUserCubit>.value(
          value: me,
          child: ChatReverbScope(
            service: reverb,
            child: CallHost(
              key: host,
              navigatorKey: navigator,
              cubit: cubit,
              microphone: (_) async => micAllowed,
              askNotifications: (_) async {
                notificationAsks++;
                if (askFailure != null) throw askFailure!;
              },
              child: ScreenUtilInit(
                designSize: const Size(390, 844),
                builder: (_, _) => MaterialApp(
                  navigatorKey: navigator,
                  builder: (_, child) => CallBannerFrame(child: child!),
                  home: const Scaffold(body: Text('Home')),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      if (root) host.currentState!.attach('root', blocks);
      await tester.pump();
      cleanup = () async {
        await tester.pumpWidget(const SizedBox());
        await cubit.close();
        await blocks.close();
        await me.close();
        reverb.dispose();
        await tester.pump(const Duration(minutes: 1));
      };
    }

    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
    }

    /// Closes everything inside the test, before it checks for timers.
    void hostTest(String name, WidgetTesterCallback body) =>
        testWidgets(name, (tester) async {
          await body(tester);
          await cleanup();
        });

    final banner = find.byKey(const ValueKey('call-banner'));

    hostTest('incoming opens; minimizing leaves the banner', (tester) async {
      await pumpHost(tester);
      cubit.onServerCall(call(outgoing: false));
      await settle(tester);
      expect(find.byType(CallScreen), findsOneWidget);
      expect(banner, findsNothing);
      await tester.tap(find.byTooltip('Minimize call'));
      await settle(tester);
      expect(find.byType(CallScreen), findsNothing);
      expect(
        find.text('Tap to return to call - Calling you...'),
        findsOneWidget,
      );
      expect(tester.getSize(find.byType(Scaffold)).height, lessThan(844));
      await tester.tap(banner);
      await settle(tester);
      expect(find.byType(CallScreen), findsOneWidget);
      cubit.onServerCall(
        call(status: 'ended', endReason: 'cancelled', outgoing: false),
      );
      await settle(tester);
      expect(find.text('Missed call'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await settle(tester);
      expect(find.byType(CallScreen), findsNothing);
      expect(find.text('Home'), findsOneWidget);
      expect(banner, findsNothing);
    });

    hostTest('waits for Root before opening', (tester) async {
      await pumpHost(tester, root: false);
      cubit.onServerCall(call(outgoing: false));
      await settle(tester);
      expect(find.byType(CallScreen), findsNothing);
      host.currentState!.attach('root', blocks);
      await settle(tester);
      expect(find.byType(CallScreen), findsOneWidget);
    });

    hostTest('a minimized call that ends just removes the banner', (
      tester,
    ) async {
      await pumpHost(tester);
      unawaited(host.currentState!.start(sara, '42'));
      await settle(tester);
      await tester.tap(find.byTooltip('Minimize call'));
      await settle(tester);
      expect(find.text('Tap to return to call - Ringing...'), findsOneWidget);
      cubit.onServerCall(call(status: 'ended', endReason: 'declined'));
      await settle(tester);
      expect(cubit.state, isA<CallIdle>());
      expect(banner, findsNothing);
      expect(find.byType(CallScreen), findsNothing);
    });

    /// Leaves a finished, answered call on screen.
    Future<void> completeCall(WidgetTester tester) async {
      await pumpHost(tester);
      unawaited(host.currentState!.start(sara, '42'));
      await settle(tester);
      cubit.onServerCall(call(status: 'active'));
      await settle(tester);
      cubit.onServerCall(
        call(status: 'ended', endReason: 'completed', duration: 60),
      );
      await settle(tester);
      expect(find.text('How was the call quality?'), findsOneWidget);
    }

    hostTest('a finished call can be rated', (tester) async {
      await completeCall(tester);
      await tester.tap(find.byTooltip('Good'));
      await settle(tester);
      expect(repo.log.last, 'rate:$callId:good');
      expect(find.text('Thanks for your feedback'), findsOneWidget);
    });

    hostTest('leaving without rating sends nothing', (tester) async {
      await completeCall(tester);
      await tester.tap(find.byTooltip('Back'));
      await settle(tester);
      expect(find.byType(CallScreen), findsNothing);
      expect(repo.count('rate'), 0);
    });

    hostTest('no microphone: no call, and incoming keeps ringing', (
      tester,
    ) async {
      await pumpHost(tester);
      micAllowed = false;
      await host.currentState!.start(sara, '42');
      expect(repo.log, isEmpty);
      expect(notificationAsks, 0);
      cubit.onServerCall(call(outgoing: false));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('call-accept')));
      await settle(tester);
      expect((cubit.state as CallLive).phase, CallPhase.incoming);
      expect(repo.count('accept'), 0);
    });

    hostTest('Accept on the notification answers after reading the call', (
      tester,
    ) async {
      await pumpHost(tester);
      repo.server = call(outgoing: false);
      notifications.tap!(const CallNotificationTap(callId, accept: true));
      await settle(tester);
      expect(repo.log.take(2), ['show:$callId', 'accept:$callId']);
    });

    hostTest('asks for notifications before calling; the call goes on', (
      tester,
    ) async {
      await pumpHost(tester);
      askFailure = StateError('no permission');
      unawaited(host.currentState!.start(sara, '42'));
      await settle(tester);
      expect(notificationAsks, 1);
      expect(find.byType(CallScreen), findsOneWidget);
      expect(notifications.ongoing, 'Sara Ahmed');
    });

    hostTest('answering never waits for the notifications question', (
      tester,
    ) async {
      await pumpHost(tester);
      cubit.onServerCall(call(outgoing: false));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('call-accept')));
      await settle(tester);
      expect(repo.count('accept'), 1);
      expect(notificationAsks, 0);
    });

    hostTest('the ongoing notification opens the minimized call', (
      tester,
    ) async {
      await pumpHost(tester);
      unawaited(host.currentState!.start(sara, '42'));
      await settle(tester);
      await tester.tap(find.byTooltip('Minimize call'));
      await settle(tester);
      expect(find.byType(CallScreen), findsNothing);
      notifications.open!();
      await settle(tester);
      expect(find.byType(CallScreen), findsOneWidget);
      // Already open: no second screen.
      notifications.open!();
      await settle(tester);
      expect(find.byType(CallScreen), findsOneWidget);
    });

    hostTest('Hang up on the ongoing notification ends the call', (
      tester,
    ) async {
      await pumpHost(tester);
      unawaited(host.currentState!.start(sara, '42'));
      await settle(tester);
      notifications.hangUp!();
      await settle(tester);
      expect(repo.count('end'), 1);
      expect(cubit.live, isFalse);
      expect(notifications.ongoing, isNull);
    });

    hostTest('the incoming notification opens its minimized call', (
      tester,
    ) async {
      await pumpHost(tester);
      repo.server = call(outgoing: false);
      cubit.onServerCall(call(outgoing: false));
      await settle(tester);
      await tester.tap(find.byTooltip('Minimize call'));
      await settle(tester);
      notifications.tap!(const CallNotificationTap(callId, accept: false));
      await settle(tester);
      expect(find.byType(CallScreen), findsOneWidget);
      expect(repo.count('accept'), 0);
    });

    hostTest('a tap that restarts the app opens the call after Root', (
      tester,
    ) async {
      await pumpHost(tester, root: false);
      cubit.account(null);
      await PreferencesManager().setString(CallCubit.activeCallKey, callId);
      repo.server = call(status: 'active');
      notifications.open!();
      cubit.account('5');
      await settle(tester);
      expect(find.byType(CallScreen), findsNothing);
      host.currentState!.attach('root', blocks);
      await settle(tester);
      expect(repo.count('token'), 1);
      expect(find.byType(CallScreen), findsOneWidget);
    });

    hostTest('a call still ringing in the tray opens on resume', (
      tester,
    ) async {
      await pumpHost(tester);
      repo.server = call(outgoing: false);
      notifications.onScreen = [callId];
      host.currentState!.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await settle(tester);
      expect(find.byType(CallScreen), findsOneWidget);
    });

    hostTest('a call from before a restart waits behind the banner', (
      tester,
    ) async {
      await pumpHost(tester);
      cubit.account(null);
      await PreferencesManager().setString(CallCubit.activeCallKey, callId);
      repo.server = call(status: 'active');
      cubit.account('5');
      await settle(tester);
      expect(find.byType(CallScreen), findsNothing);
      expect(find.text('Ongoing call · Tap to return'), findsOneWidget);
      await tester.tap(banner);
      await settle(tester);
      expect(repo.count('token'), 1);
      expect(find.byType(CallScreen), findsOneWidget);
    });
  });

  group('microphone', () {
    const channel = MethodChannel('travibe/chat_media');
    late List<String> asked;
    Future<bool?> ask(
      WidgetTester tester,
      String status, {
      String? tap,
      String result = 'granted',
    }) async {
      phone(tester);
      asked = [];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        asked.add(call.method);
        return call.method == 'requestMicrophone' ? result : status;
      });
      bool? allowed;
      await tester.pumpWidget(
        app(
          Builder(
            builder: (context) => TextButton(
              onPressed: () async =>
                  allowed = await ensureCallMicrophone(context),
              child: const Text('go'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
      if (tap != null) {
        await tester.tap(find.text(tap));
        await tester.pumpAndSettle();
      }
      return allowed;
    }

    testWidgets('granted asks nothing', (tester) async {
      expect(await ask(tester, 'granted'), isTrue);
      expect(asked, ['microphoneStatus']);
    });
    testWidgets('explains before the system prompt', (tester) async {
      expect(await ask(tester, 'notDetermined', tap: 'Continue'), isTrue);
      expect(asked, ['microphoneStatus', 'requestMicrophone']);
    });
    testWidgets('soft ask shows the app microphone icon', (tester) async {
      await ask(tester, 'notDetermined');
      expect(icon('microphone-2'), findsOneWidget);
      expect(materialIcons, findsNothing);
      await tester.tap(find.text('Not Now'));
      await tester.pumpAndSettle();
    });
    testWidgets('Not Now never shows the system prompt', (tester) async {
      expect(await ask(tester, 'notDetermined', tap: 'Not Now'), isFalse);
      expect(asked, ['microphoneStatus']);
    });
    testWidgets('blocked offers Settings', (tester) async {
      await ask(tester, 'permanentlyDenied');
      expect(find.text('Open Settings'), findsOneWidget);
      expect(icon('microphone-2'), findsOneWidget);
      expect(materialIcons, findsNothing);
      await tester.tap(find.text('Not Now'));
      await tester.pumpAndSettle();
    });
  });

  group('chat', () {
    Future<_StateCubit> show(
      WidgetTester tester,
      Widget child, [
      CallState state = const CallIdle(),
    ]) async {
      phone(tester);
      final cubit = _StateCubit()..show(state);
      final me = _Me();
      addTearDown(cubit.close);
      addTearDown(me.close);
      await tester.pumpWidget(
        BlocProvider<CurrentUserCubit>.value(
          value: me,
          child: CallHost(
            navigatorKey: GlobalKey<NavigatorState>(),
            cubit: cubit,
            child: app(Scaffold(body: child)),
          ),
        ),
      );
      await tester.pump();
      return cubit;
    }

    ChatConversation conversation({
      bool canCall = true,
      bool blocked = false,
    }) => ChatConversation(
      id: '42',
      participant: const ChatParticipant(id: '7', name: 'Sara Ahmed'),
      canCall: canCall,
      isBlocked: blocked,
    );
    final button = find.byKey(const ValueKey('chat-call-button'));

    testWidgets('call button follows can_call and block', (tester) async {
      await show(tester, ChatCallButton(conversation: conversation()));
      expect(tester.widget<IconButton>(button).onPressed, isNotNull);
      expect(icon('call_outline'), findsOneWidget);
      await show(
        tester,
        ChatCallButton(conversation: conversation(canCall: false)),
      );
      expect(button, findsNothing);
      await show(
        tester,
        ChatCallButton(conversation: conversation(blocked: true)),
      );
      expect(button, findsNothing);
    });

    testWidgets('call button is off during a call', (tester) async {
      await show(
        tester,
        ChatCallButton(conversation: conversation()),
        liveState(CallPhase.outgoing),
      );
      expect(tester.widget<IconButton>(button).onPressed, isNull);
      expect(icon('call_filled', const Color(0xFF2F2E2D)), findsOneWidget);
    });

    for (final (state, title, time) in [
      (liveState(CallPhase.outgoing), 'Audio call', '4:01 PM'),
      (liveState(CallPhase.active), 'Audio call', 'Started at 4:01 PM'),
      (
        liveState(CallPhase.incoming, outgoing: false),
        'Calling you',
        'Started at 4:01 PM',
      ),
    ]) {
      testWidgets('live card: ${state.phase.name}', (tester) async {
        await show(tester, ChatLiveCallCard(call: state), state);
        expect(find.text(title), findsOneWidget);
        expect(find.text(time), findsOneWidget);
        expect(find.text('Open'), findsOneWidget);
        expect(
          icon('call_filled', Color(state.outgoing ? 0xFFE45C10 : 0xFFB6450A)),
          findsOneWidget,
        );
      });
    }

    for (final (reason, outgoing, texts) in [
      (
        'completed',
        true,
        ['Audio call', 'Started at 4:01 PM', 'Ended at 5:01 PM'],
      ),
      (
        'completed',
        false,
        ['Audio call', 'Started at 4:01 PM', 'Ended at 5:01 PM'],
      ),
      ('missed', true, ['Missed audio call', 'at 5:01 PM']),
      ('missed', false, ['Missed audio call', 'at 5:01 PM']),
      ('cancelled', true, ['Cancelled audio call', 'at 5:01 PM']),
      ('cancelled', false, ['Missed audio call', 'at 5:01 PM']),
      ('declined', true, ['Declined audio call', 'at 5:01 PM']),
      ('declined', false, ['Declined audio call', 'at 5:01 PM']),
    ]) {
      testWidgets('message: $reason, ${outgoing ? 'caller' : 'callee'}', (
        tester,
      ) async {
        await show(
          tester,
          ChatMessageBubble(
            outgoing: outgoing,
            message: ChatMessage(
              id: '9',
              senderId: outgoing ? '5' : '7',
              kind: ChatMessageKind.call,
              createdAt: DateTime(2026, 1, 1, 17, 1),
              call: CallSummary.tryParse({
                'id': callId,
                'end_reason': reason,
                'duration_seconds': reason == 'completed' ? 3600 : null,
              }),
            ),
          ),
        );
        for (final text in texts) {
          expect(find.text(text), findsAtLeastNWidgets(1));
        }
        expect(find.byType(ChatCallMessage), findsOneWidget);
        const grey = Color(0xFF989693);
        final missed = texts.first.startsWith('Missed');
        expect(icon('call_received'), missed ? findsOneWidget : findsNothing);
        expect(
          icon('call_slash', grey),
          missed ? findsNothing : findsOneWidget,
        );
        expect(
          icon('call_filled', grey),
          reason == 'completed' ? findsOneWidget : findsNothing,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });
}
