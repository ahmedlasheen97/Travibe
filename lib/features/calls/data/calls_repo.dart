import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/core/datasource/remotedata/api_service.dart';
import 'package:travibe/features/chats/data/chat_resource_parsers.dart';
import 'call_models.dart';
import 'package:travibe/l10n/l10n.dart';

/// Voice-call state (`docs/openapi.json`, "Voice Calls"). The audio itself
/// runs through LiveKit; see `CallAudio`.
class CallsRepo {
  CallsRepo({ApiService? apiService}) : _api = apiService ?? ApiService();
  final ApiService _api;

  Future<Call> start(String conversationId) async => _call(
    await _api.post('conversations/${chatId(conversationId)}/calls', const {}),
  );

  Future<Call> show(String callId) async =>
      _call(await _api.get('calls/${_id(callId)}'));

  Future<CallConnection> accept(String callId) async =>
      _connection(await _api.post('calls/${_id(callId)}/accept', const {}));

  Future<CallConnection> token(String callId) async =>
      _connection(await _api.post('calls/${_id(callId)}/token', const {}));

  /// Cancels, declines or hangs up; safe to repeat.
  Future<Call> end(String callId) async =>
      _call(await _api.post('calls/${_id(callId)}/end', const {}));

  /// `POST /calls/{call}/rating`: once per person, after an answered call. A
  /// call that can't be rated (any more) is a 409.
  Future<void> rate(String callId, {required bool good}) => _api.post(
    'calls/${_id(callId)}/rating',
    {'rating': good ? 'good' : 'bad'},
  );

  static String _id(String value) => isCallId(value)
      ? value
      : throw ApiError(message: L10n.current.callUnavailable);

  static Call _call(Object? body) => _decode(body, Call.fromJson);
  static CallConnection _connection(Object? body) =>
      _decode(body, CallConnection.fromJson);

  static T _decode<T>(
    Object? body,
    T Function(Map<String, dynamic> json) parse,
  ) {
    try {
      final data = chatObject(chatObject(body)?['data']);
      if (data == null) throw const FormatException();
      return parse(data);
    } on FormatException {
      // Never include the body: it can carry the token and encryption key.
      throw ApiError(message: L10n.current.unableReadCallTryAgain);
    }
  }
}
