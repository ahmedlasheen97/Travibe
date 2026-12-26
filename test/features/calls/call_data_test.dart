import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/core/datasource/remotedata/api_service.dart';
import 'package:travibe/core/datasource/remotedata/dio_client.dart';
import 'package:travibe/features/calls/data/call_audio_service.dart';
import 'package:travibe/features/calls/data/call_models.dart';
import 'package:travibe/features/calls/data/calls_repo.dart';
import 'package:travibe/features/chats/data/chat_models.dart';

import 'call_fakes.dart';

class _Adapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  int status = 200;
  Object body = const {};
  Map<String, List<String>> headers = {};
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        'content-type': ['application/json'],
        ...headers,
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Adapter http;
  late CallsRepo repo;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await PreferencesManager().init();
    await PreferencesManager().saveToken('auth');
    final client = DioClient();
    http = _Adapter();
    client.dio.httpClientAdapter = http;
    repo = CallsRepo(apiService: ApiService(client: client));
  });

  Map<String, dynamic> connection() => {
    'call': callJson(status: 'active'),
    'url': 'wss://calls.test',
    'token': secretToken,
    'encryption_key': secretKey,
  };

  test('every request uses its endpoint and the session revision', () async {
    http.body = {'data': callJson()};
    await repo.start('42');
    await repo.show(callId);
    await repo.end(callId);
    http.body = {'data': connection()};
    await repo.accept(callId);
    final joined = await repo.token(callId);
    expect(joined.encryptionKey, secretKey);
    expect(http.requests.map((r) => '${r.method} ${r.path}'), [
      'POST conversations/42/calls',
      'GET calls/$callId',
      'POST calls/$callId/end',
      'POST calls/$callId/accept',
      'POST calls/$callId/token',
    ]);
    for (final request in http.requests) {
      expect(
        request.extra['sessionRevision'],
        PreferencesManager().sessionRevision,
      );
    }
  });

  test('an invalid ID never reaches the network', () async {
    await expectLater(repo.end('../user'), throwsA(isA<ApiError>()));
    expect(http.requests, isEmpty);
  });

  test('rating sends good or bad for this session', () async {
    http
      ..status = 201
      ..body = {
        'data': {'call_id': callId, 'rating': 'good', 'created_at': null},
      };
    await repo.rate(callId, good: true);
    await repo.rate(callId, good: false);
    expect(http.requests.map((r) => '${r.method} ${r.path}').toSet(), {
      'POST calls/$callId/rating',
    });
    expect(http.requests.map((r) => r.data), [
      {'rating': 'good'},
      {'rating': 'bad'},
    ]);
    expect(
      http.requests.first.extra['sessionRevision'],
      PreferencesManager().sessionRevision,
    );
    http.requests.clear();
    await expectLater(
      Future.sync(() => repo.rate('../user', good: true)),
      throwsA(isA<ApiError>()),
    );
    expect(http.requests, isEmpty);
  });

  test('429 carries Retry-After', () async {
    http
      ..status = 429
      ..body = {'message': 'Too many'}
      ..headers = {
        'retry-after': ['17'],
      };
    await expectLater(
      repo.start('42'),
      throwsA(
        isA<ApiError>()
            .having((e) => e.statusCode, 'status', 429)
            .having((e) => e.retryAfter, 'wait', const Duration(seconds: 17)),
      ),
    );
  });

  test('secrets never appear in text or errors', () async {
    expect(
      CallConnection.fromJson(connection()).toString(),
      isNot(contains('secret')),
    );
    http.body = {'data': connection()..remove('url')};
    await expectLater(
      repo.token(callId),
      throwsA(
        isA<ApiError>().having(
          (e) => e.message,
          'message',
          isNot(contains('secret')),
        ),
      ),
    );
  });

  test('a connection without an encryption key is refused', () {
    for (final key in ['', null]) {
      expect(
        () => CallConnection.fromJson(connection()..['encryption_key'] = key),
        throwsFormatException,
      );
    }
  });

  test('LiveKit is never joined without a key or over plain ws', () async {
    Future<void> join(String url, String key) => LiveKitCallAudio().connect(
      url: url,
      token: 't',
      encryptionKey: key,
      muted: false,
      speaker: false,
    );
    await expectLater(
      join('wss://calls.test', ''),
      throwsA(isA<CallAudioException>()),
    );
    await expectLater(
      join('ws://calls.test', 'key'),
      throwsA(isA<CallAudioException>()),
    );
  });

  test('push data is accepted only with a real call ID', () {
    final push = CallPush.tryParse({
      'type': 'call',
      'call_id': callId,
      'status': 'ringing',
      'ring_expires_at': '2026-01-01T00:00:00Z',
      'caller_name': 'Sara',
    })!;
    expect(push.ringing, isTrue);
    expect(push.callerName, 'Sara');
    expect(CallPush.tryParse({'type': 'call', 'call_id': '../x'}), isNull);
    expect(CallPush.tryParse({'type': 'like', 'call_id': callId}), isNull);
  });

  test('durations', () {
    expect(formatCallDuration(const Duration(seconds: 161)), '02:41');
    expect(formatCallDuration(const Duration(seconds: 3761)), '1:02:41');
    expect(formatCallDuration(const Duration(seconds: -3)), '00:00');
  });

  group('chat models', () {
    Map<String, dynamic> message(String reason, int sender) => {
      'id': 9,
      'conversation_id': 42,
      'sender_id': sender,
      'type': 'call',
      'is_deleted': false,
      'media': <Object>[],
      'call': {'id': callId, 'end_reason': reason, 'duration_seconds': 60},
    };
    test('a call message keeps its summary through copies', () {
      final parsed = ChatMessage.fromJson(message('completed', 5));
      expect(parsed.kind, ChatMessageKind.call);
      expect(parsed.copyWith(readAt: DateTime(2026)).call?.durationSeconds, 60);
    });
    for (final (reason, sender, text) in [
      ('completed', 5, 'Audio call'),
      ('declined', 5, 'Declined audio call'),
      ('cancelled', 5, 'Cancelled audio call'),
      ('missed', 5, 'Missed audio call'),
      ('cancelled', 7, 'Missed audio call'),
      ('missed', 7, 'Missed audio call'),
      ('declined', 7, 'Declined audio call'),
    ]) {
      test('inbox preview: $reason from $sender', () {
        final conversation = ChatConversation.fromJson({
          'id': 42,
          'can_call': true,
          'other_user': {'id': 7, 'name': 'Sara'},
          'last_message': message(reason, sender),
        });
        expect(conversation.preview, text);
        expect(conversation.withSending(false).canCall, isTrue);
        expect(conversation.withUnread(2).canCall, isTrue);
      });
    }
  });
}
