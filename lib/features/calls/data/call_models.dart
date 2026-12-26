import 'package:travibe/features/chats/data/chat_resource_parsers.dart';
import 'package:travibe/l10n/l10n.dart';

/// `CallResource.status`.
enum CallStatus { ringing, active, ended }

/// `CallResource.end_reason`.
enum CallEndReason { completed, cancelled, declined, missed }

CallEndReason? _endReason(Object? value) => switch (value) {
  'completed' => CallEndReason.completed,
  'cancelled' => CallEndReason.cancelled,
  'declined' => CallEndReason.declined,
  'missed' => CallEndReason.missed,
  _ => null,
};

DateTime? _date(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;

final _uuid = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);

/// A call ID goes into request paths, so only a real UUID is accepted.
bool isCallId(Object? value) => value is String && _uuid.hasMatch(value);

/// The other person (or the caller/callee) of a call. Public fields only.
class CallPerson {
  const CallPerson({required this.id, required this.name, this.avatarUrl});
  factory CallPerson.fromJson(Map<String, dynamic> json) => CallPerson(
    id: chatId(json['id']),
    name: chatString(json['name']) ?? L10n.current.travibeMember,
    avatarUrl: chatString(json['avatar_url']),
  );
  final String id, name;
  final String? avatarUrl;
}

/// `CallResource`: the body of `GET /calls/{call}` and of `call.updated`.
class Call {
  const Call({
    required this.id,
    required this.conversationId,
    required this.caller,
    required this.callee,
    required this.status,
    this.endReason,
    this.ringExpiresAt,
    this.answeredAt,
    this.endedAt,
    this.durationSeconds,
    this.createdAt,
  });

  factory Call.fromJson(Map<String, dynamic> json) {
    final caller = chatObject(json['caller']);
    final callee = chatObject(json['callee']);
    final status = switch (json['status']) {
      'ringing' => CallStatus.ringing,
      'active' => CallStatus.active,
      'ended' => CallStatus.ended,
      _ => null,
    };
    if (!isCallId(json['id']) ||
        caller == null ||
        callee == null ||
        status == null) {
      throw const FormatException('Invalid call resource.');
    }
    return Call(
      id: json['id'] as String,
      conversationId: chatId(json['conversation_id']),
      caller: CallPerson.fromJson(caller),
      callee: CallPerson.fromJson(callee),
      status: status,
      endReason: _endReason(json['end_reason']),
      ringExpiresAt: _date(json['ring_expires_at']),
      answeredAt: _date(json['answered_at']),
      endedAt: _date(json['ended_at']),
      durationSeconds: chatCount(json['duration_seconds']),
      createdAt: _date(json['created_at']),
    );
  }

  final String id, conversationId;
  final CallPerson caller, callee;
  final CallStatus status;
  final CallEndReason? endReason;
  final DateTime? ringExpiresAt, answeredAt, endedAt, createdAt;
  final int? durationSeconds;

  bool involves(String userId) => caller.id == userId || callee.id == userId;
  CallPerson peerOf(String userId) => caller.id == userId ? callee : caller;

  /// How long the server lets this call ring in total.
  Duration get ringLength {
    final from = createdAt, to = ringExpiresAt;
    if (from == null || to == null || !to.isAfter(from)) {
      return const Duration(seconds: 30);
    }
    return to.difference(from);
  }
}

/// `CallConnectionResource`. The token and key are secrets: keep them in
/// memory for one connection attempt; never store or log them.
class CallConnection {
  const CallConnection({
    required this.call,
    required this.url,
    required this.token,
    required this.encryptionKey,
  });

  factory CallConnection.fromJson(Map<String, dynamic> json) {
    final call = chatObject(json['call']);
    final url = json['url'], token = json['token'];
    final key = json['encryption_key'];
    if (call == null ||
        url is! String ||
        token is! String ||
        token.isEmpty ||
        key is! String ||
        key.isEmpty) {
      throw const FormatException('Invalid call connection.');
    }
    return CallConnection(
      call: Call.fromJson(call),
      url: url,
      token: token,
      encryptionKey: key,
    );
  }

  final Call call;
  final String url, token, encryptionKey;

  @override
  String toString() => 'CallConnection(redacted)';
}

/// The documented FCM `data` of an incoming-call push.
class CallPush {
  const CallPush({
    required this.callId,
    required this.ringing,
    this.expiresAt,
    this.callerName,
  });

  /// Null when [data] is not a valid call push.
  static CallPush? tryParse(Map<String, dynamic> data) {
    if (data['type'] != 'call' || !isCallId(data['call_id'])) return null;
    final expires = data['ring_expires_at'], name = data['caller_name'];
    return CallPush(
      callId: data['call_id'] as String,
      ringing: data['status'] == 'ringing',
      expiresAt: expires is String ? DateTime.tryParse(expires) : null,
      callerName: name is String && name.trim().isNotEmpty ? name.trim() : null,
    );
  }

  final String callId;
  final bool ringing;
  final DateTime? expiresAt;
  final String? callerName;
}

/// `CallSummaryResource`: the finished call inside a `call` chat message.
class CallSummary {
  const CallSummary({required this.id, this.endReason, this.durationSeconds});

  /// Null for any other message type or a malformed summary.
  static CallSummary? tryParse(Object? value) {
    if (value is! Map || !isCallId(value['id'])) return null;
    final duration = value['duration_seconds'];
    return CallSummary(
      id: value['id'] as String,
      endReason: _endReason(value['end_reason']),
      durationSeconds: duration is int && duration >= 0 ? duration : null,
    );
  }

  final String id;
  final CallEndReason? endReason;
  final int? durationSeconds;

  bool get completed => endReason == CallEndReason.completed;

  bool missed({required bool outgoing}) =>
      endReason == CallEndReason.missed ||
      endReason == CallEndReason.cancelled && !outgoing;

  /// Chat title. [outgoing] is true for the caller, who is the sender.
  String title({required bool outgoing}) => switch (endReason) {
    CallEndReason.completed || null => L10n.current.audioCall,
    CallEndReason.declined => L10n.current.declinedAudioCall,
    CallEndReason.cancelled when outgoing => L10n.current.cancelledAudioCall,
    CallEndReason.cancelled ||
    CallEndReason.missed => L10n.current.missedAudioCall,
  };
}

/// `02:41`, or `1:02:41` from one hour.
String formatCallDuration(Duration value) {
  final total = value.isNegative ? 0 : value.inSeconds;
  String two(int n) => n.toString().padLeft(2, '0');
  final hours = total ~/ 3600;
  final rest = '${two(total % 3600 ~/ 60)}:${two(total % 60)}';
  return hours == 0 ? rest : '$hours:$rest';
}
