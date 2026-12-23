part of 'call_cubit.dart';

sealed class CallState {
  const CallState();
}

class CallIdle extends CallState {
  const CallIdle();
}

enum CallPhase {
  /// `POST /conversations/{id}/calls` is on its way.
  starting,

  /// The other phone rings.
  outgoing,

  /// This phone rings.
  incoming,

  /// Answered; joining the audio or waiting for the other person's audio.
  connecting,
  active,

  /// The app restarted during a call that is still active; tap to rejoin.
  rejoinable,
}

/// A call that is ringing or in progress.
class CallLive extends CallState {
  const CallLive({
    required this.peer,
    required this.conversationId,
    required this.phase,
    required this.outgoing,
    required this.since,
    this.callId,
    this.connectedAt,
    this.muted = false,
    this.speaker = false,
    this.reconnecting = false,
  });
  final CallPerson peer;
  final String conversationId;
  final CallPhase phase;

  /// This user started the call.
  final bool outgoing;

  /// When it started ringing.
  final DateTime since;

  /// Null until the server created the call.
  final String? callId;

  /// Start of the talk timer.
  final DateTime? connectedAt;
  final bool muted, speaker, reconnecting;

  bool get ringing =>
      phase == CallPhase.starting ||
      phase == CallPhase.outgoing ||
      phase == CallPhase.incoming;

  CallLive copyWith({
    CallPerson? peer,
    CallPhase? phase,
    String? callId,
    DateTime? connectedAt,
    bool? muted,
    bool? speaker,
    bool? reconnecting,
  }) => CallLive(
    peer: peer ?? this.peer,
    conversationId: conversationId,
    outgoing: outgoing,
    since: since,
    phase: phase ?? this.phase,
    callId: callId ?? this.callId,
    connectedAt: connectedAt ?? this.connectedAt,
    muted: muted ?? this.muted,
    speaker: speaker ?? this.speaker,
    reconnecting: reconnecting ?? this.reconnecting,
  );
}

enum CallOutcome {
  completed,

  /// The other person declined.
  declined,

  /// Nobody answered this user's call.
  noAnswer,

  /// The caller gave up, or this user did not answer in time.
  missed,
  busy,
  failed,

  /// Another device of this account answered or took over the call.
  answeredElsewhere,
}

/// Shown until dismissed.
class CallEnded extends CallState {
  const CallEnded({
    required this.peer,
    required this.conversationId,
    required this.outcome,
    required this.at,
    this.callId,
    this.duration,
    this.message,
    this.canRetry = false,
  });
  final CallPerson peer;
  final String conversationId;
  final CallOutcome outcome;
  final DateTime at;
  final String? callId;

  /// Talk time of a completed call.
  final Duration? duration;

  /// Reason for [CallOutcome.failed].
  final String? message;
  final bool canRetry;
}
