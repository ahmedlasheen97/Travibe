import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:livekit_client/livekit_client.dart';

enum CallAudioEvent {
  /// The other person is in the audio room.
  peerJoined,
  peerLeft,
  reconnecting,
  reconnected,

  /// The connection ended and will not come back by itself.
  disconnected,

  /// This account joined the call from another device.
  replaced,

  /// The audio could not be encrypted.
  encryptionFailed,
}

/// The audio of one call. A new instance is created per connection.
abstract interface class CallAudio {
  Stream<CallAudioEvent> get events;

  /// Joins and publishes the microphone only. Always end-to-end encrypted:
  /// throws instead of joining without [encryptionKey].
  Future<void> connect({
    required String url,
    required String token,
    required String encryptionKey,
    required bool muted,
    required bool speaker,
  });
  Future<void> setMuted(bool muted);
  Future<void> setSpeaker(bool on);
  Future<void> close();
}

class CallAudioException implements Exception {
  const CallAudioException(this.reason);
  final String reason;
  @override
  String toString() => 'CallAudioException($reason)';
}

class LiveKitCallAudio implements CallAudio {
  final _events = StreamController<CallAudioEvent>.broadcast();
  Room? _room;
  EventsListener<RoomEvent>? _listener;
  bool _closed = false;

  @override
  Stream<CallAudioEvent> get events => _events.stream;

  void _emit(CallAudioEvent event) {
    if (!_closed) _events.add(event);
  }

  /// Audio only, encrypted, starting on the earpiece unless [speaker].
  @visibleForTesting
  static RoomOptions roomOptions(
    BaseKeyProvider keys, {
    required bool speaker,
  }) => RoomOptions(
    encryption: E2EEOptions(keyProvider: keys),
    defaultAudioOutputOptions: AudioOutputOptions(speakerOn: speaker),
  );

  @override
  Future<void> connect({
    required String url,
    required String token,
    required String encryptionKey,
    required bool muted,
    required bool speaker,
  }) async {
    if (encryptionKey.isEmpty) throw const CallAudioException('no_key');
    if (Uri.tryParse(url)?.scheme != 'wss') {
      throw const CallAudioException('insecure_url');
    }
    // The SDK logs its socket address, which carries the token.
    disableLogging();
    // Frames are dropped, never sent in the clear, until encryption is ready.
    final keys = await BaseKeyProvider.create(
      discardFrameWhenCryptorNotReady: true,
    );
    await keys.setSharedKey(encryptionKey);
    if (_closed) throw const CallAudioException('closed');
    final room = _room = Room(roomOptions: roomOptions(keys, speaker: speaker));
    _listener = room.createListener()
      ..on<ParticipantConnectedEvent>((_) => _emit(CallAudioEvent.peerJoined))
      ..on<ParticipantDisconnectedEvent>((_) {
        if (room.remoteParticipants.isEmpty) _emit(CallAudioEvent.peerLeft);
      })
      ..on<RoomReconnectingEvent>((_) => _emit(CallAudioEvent.reconnecting))
      ..on<RoomResumingEvent>((_) => _emit(CallAudioEvent.reconnecting))
      ..on<RoomReconnectedEvent>((_) => _emit(CallAudioEvent.reconnected))
      ..on<TrackE2EEStateEvent>((event) {
        // A few undecryptable frames are normal while keys settle.
        if (event.state == E2EEState.kEncryptionFailed ||
            event.state == E2EEState.kInternalError) {
          _emit(CallAudioEvent.encryptionFailed);
        }
      })
      ..on<RoomDisconnectedEvent>(
        (event) => _emit(
          event.reason == DisconnectReason.duplicateIdentity
              ? CallAudioEvent.replaced
              : CallAudioEvent.disconnected,
        ),
      );
    await room.connect(url, token);
    if (_closed) {
      await _release();
      throw const CallAudioException('closed');
    }
    await AudioManager.instance.setSpeakerOutputPreferred(speaker);
    await room.localParticipant?.setMicrophoneEnabled(!muted);
    if (room.remoteParticipants.isNotEmpty) _emit(CallAudioEvent.peerJoined);
  }

  @override
  Future<void> setMuted(bool muted) async {
    await _room?.localParticipant?.setMicrophoneEnabled(!muted);
  }

  @override
  Future<void> setSpeaker(bool on) =>
      AudioManager.instance.setSpeakerOutputPreferred(on);

  Future<void> _release() async {
    final room = _room, listener = _listener;
    _room = null;
    _listener = null;
    try {
      await listener?.dispose();
      await room?.disconnect();
    } catch (_) {
      // Leaving is best effort; dispose below still frees the microphone.
    }
    try {
      await room?.dispose();
    } catch (_) {}
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _release();
    await _events.close();
  }
}
