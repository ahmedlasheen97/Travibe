import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import '../data/call_audio_service.dart';
import '../data/call_models.dart';
import '../data/call_notifications.dart';
import '../data/call_ringer.dart';
import '../data/calls_repo.dart';
import 'package:travibe/l10n/l10n.dart';

part 'call_state.dart';

/// The one voice call of this app. The server owns the call (`GET
/// /calls/{call}`); events, pushes and polls only bring its latest state here.
class CallCubit extends Cubit<CallState> {
  CallCubit({
    CallsRepo? repo,
    CallAudio Function()? audio,
    CallRinger? ringer,
    CallNotifications? notifications,
    PreferencesManager? preferences,
    DateTime Function()? clock,
    this.pollEvery = const Duration(seconds: 3),
    this.peerTimeout = const Duration(seconds: 15),
    this.requestTimeout = const Duration(seconds: 15),
    this.retryDelay = const Duration(seconds: 2),
  }) : _repo = repo ?? CallsRepo(),
       _newAudio = audio ?? LiveKitCallAudio.new,
       _ringer = ringer ?? ToneCallRinger(),
       notifications = notifications ?? CallNotifications(),
       _preferences = preferences ?? PreferencesManager(),
       _now = clock ?? DateTime.now,
       super(const CallIdle()) {
    _session = _preferences.sessionRevision;
    _preferences.addListener(_sessionChanged);
  }

  /// Only the ID of a call in progress is stored, to rejoin after a restart.
  static const activeCallKey = 'active_call_id';

  final CallsRepo _repo;
  final CallAudio Function() _newAudio;
  final CallRinger _ringer;
  final CallNotifications notifications;
  final PreferencesManager _preferences;
  final DateTime Function() _now;

  /// How often a ringing call is re-read while the socket is down.
  final Duration pollEvery;

  /// The other person may be absent from the audio this long.
  final Duration peerTimeout;
  final Duration requestTimeout, retryDelay;

  /// Whether `call.updated` can arrive; set by the host.
  bool Function() socketUp = () => false;

  late int _session;
  String? _me, _pendingHint;

  /// Bumped whenever the current call changes, so late work is dropped.
  int _op = 0;
  CallAudio? _audio;
  StreamSubscription<CallAudioEvent>? _audioEvents;
  Timer? _ringEnd, _poll, _peerGone;
  bool _peerHere = false, _polling = false;
  int _rejoins = 0;
  DateTime? _startBlockedUntil;

  /// Calls already finished here; late events must not reopen them.
  final _finished = <String>{};
  final _unavailable = <String>{};

  /// Calls this account rated, or is rating now.
  final _rated = <String>{};

  /// Conversations the server refused to start a call in (403/404).
  bool isUnavailable(String conversationId) =>
      _unavailable.contains(conversationId);

  bool get live => state is CallLive;
  CallLive? get _live => switch (state) {
    final CallLive value => value,
    _ => null,
  };
  bool _current(int op) => !isClosed && op == _op;
  void _set(CallState next) {
    if (!isClosed) emit(next);
  }

  // Account ----------------------------------------------------------------

  void account(String? id) {
    if (_me == id) return;
    if (_me != null) _abandon();
    _me = id;
    if (id == null) return;
    unawaited(_restore());
    if (_pendingHint case final hint?) {
      _pendingHint = null;
      unawaited(incomingHint(hint));
    }
  }

  void _sessionChanged() {
    if (_session == _preferences.sessionRevision) return;
    _session = _preferences.sessionRevision;
    _abandon();
    _me = null;
    _pendingHint = null;
    _finished.clear();
    _unavailable.clear();
    _rated.clear();
    _startBlockedUntil = null;
  }

  /// Leaves without a server request: this account's token is already gone.
  /// The other phone ends the call when this one is absent for 15 seconds.
  void _abandon() {
    if (state is CallIdle) return;
    _release();
    _set(const CallIdle());
  }

  /// Blocking the other person ends the call.
  void blockedUsers(Set<String> ids) {
    final live = _live;
    if (live != null && ids.contains(live.peer.id)) unawaited(hangUp());
  }

  /// Sends the call quality once per call. False when it was not saved and
  /// may be tried again; a 409 (already rated) can't be.
  Future<bool> rate(String callId, {required bool good}) async {
    if (!_rated.add(callId)) return true;
    try {
      await _repo.rate(callId, good: good).timeout(requestTimeout);
      return true;
    } catch (error) {
      if (error is ApiError && error.statusCode == 409) return true;
      _rated.remove(callId);
      return false;
    }
  }

  // Outgoing ---------------------------------------------------------------

  /// The microphone must already be allowed.
  Future<void> start(CallPerson peer, String conversationId) async {
    if (live || _me == null) return;
    final op = ++_op;
    final begun = _now();
    void fail(CallOutcome outcome, {String? message, bool retry = false}) =>
        _finish(outcome, message: message, canRetry: retry);
    _set(
      CallLive(
        peer: peer,
        conversationId: conversationId,
        phase: CallPhase.starting,
        outgoing: true,
        since: begun,
      ),
    );
    final blocked = _startBlockedUntil;
    if (blocked != null && blocked.isAfter(begun)) {
      return fail(
        CallOutcome.failed,
        message: _waitMessage(blocked.difference(begun)),
        retry: true,
      );
    }
    // Before the first await: Android only allows this from the foreground.
    unawaited(notifications.showOngoing(peer.name));
    try {
      final call = await _repo.start(conversationId).timeout(requestTimeout);
      if (!_current(op)) {
        // Cancelled while the request was on its way.
        unawaited(_endOnServer(call.id));
        return;
      }
      _set(_live!.copyWith(phase: CallPhase.outgoing, callId: call.id));
      if (call.status != CallStatus.ringing) return _apply(call);
      unawaited(_ringer.outgoing());
      _startRinging(call, call.ringLength);
    } catch (error) {
      if (!_current(op)) return;
      switch (error is ApiError ? error.statusCode : null) {
        case 409:
          fail(CallOutcome.busy);
        case 403 || 404:
          _unavailable.add(conversationId);
          fail(
            CallOutcome.failed,
            message: L10n.current.cantCallPersonRightNow,
          );
        case 429:
          final wait =
              (error as ApiError).retryAfter ?? const Duration(minutes: 1);
          _startBlockedUntil = _now().add(wait);
          fail(CallOutcome.failed, message: _waitMessage(wait), retry: true);
        default:
          fail(
            CallOutcome.failed,
            message: ApiError.messageOf(error),
            retry: true,
          );
      }
    }
  }

  static String _waitMessage(Duration wait) =>
      L10n.current.tooManyCallsTryAgainIn(wait.inSeconds + 1);

  /// "Try again" on a failed call.
  Future<void> retry() async {
    final ended = state;
    if (ended is CallEnded && ended.canRetry) {
      await start(ended.peer, ended.conversationId);
    }
  }

  // Incoming ---------------------------------------------------------------

  /// A push or notification named [callId]. The server decides if it rings.
  Future<void> incomingHint(String callId) async {
    if (!isCallId(callId) || _finished.contains(callId)) return;
    if (_me == null) {
      _pendingHint = callId;
      return;
    }
    if (live && _live!.callId != callId) return;
    final session = _session;
    try {
      final call = await _repo.show(callId).timeout(requestTimeout);
      if (!isClosed && session == _session) _apply(call);
    } catch (_) {
      // Nothing to show; the push or socket brings it again if it matters.
    }
  }

  /// `call.updated` from the socket.
  void onServerCall(Call call) => _apply(call, fresh: true);

  /// The microphone must already be allowed.
  Future<void> accept() async {
    final live = _live;
    if (live == null || live.phase != CallPhase.incoming) return;
    final id = live.callId!;
    final op = ++_op;
    _stopRinging();
    _set(live.copyWith(phase: CallPhase.connecting));
    unawaited(notifications.showOngoing(live.peer.name));
    unawaited(notifications.cancelIncoming(id));
    var lostResponse = false;
    for (var attempt = 0; ; attempt++) {
      try {
        final connection = await _repo.accept(id).timeout(requestTimeout);
        if (_current(op)) await _connect(connection, op);
        return;
      } catch (error) {
        if (!_current(op)) return;
        final status = error is ApiError ? error.statusCode : null;
        if (status == 409) {
          final call = await _read(id);
          if (!_current(op)) return;
          if (call?.status == CallStatus.active) {
            // Joining would disconnect the device that answered, unless the
            // lost response was this device's own answer.
            if (lostResponse) return _join(op);
            return _finish(CallOutcome.answeredElsewhere);
          }
          return call?.status == CallStatus.ended
              ? _apply(call!)
              : _finish(CallOutcome.missed);
        }
        if (status != null || attempt >= 1) {
          unawaited(_endOnServer(id));
          return _finish(
            CallOutcome.failed,
            message: ApiError.messageOf(error),
          );
        }
        lostResponse = true;
      }
    }
  }

  // Server state -----------------------------------------------------------

  /// [fresh] is true when [call] was sent just now, so a device clock that is
  /// wrong cannot shorten the ringing.
  void _apply(Call call, {bool fresh = false}) {
    final me = _me;
    if (isClosed || me == null || !call.involves(me)) return;
    if (_finished.contains(call.id)) return;
    final live = _live;
    if (live == null) {
      if (call.status == CallStatus.ringing && call.callee.id == me) {
        _ring(call, fresh: fresh);
      }
      return;
    }
    if (live.callId != call.id) return;
    switch (call.status) {
      case CallStatus.ringing:
        break;
      case CallStatus.active:
        if (live.phase == CallPhase.outgoing) {
          _stopRinging();
          _set(live.copyWith(phase: CallPhase.connecting));
          unawaited(_join(_op));
        } else if (live.phase == CallPhase.incoming) {
          _finish(CallOutcome.answeredElsewhere);
        }
      case CallStatus.ended:
        _finish(
          switch (call.endReason) {
            CallEndReason.completed => CallOutcome.completed,
            CallEndReason.declined when live.outgoing => CallOutcome.declined,
            // This account declined it on another device.
            CallEndReason.declined => CallOutcome.completed,
            CallEndReason.missed when live.outgoing => CallOutcome.noAnswer,
            CallEndReason.cancelled when live.outgoing => CallOutcome.completed,
            CallEndReason.missed ||
            CallEndReason.cancelled => CallOutcome.missed,
            null => CallOutcome.completed,
          },
          duration: call.durationSeconds == null
              ? null
              : Duration(seconds: call.durationSeconds!),
        );
    }
  }

  void _ring(Call call, {required bool fresh}) {
    var left = call.ringLength;
    if (!fresh && call.ringExpiresAt != null) {
      final byClock = call.ringExpiresAt!.difference(_now());
      if (byClock <= Duration.zero) return;
      if (byClock < left) left = byClock;
    }
    ++_op;
    _set(
      CallLive(
        peer: call.caller,
        conversationId: call.conversationId,
        phase: CallPhase.incoming,
        outgoing: false,
        since: _now(),
        callId: call.id,
      ),
    );
    // The in-app screen rings from here on.
    unawaited(notifications.cancelIncoming(call.id));
    unawaited(_ringer.incoming());
    _startRinging(call, left);
  }

  void _startRinging(Call call, Duration left) {
    _ringEnd?.cancel();
    _ringEnd = Timer(left, () => unawaited(_ringTimeUp(_op)));
    _poll?.cancel();
    _poll = Timer.periodic(pollEvery, (_) {
      if (!socketUp()) unawaited(sync());
    });
  }

  void _stopRinging() {
    _ringEnd?.cancel();
    _ringEnd = null;
    _poll?.cancel();
    _poll = null;
    unawaited(_ringer.stop());
  }

  Future<void> _ringTimeUp(int op) async {
    final live = _live;
    if (!_current(op) || live == null || !live.ringing) return;
    _stopRinging();
    if (!live.outgoing) return _finish(CallOutcome.missed);
    // It may have been answered or declined in the last moment.
    final call = await _read(live.callId!);
    if (!_current(op)) return;
    if (call != null && call.status != CallStatus.ringing) return _apply(call);
    _finish(CallOutcome.noAnswer);
  }

  Future<Call?> _read(String id) async {
    try {
      return await _repo.show(id).timeout(requestTimeout);
    } catch (_) {
      return null;
    }
  }

  /// Re-reads the current call, e.g. after the app or socket came back.
  Future<void> sync() async {
    final id = _live?.callId;
    if (id == null || _polling) return;
    _polling = true;
    final op = _op;
    try {
      final call = await _read(id);
      if (call != null && _current(op)) _apply(call);
    } finally {
      _polling = false;
    }
  }

  // Audio ------------------------------------------------------------------

  /// Requests a token for an active call and connects.
  Future<void> _join(int op) async {
    final id = _live?.callId;
    if (id == null) return;
    for (var attempt = 0; ; attempt++) {
      try {
        final connection = await _repo.token(id).timeout(requestTimeout);
        if (_current(op)) await _connect(connection, op);
        return;
      } catch (error) {
        if (!_current(op)) return;
        final status = error is ApiError ? error.statusCode : null;
        if (status == 409) {
          final call = await _read(id);
          if (!_current(op)) return;
          if (call?.status == CallStatus.ended) return _apply(call!);
        }
        if (status == 403 || attempt >= 2) {
          unawaited(_endOnServer(id));
          return _finish(
            CallOutcome.failed,
            message: ApiError.messageOf(error),
          );
        }
        await Future<void>.delayed(
          (error is ApiError ? error.retryAfter : null) ?? retryDelay,
        );
        if (!_current(op)) return;
      }
    }
  }

  Future<void> _connect(CallConnection connection, int op) async {
    final id = connection.call.id;
    await _closeAudio();
    if (!_current(op)) return;
    unawaited(_preferences.setString(activeCallKey, id));
    final audio = _audio = _newAudio();
    _peerHere = false;
    _audioEvents = audio.events.listen((event) => _onAudio(event, op));
    _waitForPeer(op);
    try {
      final live = _live!;
      await audio
          .connect(
            url: connection.url,
            token: connection.token,
            encryptionKey: connection.encryptionKey,
            muted: live.muted,
            speaker: live.speaker,
          )
          .timeout(requestTimeout + const Duration(seconds: 5));
      if (!_current(op)) return;
      // Buttons may have been tapped while connecting.
      final now = _live!;
      if (now.muted != live.muted) await audio.setMuted(now.muted);
      if (now.speaker != live.speaker) await audio.setSpeaker(now.speaker);
    } catch (_) {
      if (!_current(op)) return;
      unawaited(_endOnServer(id));
      _finish(
        CallOutcome.failed,
        message: L10n.current.unableConnectCallTryAgain,
        canRetry: _live!.outgoing,
      );
    }
  }

  void _waitForPeer(int op) {
    _peerGone?.cancel();
    _peerGone = Timer(peerTimeout, () {
      if (_current(op) && !_peerHere) unawaited(hangUp(lost: true));
    });
  }

  void _onAudio(CallAudioEvent event, int op) {
    final live = _live;
    if (!_current(op) || live == null) return;
    switch (event) {
      case CallAudioEvent.peerJoined:
        _peerHere = true;
        _peerGone?.cancel();
        _set(
          live.copyWith(
            phase: CallPhase.active,
            connectedAt: live.connectedAt ?? _now(),
            reconnecting: false,
          ),
        );
      case CallAudioEvent.peerLeft:
        _peerHere = false;
        _waitForPeer(op);
        _set(live.copyWith(reconnecting: true));
        // They most likely hung up: don't wait for the event.
        unawaited(sync());
      case CallAudioEvent.reconnecting:
        _set(live.copyWith(reconnecting: true));
      case CallAudioEvent.reconnected:
        _set(live.copyWith(reconnecting: !_peerHere));
      case CallAudioEvent.replaced:
        _finish(CallOutcome.answeredElsewhere);
      case CallAudioEvent.encryptionFailed:
        unawaited(_endOnServer(live.callId!));
        _finish(
          CallOutcome.failed,
          message: L10n.current.callCouldNotSecuredSoEnded,
        );
      case CallAudioEvent.disconnected:
        unawaited(_recover(op));
    }
  }

  /// The room closed: either the call ended or the connection was lost.
  Future<void> _recover(int op) async {
    final live = _live!;
    final id = live.callId!;
    _set(live.copyWith(reconnecting: true));
    final call = await _read(id);
    if (!_current(op)) return;
    if (call?.status == CallStatus.ended) return _apply(call!);
    if (_rejoins++ < 2) return _join(op);
    unawaited(_endOnServer(id));
    _finish(CallOutcome.failed, message: L10n.current.callDisconnected);
  }

  Future<void> toggleMute() async {
    final live = _live;
    if (live == null) return;
    final next = !live.muted;
    _set(live.copyWith(muted: next));
    try {
      await _audio?.setMuted(next);
    } catch (_) {
      // Never show "muted" while the microphone is still on.
      final now = _live;
      if (now != null && now.muted == next) _set(now.copyWith(muted: !next));
    }
  }

  Future<void> toggleSpeaker() async {
    final live = _live;
    if (live == null) return;
    final next = !live.speaker;
    _set(live.copyWith(speaker: next));
    try {
      await _audio?.setSpeaker(next);
    } catch (_) {
      final now = _live;
      if (now != null && now.speaker == next) {
        _set(now.copyWith(speaker: !next));
      }
    }
  }

  // Ending -----------------------------------------------------------------

  /// Cancels, declines or hangs up, depending on the phase. [lost] marks a
  /// call ended because the other person disappeared.
  Future<void> hangUp({bool lost = false}) async {
    final live = _live;
    if (live == null) return;
    final id = live.callId;
    if (id != null) unawaited(_endOnServer(id));
    if (live.connectedAt != null) {
      _finish(CallOutcome.completed);
    } else if (lost) {
      _finish(
        CallOutcome.failed,
        message: L10n.current.unableConnectCallTryAgain,
        canRetry: live.outgoing,
      );
    } else {
      if (id != null) _remember(id);
      _release();
      _set(const CallIdle());
    }
  }

  /// Both people stay busy until the server knows, so try a few times.
  Future<void> _endOnServer(String id) async {
    final session = _session;
    for (var attempt = 0; attempt < 3; attempt++) {
      if (session != _preferences.sessionRevision) return;
      try {
        await _repo.end(id).timeout(requestTimeout);
        return;
      } catch (error) {
        final status = error is ApiError ? error.statusCode : null;
        if (status == 401 || status == 403 || status == 404) return;
        await Future<void>.delayed(
          (error is ApiError ? error.retryAfter : null) ?? retryDelay,
        );
      }
    }
  }

  void _remember(String id) {
    _finished.add(id);
    if (_finished.length > 64) _finished.remove(_finished.first);
  }

  void _finish(
    CallOutcome outcome, {
    Duration? duration,
    String? message,
    bool canRetry = false,
  }) {
    final live = _live;
    if (live == null) return;
    if (live.callId case final id?) _remember(id);
    final at = _now();
    _release();
    _set(
      CallEnded(
        peer: live.peer,
        conversationId: live.conversationId,
        outcome: outcome,
        at: at,
        callId: live.callId,
        duration: outcome != CallOutcome.completed
            ? null
            : duration ??
                  (live.connectedAt == null
                      ? null
                      : at.difference(live.connectedAt!)),
        message: message,
        canRetry: canRetry,
      ),
    );
  }

  /// Stops everything the current call owns.
  void _release() {
    ++_op;
    _stopRinging();
    _peerGone?.cancel();
    _peerGone = null;
    _peerHere = false;
    _rejoins = 0;
    unawaited(_closeAudio());
    unawaited(notifications.hideOngoing());
    if (_live?.callId case final id?) {
      unawaited(notifications.cancelIncoming(id));
    }
    unawaited(_preferences.remove(activeCallKey));
  }

  Future<void> _closeAudio() async {
    final audio = _audio, events = _audioEvents;
    _audio = null;
    _audioEvents = null;
    unawaited(events?.cancel() ?? Future.value());
    try {
      await audio?.close();
    } catch (_) {}
  }

  /// Closes the ended screen.
  void dismiss() {
    if (state is CallEnded) _set(const CallIdle());
  }

  // Restart ----------------------------------------------------------------

  Future<void> _restore() async {
    final id = _preferences.getString(activeCallKey);
    if (id == null) return;
    final session = _session;
    if (!isCallId(id)) return _preferences.remove(activeCallKey);
    final call = await _read(id);
    final me = _me;
    if (isClosed || session != _session || me == null || live) return;
    if (call == null) return;
    if (call.status != CallStatus.active || !call.involves(me)) {
      return _preferences.remove(activeCallKey);
    }
    ++_op;
    _set(
      CallLive(
        peer: call.peerOf(me),
        conversationId: call.conversationId,
        phase: CallPhase.rejoinable,
        outgoing: call.caller.id == me,
        since: call.createdAt ?? _now(),
        callId: id,
        connectedAt: call.answeredAt,
      ),
    );
  }

  /// The microphone must already be allowed.
  Future<void> rejoin() async {
    final live = _live;
    if (live == null || live.phase != CallPhase.rejoinable) return;
    _set(live.copyWith(phase: CallPhase.connecting));
    unawaited(notifications.showOngoing(live.peer.name));
    await _join(_op);
  }

  @override
  Future<void> close() async {
    _preferences.removeListener(_sessionChanged);
    // The app is shutting down: keep the stored ID so it can rejoin.
    ++_op;
    _ringEnd?.cancel();
    _poll?.cancel();
    _peerGone?.cancel();
    unawaited(_closeAudio());
    unawaited(_ringer.dispose());
    return super.close();
  }
}
