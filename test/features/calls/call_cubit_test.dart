import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/features/calls/cubit/call_cubit.dart';
import 'package:travibe/features/calls/data/call_audio_service.dart';

import 'call_fakes.dart';

void main() {
  final prefs = PreferencesManager();
  late FakeCallsRepo repo;
  late List<FakeCallAudio> audios;
  late FakeCallRinger ringer;
  late FakeCallNotifications notifications;
  late CallCubit cubit;
  Object? connectError;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await prefs.init();
    await prefs.saveToken('auth-a');
    repo = FakeCallsRepo();
    audios = [];
    ringer = FakeCallRinger();
    notifications = FakeCallNotifications();
    connectError = null;
  });

  /// testWidgets gives fake time; the cubit is closed before it ends.
  void run(String name, Future<void> Function(WidgetTester tester) body) =>
      testWidgets(name, (tester) async {
        cubit = CallCubit(
          repo: repo,
          audio: () {
            final audio = FakeCallAudio()..connectError = connectError;
            audios.add(audio);
            return audio;
          },
          ringer: ringer,
          notifications: notifications,
          clock: tester.binding.clock.now,
        )..socketUp = () => true;
        cubit.account('5');
        await tester.pump();
        await body(tester);
        await cubit.close();
        await tester.pump(const Duration(seconds: 30));
      });

  CallLive live() => cubit.state as CallLive;
  CallEnded ended() => cubit.state as CallEnded;
  DateTime now(WidgetTester tester) => tester.binding.clock.now();

  Future<void> dial(WidgetTester tester) async {
    unawaited(cubit.start(sara, '42'));
    await tester.pump();
  }

  Future<void> answered(WidgetTester tester) async {
    await dial(tester);
    cubit.onServerCall(call(status: 'active'));
    await tester.pump();
    audios.last.emit(CallAudioEvent.peerJoined);
  }

  Future<void> ring(WidgetTester tester) async {
    repo.outgoing = false;
    cubit.onServerCall(call(outgoing: false, created: now(tester)));
    await tester.pump();
  }

  group('rating', () {
    run('is sent once per call', (tester) async {
      expect(await cubit.rate(callId, good: true), isTrue);
      expect(await cubit.rate(callId, good: false), isTrue);
      expect(await cubit.rate(otherCallId, good: false), isTrue);
      expect(repo.log.where((e) => e.startsWith('rate')), [
        'rate:$callId:good',
        'rate:$otherCallId:bad',
      ]);
    });

    run('409 is final; another failure can be tried again', (tester) async {
      repo.rateError = ApiError(message: 'Already rated', statusCode: 409);
      expect(await cubit.rate(callId, good: true), isTrue);
      expect(await cubit.rate(callId, good: true), isTrue);
      expect(repo.count('rate'), 1);
      repo.rateError = ApiError(message: 'Down', statusCode: 503);
      expect(await cubit.rate(otherCallId, good: true), isFalse);
      repo.rateError = null;
      expect(await cubit.rate(otherCallId, good: true), isTrue);
      expect(repo.count('rate:$otherCallId'), 2);
    });
  });

  group('outgoing', () {
    run('rings, connects when answered, and times the talk', (tester) async {
      unawaited(cubit.start(sara, '42'));
      expect(live().phase, CallPhase.starting);
      await tester.pump();
      expect(live().phase, CallPhase.outgoing);
      expect(ringer.playing, 'outgoing');
      expect(notifications.ongoing, 'Sara Ahmed');

      cubit.onServerCall(call(status: 'active'));
      expect(live().phase, CallPhase.connecting);
      expect(ringer.playing, isNull);
      await tester.pump();
      expect(audios.single.url, 'wss://calls.test');
      expect(audios.single.token, secretToken);
      expect(audios.single.key, secretKey);
      expect(audios.single.speaker, isFalse, reason: 'starts on the earpiece');

      audios.single.emit(CallAudioEvent.peerJoined);
      expect(live().phase, CallPhase.active);
      await tester.pump(const Duration(seconds: 65));
      await cubit.hangUp();
      expect(ended().outcome, CallOutcome.completed);
      expect(ended().duration, const Duration(seconds: 65));
      expect(audios.single.closed, isTrue);
      expect(notifications.ongoing, isNull);
      expect(repo.count('end'), 1);
    });

    run('duplicate active events join once', (tester) async {
      await dial(tester);
      cubit
        ..onServerCall(call(status: 'active'))
        ..onServerCall(call(status: 'active'));
      await tester.pump();
      expect(repo.count('token'), 1);
    });

    for (final (reason, outcome) in [
      ('declined', CallOutcome.declined),
      ('missed', CallOutcome.noAnswer),
    ]) {
      run('$reason by the server', (tester) async {
        await dial(tester);
        cubit.onServerCall(call(status: 'ended', endReason: reason));
        expect(ended().outcome, outcome);
        expect(ringer.playing, isNull);
        cubit.dismiss();
        expect(cubit.state, isA<CallIdle>());
      });
    }

    run('stops at the ring limit without any event', (tester) async {
      await dial(tester);
      await tester.pump(const Duration(seconds: 29));
      expect(live().phase, CallPhase.outgoing);
      await tester.pump(const Duration(seconds: 2));
      expect(ended().outcome, CallOutcome.noAnswer);
    });

    run('an answer at the last moment still connects', (tester) async {
      await dial(tester);
      repo.server = call(status: 'active');
      await tester.pump(const Duration(seconds: 31));
      expect(live().phase, CallPhase.connecting);
    });

    run('polls only while the socket is down', (tester) async {
      await dial(tester);
      await tester.pump(const Duration(seconds: 7));
      expect(repo.count('show'), 0);
      cubit.socketUp = () => false;
      repo.server = call(status: 'ended', endReason: 'declined');
      await tester.pump(const Duration(seconds: 3));
      expect(ended().outcome, CallOutcome.declined);
    });

    run('cancelling before the server answers ends the new call', (
      tester,
    ) async {
      repo.startGate = Completer();
      await dial(tester);
      await cubit.hangUp();
      expect(cubit.state, isA<CallIdle>());
      repo.startGate!.complete(call());
      await tester.pump();
      expect(cubit.state, isA<CallIdle>());
      expect(repo.log, contains('end:$callId'));
    });

    run('409 is busy', (tester) async {
      repo.startError = ApiError(message: 'busy', statusCode: 409);
      await dial(tester);
      expect(ended().outcome, CallOutcome.busy);
      expect(notifications.ongoing, isNull);
    });

    for (final status in [403, 404]) {
      run('$status hides the call button', (tester) async {
        repo.startError = ApiError(message: 'no', statusCode: status);
        await dial(tester);
        expect(ended().outcome, CallOutcome.failed);
        expect(ended().canRetry, isFalse);
        expect(cubit.isUnavailable('42'), isTrue);
        expect(cubit.isUnavailable('43'), isFalse);
      });
    }

    run('429 waits for Retry-After before asking again', (tester) async {
      repo.startError = ApiError(
        message: 'slow down',
        statusCode: 429,
        retryAfter: const Duration(seconds: 20),
      );
      await dial(tester);
      expect(ended().canRetry, isTrue);
      repo.startError = null;
      await cubit.retry();
      expect(ended().outcome, CallOutcome.failed);
      expect(repo.count('start'), 1);
      await tester.pump(const Duration(seconds: 21));
      unawaited(cubit.retry());
      await tester.pump();
      expect(live().phase, CallPhase.outgoing);
    });

    run('a lost connection can be retried', (tester) async {
      repo.startError = ApiError(message: 'offline', isConnectionError: true);
      await dial(tester);
      expect(ended().message, 'offline');
      expect(ended().canRetry, isTrue);
    });
  });

  group('incoming', () {
    run('rings, accepts and connects', (tester) async {
      await ring(tester);
      expect(live().phase, CallPhase.incoming);
      expect(live().peer.name, 'Sara Ahmed');
      expect(ringer.playing, 'incoming');
      expect(notifications.cancelled, [callId]);
      unawaited(cubit.accept());
      await tester.pump();
      expect(ringer.playing, isNull);
      expect(repo.count('accept'), 1);
      expect(repo.count('token'), 0, reason: 'accept returns the connection');
      audios.single.emit(CallAudioEvent.peerJoined);
      expect(live().phase, CallPhase.active);
    });

    run('decline ends it for the caller and never rings again', (tester) async {
      await ring(tester);
      await cubit.hangUp();
      expect(cubit.state, isA<CallIdle>());
      expect(repo.log, contains('end:$callId'));
      await ring(tester);
      expect(cubit.state, isA<CallIdle>());
    });

    for (final reason in ['cancelled', 'missed']) {
      run('$reason is a missed call', (tester) async {
        await ring(tester);
        cubit.onServerCall(
          call(status: 'ended', endReason: reason, outgoing: false),
        );
        expect(ended().outcome, CallOutcome.missed);
        expect(ringer.playing, isNull);
      });
    }

    run('stops at the ring limit', (tester) async {
      await ring(tester);
      await tester.pump(const Duration(seconds: 31));
      expect(ended().outcome, CallOutcome.missed);
    });

    run('answered on another device closes without joining', (tester) async {
      await ring(tester);
      cubit.onServerCall(call(status: 'active', outgoing: false));
      expect(ended().outcome, CallOutcome.answeredElsewhere);
      expect(repo.count('token'), 0);
    });

    run('accept 409 never takes the call from another device', (tester) async {
      await ring(tester);
      repo
        ..acceptError = ApiError(message: 'gone', statusCode: 409)
        ..server = call(status: 'active', outgoing: false);
      await cubit.accept();
      expect(ended().outcome, CallOutcome.answeredElsewhere);
      expect(audios, isEmpty);
      expect(repo.count('end'), 0);
    });

    run('a push rings only if the server says it still rings', (tester) async {
      repo.server = call(
        status: 'ended',
        endReason: 'missed',
        outgoing: false,
        created: now(tester),
      );
      await cubit.incomingHint(callId);
      expect(cubit.state, isA<CallIdle>());
      repo.server = call(outgoing: false, created: now(tester));
      await cubit.incomingHint(callId);
      await cubit.incomingHint(callId);
      expect(live().phase, CallPhase.incoming);
      await cubit.incomingHint('../../user');
      expect(repo.log.where((e) => e.contains('user')), isEmpty);
    });

    run('a push before sign-in is known waits for the account', (tester) async {
      cubit.account(null);
      repo.server = call(outgoing: false, created: now(tester));
      await cubit.incomingHint(callId);
      expect(repo.log, isEmpty);
      cubit.account('5');
      await tester.pump();
      expect(live().phase, CallPhase.incoming);
    });

    run('a second call during a call is ignored', (tester) async {
      await answered(tester);
      cubit.onServerCall(
        call(id: otherCallId, outgoing: false, created: now(tester)),
      );
      await cubit.incomingHint(otherCallId);
      expect(live().callId, callId);
      expect(repo.log, isNot(contains('show:$otherCallId')));
    });

    run('a call of someone else is ignored', (tester) async {
      cubit.account('9');
      await ring(tester);
      expect(cubit.state, isA<CallIdle>());
    });
  });

  group('during the call', () {
    run('mute and speaker follow the buttons', (tester) async {
      await answered(tester);
      await cubit.toggleMute();
      await cubit.toggleSpeaker();
      expect((audios.single.muted, audios.single.speaker), (true, true));
      expect((live().muted, live().speaker), (true, true));
      audios.single.failMute = true;
      await cubit.toggleMute();
      expect(live().muted, isTrue, reason: 'shows what the mic really does');
    });

    run('mute chosen while ringing applies on connect', (tester) async {
      await dial(tester);
      await cubit.toggleMute();
      cubit.onServerCall(call(status: 'active'));
      await tester.pump();
      expect(audios.single.muted, isTrue);
    });

    run('the other person may be away 15 seconds', (tester) async {
      await answered(tester);
      repo.server = call(status: 'active');
      audios.single.emit(CallAudioEvent.peerLeft);
      expect(live().reconnecting, isTrue);
      await tester.pump(const Duration(seconds: 14));
      audios.single.emit(CallAudioEvent.peerJoined);
      expect(live().reconnecting, isFalse);
      await tester.pump(const Duration(seconds: 20));
      expect(live().phase, CallPhase.active);
      audios.single.emit(CallAudioEvent.peerLeft);
      await tester.pump(const Duration(seconds: 16));
      expect(ended().outcome, CallOutcome.completed);
      expect(repo.count('end'), 1);
    });

    run('nobody joining fails the call', (tester) async {
      await dial(tester);
      cubit.onServerCall(call(status: 'active'));
      await tester.pump(const Duration(seconds: 16));
      expect(ended().outcome, CallOutcome.failed);
      expect(ended().canRetry, isTrue);
    });

    run('uses the server duration when the other side hangs up', (
      tester,
    ) async {
      await answered(tester);
      cubit.onServerCall(
        call(status: 'ended', endReason: 'completed', duration: 755),
      );
      expect(ended().duration, const Duration(seconds: 755));
      expect(audios.single.closed, isTrue);
    });

    run('a dropped connection rejoins with a new token', (tester) async {
      await answered(tester);
      repo.server = call(status: 'active');
      audios.single.emit(CallAudioEvent.disconnected);
      await tester.pump();
      expect(audios, hasLength(2));
      expect(audios.first.closed, isTrue);
      expect(live().reconnecting, isTrue);
      audios.last.emit(CallAudioEvent.peerJoined);
      expect(live().reconnecting, isFalse);
    });

    run('fails rather than continue unencrypted', (tester) async {
      await answered(tester);
      audios.single.emit(CallAudioEvent.encryptionFailed);
      expect(ended().outcome, CallOutcome.failed);
      expect(audios.single.closed, isTrue);
      expect(repo.count('end'), 1);
    });

    run('taken over by another device of this account', (tester) async {
      await answered(tester);
      audios.single.emit(CallAudioEvent.replaced);
      expect(ended().outcome, CallOutcome.answeredElsewhere);
      expect(repo.count('end'), 0);
    });

    run('a failed audio connection ends the call', (tester) async {
      connectError = const CallAudioException('no_key');
      await dial(tester);
      cubit.onServerCall(call(status: 'active'));
      await tester.pump();
      expect(ended().outcome, CallOutcome.failed);
      expect(repo.count('end'), 1);
    });

    run('blocking the other person ends it', (tester) async {
      await answered(tester);
      cubit.blockedUsers({'8'});
      expect(cubit.live, isTrue);
      cubit.blockedUsers({'7'});
      expect(cubit.live, isFalse);
      expect(repo.count('end'), 1);
    });

    run('logout leaves the call at once', (tester) async {
      await answered(tester);
      await prefs.clearSession();
      expect(cubit.state, isA<CallIdle>());
      expect(audios.single.closed, isTrue);
      cubit.onServerCall(call(id: otherCallId, outgoing: false));
      expect(cubit.state, isA<CallIdle>());
    });
  });

  group('restart', () {
    run('stores only the call ID, and clears it at the end', (tester) async {
      await answered(tester);
      final stored = await SharedPreferences.getInstance();
      expect(stored.getString(CallCubit.activeCallKey), callId);
      for (final key in stored.getKeys()) {
        expect('${stored.get(key)}', isNot(contains('secret')));
      }
      await cubit.hangUp();
      expect(stored.getString(CallCubit.activeCallKey), isNull);
    });

    run('offers to rejoin a call that is still active', (tester) async {
      cubit.account(null);
      await prefs.setString(CallCubit.activeCallKey, callId);
      repo.server = call(status: 'active');
      cubit.account('5');
      await tester.pump();
      expect(live().phase, CallPhase.rejoinable);
      expect(audios, isEmpty);
      await cubit.rejoin();
      expect(repo.count('token'), 1);
      expect(audios, hasLength(1));
    });

    run('forgets a call that is over', (tester) async {
      cubit.account(null);
      await prefs.setString(CallCubit.activeCallKey, callId);
      repo.server = call(status: 'ended', endReason: 'completed');
      cubit.account('5');
      await tester.pump();
      expect(cubit.state, isA<CallIdle>());
      expect(prefs.getString(CallCubit.activeCallKey), isNull);
    });
  });
}
