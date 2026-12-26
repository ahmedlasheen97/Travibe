# Release 1.1.0 (Android)

Version `1.1.0+2`, application ID `com.travibeapp.app`, targetSdk and compileSdk
36, minSdk 24. The permission table was compiled from the app, plugin and library
manifests.

## Permissions

| Permission | Source | Why | Play declaration |
| --- | --- | --- | --- |
| INTERNET, ACCESS_NETWORK_STATE | App, plugins | API, media, Wi-Fi checks | No |
| POST_NOTIFICATIONS | App, Firebase | Notifications | No |
| CAMERA | App, camera | Recording reels | No form; Data safety |
| RECORD_AUDIO | App, camera, record | Calls, voice notes, reels | No form; Data safety |
| MODIFY_AUDIO_SETTINGS | App, WebRTC audio library | Earpiece / speaker | No |
| FOREGROUND_SERVICE | App, WorkManager | Base permission for the call service | No |
| **FOREGROUND_SERVICE_MICROPHONE** | App | Call audio continues in the background | **Yes, with a video** |
| BLUETOOTH (Android 11 and below) | WebRTC audio library | Headset routing | No |
| WAKE_LOCK | Firebase, WorkManager, Media3 | Push, uploads, playback | No |
| RECEIVE_BOOT_COMPLETED | WorkManager | Resume queued uploads after a restart | No |
| VIBRATE | Notifications, vibration | Call and notification vibration | No |
| WRITE_EXTERNAL_STORAGE (Android 9 and below) | App, camera | Save chat media | No |
| READ_EXTERNAL_STORAGE (Android 12L and below) | App | Never requested; declared only to limit the copy implied by WRITE_EXTERNAL_STORAGE | No |
| `c2dm.permission.RECEIVE`, `DYNAMIC_RECEIVER_NOT_EXPORTED` | Firebase, AndroidX | Internal | No |

USE_BIOMETRIC and USE_FINGERPRINT are already removed. There is no full-screen intent, location, contacts, photo/video library or data-sync permission, so **no full-screen intent declaration**.

**Foreground service types**
- `microphone`: the call service. Used.
- `dataSync`: `UIDTJobService` from `background_downloader`. **Not used**: reel uploads run through WorkManager at default priority.

In `android/app/src/main/AndroidManifest.xml`, `UIDTJobService` is removed, so no
data-sync declaration is needed. Camera, autofocus and microphone hardware are
optional, so Play does not hide the app from devices without them.

**Your Play Console step:** App content → Foreground service permissions → Microphone, for voice calls. Video: start a call, go to the home screen, show the ongoing-call notification, return, hang up.

## Ringtone and ringback
- `call_ringtone.wav` and `call_ringback.wav` are **placeholders we generated**, according to `docs/VOICE_CALLS.md` and `call_ringer.dart`. They were added with the calls feature (`1066d13`).
- Nothing points to a third-party source, so I see no licence blocker. The generator script is not in the repo, so the notes are the only evidence.
- When the app is in the background, the phone's own ringtone plays instead.

## Release notes

**English (393 characters)**
```
What's new in Travibe 1.1:
• Arabic: use the whole app in Arabic, with right-to-left layout.
• Voice calls: call your travel buddies from your chats.
• Reels: record or upload short travel videos, and watch reels from other travelers.
• Edit messages: fix a text message after you send it.
• Better comments: a cleaner comment box and faster deleting.
• Bug fixes and performance improvements.
```

**Arabic (349 characters)**
```
الجديد في Travibe 1.1:
• العربية: استخدم التطبيق بالكامل باللغة العربية، من اليمين إلى اليسار.
• المكالمات الصوتية: اتصل برفاق السفر من داخل المحادثة.
• الريلز: سجّل أو ارفع فيديوهات سفر قصيرة، وشاهد ريلز المسافرين الآخرين.
• تعديل الرسائل: عدّل رسالتك النصية بعد إرسالها.
• تعليقات أفضل: مربع تعليق أبسط وحذف أسرع.
• إصلاح أخطاء وتحسينات في الأداء.
```

## Data safety and privacy policy

**Data safety: review these against your current answers**

| Data type | What to declare |
| --- | --- |
| Voice or sound recordings | Collected, optional, app functionality. Now covers live call audio and reel sound as well as voice notes |
| Videos | Collected, optional, app functionality. Now covers reels, up to 1 GB |
| Other in-app messages | Now includes call entries in chat: caller, time, duration, result |
| Other user-generated content | Reel captions and the optional call rating |
| Encrypted in transit | Yes |
| Shared with third parties | No, if LiveKit hosting and the video provider act only as our service providers |

- Camera and microphone are permissions, not data types; the data they produce is covered above.
- Do not use Play's end-to-end encryption exemption for calls. The audio is encrypted end to end, but our server issues the key.

**Privacy policy** (you edit it at `/admin/legal-pages`; it is dated 25 Nov 2026 and limits microphone use to voice notes)

- *Section 1:* "Reels: videos you record or upload, with their sound and caption."
- *Section 2:* "Voice call details, such as who called whom, the time, duration and result, and any call quality rating you choose to give."
- *Section 4, replace the first sentence:* "The app uses your camera, photo library or microphone only when you choose to take or pick a photo or video, record a reel or voice note, or make or answer a voice call. During a call, the microphone may stay on while the app is in the background, and a notification is shown on Android."
- *Section 4, add:* "Voice calls are encrypted and are not recorded or stored by us."
- *Section 7:* "A video provider that stores, processes and delivers the videos you upload, including reels." and "A voice call provider that carries call audio between participants."

Publish the policy before the release goes live.
