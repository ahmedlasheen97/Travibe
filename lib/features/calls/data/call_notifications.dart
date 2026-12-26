import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show DartPluginRegistrant;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/notifications/local_notifications.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/l10n/l10n.dart';
import 'call_models.dart';
import 'calls_repo.dart';

/// A tap on the incoming-call notification; [accept] for its Accept button.
class CallNotificationTap {
  const CallNotificationTap(this.callId, {required this.accept});
  final String callId;
  final bool accept;
}

/// System notifications of a call. Android only in Phase 1: iOS shows the
/// server's own alert and keeps the call alive with the audio mode.
abstract interface class CallNotifications {
  factory CallNotifications() =>
      Platform.isAndroid ? AndroidCallNotifications() : NoCallNotifications();

  /// Starts delivering taps, including the one that launched the app.
  /// [onOpen] and [onHangUp] come from the ongoing-call notification.
  Future<void> start(
    void Function(CallNotificationTap tap) onTap, {
    required void Function() onOpen,
    required void Function() onHangUp,
  });

  /// Keeps the microphone alive in the background (foreground service).
  Future<void> showOngoing(String name);
  Future<void> hideOngoing();
  Future<void> cancelIncoming(String callId);

  /// Calls whose incoming notification is still on screen.
  Future<List<String>> ringing();
}

class NoCallNotifications implements CallNotifications {
  const NoCallNotifications();
  @override
  Future<void> start(
    void Function(CallNotificationTap tap) onTap, {
    required void Function() onOpen,
    required void Function() onHangUp,
  }) async {}
  @override
  Future<void> showOngoing(String name) async {}
  @override
  Future<void> hideOngoing() async {}
  @override
  Future<void> cancelIncoming(String callId) async {}
  @override
  Future<List<String>> ringing() async => const [];
}

class AndroidCallNotifications implements CallNotifications {
  AndroidCallNotifications({LocalNotifications? notifications})
    : _notifications = notifications ?? LocalNotifications.instance;
  final LocalNotifications _notifications;
  FlutterLocalNotificationsPlugin get _plugin => _notifications.plugin;

  static const acceptAction = 'accept', declineAction = 'decline';

  /// `OngoingCallService`: the microphone service and its call notification.
  static const _service = MethodChannel('travibe/ongoing_call');
  static const _tag = 'incoming_call';

  /// FLAG_INSISTENT: repeat the ringtone until the notification goes away.
  static const _insistent = 4;

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  /// Stable positive 31-bit ID, the same in every isolate.
  static int notificationId(String callId) =>
      int.parse(callId.replaceAll('-', '').substring(24), radix: 16) &
          0x3fffffff |
      0x40000000;

  Future<void> _initialize() =>
      _notifications.initialize(background: callNotificationAction);

  static CallNotificationTap? _tap(NotificationResponse response) {
    final id = response.payload;
    return isCallId(id)
        ? CallNotificationTap(id!, accept: response.actionId == acceptAction)
        : null;
  }

  @override
  Future<void> start(
    void Function(CallNotificationTap tap) onTap, {
    required void Function() onOpen,
    required void Function() onHangUp,
  }) async {
    _service.setMethodCallHandler((call) async {
      if (call.method == 'open') onOpen();
      if (call.method == 'hangUp') onHangUp();
    });
    try {
      if (await _service.invokeMethod<bool>('takeOpen') == true) onOpen();
    } catch (_) {}
    try {
      await _initialize();
      await _notifications.listen('calls', (response) {
        final tap = _tap(response);
        if (tap != null) onTap(tap);
      });
    } catch (_) {
      // Calls still work in the app without system notifications.
    }
  }

  /// Runs in the FCM background isolate.
  Future<void> showIncoming(CallPush push, {DateTime? now}) async {
    final left = push.expiresAt?.difference(now ?? DateTime.now());
    if (left != null && left <= Duration.zero) return;
    await _initialize();
    // This isolate has no PreferencesManager.
    final l10n = L10n.of(await PreferencesManager.activeLanguage());
    await _android?.show(
      id: notificationId(push.callId),
      title: push.callerName ?? 'Travibe',
      body: l10n.callNotificationIncoming,
      payload: push.callId,
      notificationDetails: AndroidNotificationDetails(
        'incoming_calls',
        l10n.callChannelIncoming,
        channelDescription: l10n.callChannelIncomingDescription,
        importance: Importance.max,
        priority: Priority.max,
        category: AndroidNotificationCategory.call,
        visibility: NotificationVisibility.public,
        sound: const UriAndroidNotificationSound(
          'content://settings/system/ringtone',
        ),
        audioAttributesUsage: AudioAttributesUsage.notificationRingtone,
        additionalFlags: Int32List.fromList(const [_insistent]),
        ongoing: true,
        tag: _tag,
        color: DarkColors.primaryColor,
        timeoutAfter: (left ?? const Duration(seconds: 30)).inMilliseconds,
        actions: [
          AndroidNotificationAction(
            declineAction,
            l10n.commonDecline,
            titleColor: DarkColors.dangerColor,
          ),
          // Opens the app: Android only lets a microphone service start from
          // the foreground.
          AndroidNotificationAction(
            acceptAction,
            l10n.commonAccept,
            titleColor: Color(0xFF22C55E),
            showsUserInterface: true,
          ),
        ],
      ),
    );
  }

  @override
  Future<void> cancelIncoming(String callId) async {
    try {
      await _android?.cancel(id: notificationId(callId), tag: _tag);
    } catch (_) {}
  }

  @override
  Future<List<String>> ringing() async {
    try {
      return [
        for (final item in await _plugin.getActiveNotifications())
          if (item.tag == _tag && isCallId(item.payload)) item.payload!,
      ];
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> showOngoing(String name) async {
    try {
      final l10n = L10n.current;
      await _service.invokeMethod<void>('show', {
        'name': name,
        'body': l10n.callNotificationOngoing,
        'hangUp': l10n.end,
        'channelName': l10n.callChannelOngoing,
        'channelDescription': l10n.callChannelOngoingDescription,
      });
    } catch (_) {
      // The call continues; it may stop when the app goes to the background.
    }
  }

  @override
  Future<void> hideOngoing() async {
    try {
      await _service.invokeMethod<void>('hide');
    } catch (_) {}
  }
}

/// Android call push while the app is not on screen. Called by the FCM
/// background handler, in its own isolate. Returns whether it was a call.
Future<bool> handleBackgroundCallPush(Map<String, dynamic> data) async {
  final push = CallPush.tryParse(data);
  if (push == null) return false;
  if (!Platform.isAndroid) return true;
  DartPluginRegistrant.ensureInitialized();
  final notifications = AndroidCallNotifications();
  if (!push.ringing) {
    await notifications.cancelIncoming(push.callId);
    return true;
  }
  // A push that was already on its way when the user signed out.
  await PreferencesManager().init();
  if (PreferencesManager().hasSession) await notifications.showIncoming(push);
  return true;
}

/// Decline without opening the app; runs in a background isolate.
@pragma('vm:entry-point')
Future<void> callNotificationAction(NotificationResponse response) async {
  final id = response.payload;
  if (response.actionId != AndroidCallNotifications.declineAction ||
      !isCallId(id)) {
    return;
  }
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  try {
    await PreferencesManager().init();
    if (PreferencesManager().hasSession) await CallsRepo().end(id!);
  } catch (_) {
    // The ring time ends the call on the server.
  }
}
