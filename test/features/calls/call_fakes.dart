import 'dart:async';

import 'package:travibe/features/calls/data/call_audio_service.dart';
import 'package:travibe/features/calls/data/call_models.dart';
import 'package:travibe/features/calls/data/call_notifications.dart';
import 'package:travibe/features/calls/data/call_ringer.dart';
import 'package:travibe/features/calls/data/calls_repo.dart';

const callId = '3f2504e0-4f89-41d3-9a0c-0305e82c3301';
const otherCallId = '3f2504e0-4f89-41d3-9a0c-0305e82c3302';
const secretToken = 'livekit-token-secret', secretKey = 'encryption-key-secret';
const sara = CallPerson(id: '7', name: 'Sara Ahmed');

/// `CallResource`; account 5 is this user, 7 is Sara.
Map<String, dynamic> callJson({
  String id = callId,
  String status = 'ringing',
  String? endReason,
  bool outgoing = true,
  int? duration,
  DateTime? created,
  int ringSeconds = 30,
}) {
  final start = (created ?? DateTime.now()).toUtc();
  Map<String, dynamic> person(int id, String name) => {
    'id': id,
    'name': name,
    'username': name.toLowerCase(),
  };
  final me = person(5, 'Me'), other = person(7, 'Sara Ahmed');
  return {
    'id': id,
    'conversation_id': 42,
    'caller': outgoing ? me : other,
    'callee': outgoing ? other : me,
    'status': status,
    'end_reason': endReason,
    'ring_expires_at': start
        .add(Duration(seconds: ringSeconds))
        .toIso8601String(),
    'answered_at': status == 'active' ? start.toIso8601String() : null,
    'ended_at': status == 'ended' ? start.toIso8601String() : null,
    'duration_seconds': duration,
    'created_at': start.toIso8601String(),
  };
}

Call call({
  String id = callId,
  String status = 'ringing',
  String? endReason,
  bool outgoing = true,
  int? duration,
  DateTime? created,
}) => Call.fromJson(
  callJson(
    id: id,
    status: status,
    endReason: endReason,
    outgoing: outgoing,
    duration: duration,
    created: created,
  ),
);

class FakeCallsRepo implements CallsRepo {
  final log = <String>[];

  /// Answer of `GET /calls/{id}`; null fails like a lost connection.
  Call? server;
  Object? startError, acceptError, tokenError;
  Completer<Call>? startGate;
  bool outgoing = true;

  CallConnection get _connection => CallConnection(
    call: call(status: 'active', outgoing: outgoing),
    url: 'wss://calls.test',
    token: secretToken,
    encryptionKey: secretKey,
  );

  @override
  Future<Call> start(String conversationId) async {
    log.add('start:$conversationId');
    if (startGate != null) return startGate!.future;
    if (startError != null) throw startError!;
    return call();
  }

  @override
  Future<Call> show(String id) async {
    log.add('show:$id');
    return server ?? (throw StateError('offline'));
  }

  @override
  Future<CallConnection> accept(String id) async {
    log.add('accept:$id');
    if (acceptError != null) throw acceptError!;
    return _connection;
  }

  @override
  Future<CallConnection> token(String id) async {
    log.add('token:$id');
    if (tokenError != null) throw tokenError!;
    return _connection;
  }

  @override
  Future<Call> end(String id) async {
    log.add('end:$id');
    return call(status: 'ended');
  }

  /// Null saves the rating.
  Object? rateError;
  @override
  Future<void> rate(String id, {required bool good}) async {
    log.add('rate:$id:${good ? 'good' : 'bad'}');
    if (rateError != null) throw rateError!;
  }

  int count(String action) => log.where((e) => e.startsWith(action)).length;
}

class FakeCallAudio implements CallAudio {
  final _events = StreamController<CallAudioEvent>.broadcast(sync: true);
  String? url, token, key;
  bool? muted, speaker;
  bool closed = false, failMute = false;
  Object? connectError;
  @override
  Stream<CallAudioEvent> get events => _events.stream;
  void emit(CallAudioEvent event) => _events.add(event);

  @override
  Future<void> connect({
    required String url,
    required String token,
    required String encryptionKey,
    required bool muted,
    required bool speaker,
  }) async {
    this.url = url;
    this.token = token;
    key = encryptionKey;
    this.muted = muted;
    this.speaker = speaker;
    if (connectError != null) throw connectError!;
  }

  @override
  Future<void> setMuted(bool muted) async {
    if (failMute) throw StateError('mute');
    this.muted = muted;
  }

  @override
  Future<void> setSpeaker(bool on) async => speaker = on;
  @override
  Future<void> close() async => closed = true;
}

class FakeCallRinger implements CallRinger {
  String? playing;
  @override
  Future<void> incoming() async => playing = 'incoming';
  @override
  Future<void> outgoing() async => playing = 'outgoing';
  @override
  Future<void> stop() async => playing = null;
  @override
  Future<void> dispose() async => playing = null;
}

class FakeCallNotifications implements CallNotifications {
  void Function(CallNotificationTap tap)? tap;
  void Function()? open, hangUp;
  String? ongoing;
  final cancelled = <String>[];
  List<String> onScreen = [];
  @override
  Future<void> start(
    void Function(CallNotificationTap tap) onTap, {
    required void Function() onOpen,
    required void Function() onHangUp,
  }) async {
    tap = onTap;
    open = onOpen;
    hangUp = onHangUp;
  }

  @override
  Future<void> showOngoing(String name) async => ongoing = name;
  @override
  Future<void> hideOngoing() async => ongoing = null;
  @override
  Future<void> cancelIncoming(String callId) async => cancelled.add(callId);
  @override
  Future<List<String>> ringing() async => onScreen;
}
