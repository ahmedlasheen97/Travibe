# Voice calls (Phase 1)

1:1 voice calls while the app is open or in the background. REST holds the
state (`docs/openapi.json`, "Voice Calls"), LiveKit carries the audio, Reverb
and FCM only say "something changed". Code: `lib/features/calls/`.

| File | Role |
| --- | --- |
| `data/calls_repo.dart` | start, show, accept, token, end |
| `data/call_audio_service.dart` | `CallAudio` interface and its LiveKit version |
| `data/call_notifications.dart` | Android incoming and ongoing notifications, background push |
| `android/.../OngoingCallService.kt` | Android microphone service and its CallStyle notification |
| `data/call_ringer.dart` | In-app ringtone and ringback |
| `cubit/call_cubit.dart` | The app's one call; sealed `CallState` |
| `widgets/call_host.dart` | Feeds the cubit, opens the screen on the app navigator |
| `widgets/call_banner.dart` | "Tap to return" bar, in the `MaterialApp` builder |
| `widgets/call_chat_widgets.dart` | Header button, live card, call messages |

## Rules

- The server decides. A push or notification only names a call ID; the app
  reads `GET /calls/{id}` before ringing.
- Ringing always stops at the ring limit. While the socket is down, a ringing
  call is polled every 3 seconds.
- Microphone only, always end-to-end encrypted. No key, a non-`wss` URL or an
  encryption failure ends the call. The token and key are never stored or
  logged; only the call ID is stored, to rejoin after a restart.
- `409` on accept: read the call. If another device answered, close. Joining
  would disconnect that device.
- The other person may be missing for 15 seconds, then the call ends.
- Logout leaves without a request (the token is gone); the other phone ends the
  call after 15 seconds.
- `ChatReverbService.holdForCall` keeps the socket in the background during a
  call. Presence still goes offline.
- **iOS: no PushKit and no `voip_token`.** Apple kills apps that receive a VoIP
  push without reporting it to CallKit. Without the token the backend sends its
  normal FCM alert. PushKit and CallKit arrive together in Phase 2.
- Android: Accept opens the app, because a microphone service may only start
  from the foreground. Decline runs in a background isolate.

## Ongoing-call notification (Android)

- `OngoingCallService` replaces the plugin's service, which has no CallStyle.
  Android 12+ uses `CallStyle.forOngoingCall`; older versions get a coloured
  notification with an "End" button.
- Channel `ongoing_call_v2`: default importance (not under "Silent"), no sound.
  A channel's importance can't be raised later, so `ongoing_call` is deleted.
- Channel `travibe/ongoing_call`: `show`, `hide` and `takeOpen` from Dart;
  `open` (tap, goes straight to the call screen) and `hangUp` from Android.
- The first call this user starts asks for notifications (soft ask, then the
  system prompt), also after one refusal. It asks once, and the call goes on
  whatever the answer. It never delays answering. After a second refusal
  Android shows no prompt, so nothing is asked.

## Not in Figma

Declined, no answer, busy, missed and failed reuse the outgoing layout with a
status line. They close after 3 seconds; failed offers "Try again".
"Cancelled audio call" and "Declined audio call" use the grey card. One `call`
message draws both the "Started" and "Ended" cards; the start is the message
time minus the duration.

The rating (`kEnableCallRating`) is optional and shows after a completed call.
`CallCubit.rate` sends `POST /calls/{call}/rating` once per call; a `409` counts
as answered, any other failure brings the question back.

`assets/sounds/` holds generated placeholder tones.

## Needed from the backend

Before real testing:

1. Calls enabled, and two test accounts whose conversation has `can_call: true`.
2. iOS fallback alert: not in the spec. Confirm it is live, that its `data` has
   the Android keys (`type`, `call_id`, `status`, `ring_expires_at`,
   `conversation_id`, `caller_id`, `caller_name`), its title, body and sound,
   `apns-priority: 10`, and that it expires at `ring_expires_at`.
3. Android push: confirm it is data-only (no `notification` block),
   `priority: high`, with a TTL that ends at `ring_expires_at`.

Soon:

4. `GET /calls/current`: my ringing or active call, or null. Without it an
   iPhone user who opens the app from its icon while it rings sees nothing.

Nice to have:

5. `answered_at` and `ended_at` in the message's `call`, for exact card times.
6. An error code on start `409`: "you are in a call" or "they are in a call".

The LiveKit URL needs nothing: `accept` and `token` return it.

## Phase 2 (not built)

- iOS: PushKit and CallKit together, then send `voip_token`; VoIP capability
  and APNs setup on the server.
- Android: ConnectionService (Telecom), full-screen incoming call on the lock
  screen, and its Play Console declaration.
- Reliable ringing when the app is killed; system call history.
- Bluetooth headset selection (`BLUETOOTH_CONNECT`).
- Turning the screen off at the ear (proximity sensor).

## Before release

- `ITSAppUsesNonExemptEncryption` is `false` because the app used only HTTPS.
  Encrypted call audio may change that; check Apple's export rules.
- Google Play needs a declaration for the microphone foreground service.
