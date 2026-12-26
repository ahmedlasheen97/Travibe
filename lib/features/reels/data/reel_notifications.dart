import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:travibe/core/notifications/local_notifications.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/l10n/l10n.dart';

/// Tells the author, outside the app, that an upload waits for Wi-Fi.
abstract interface class ReelNotifications {
  /// Starts delivering "Continue on mobile data", also when it opened the app.
  Future<void> start(void Function(String jobId) onContinue);
  Future<void> showPaused(String jobId);
  Future<void> hidePaused(String jobId);
  void stop();
}

class LocalReelNotifications implements ReelNotifications {
  LocalReelNotifications({LocalNotifications? notifications})
    : _notifications = notifications ?? LocalNotifications.instance;
  final LocalNotifications _notifications;

  static const continueAction = 'reel_continue';
  static const _feature = 'reels', _payload = 'reel-upload:';

  /// Below the ids of calls, which start at 0x40000000.
  static int notificationId(String jobId) =>
      (int.tryParse(jobId.split('-').first) ?? 0) & 0x3fffffff;

  @override
  Future<void> start(void Function(String jobId) onContinue) async {
    try {
      await _notifications.initialize();
      await _notifications.listen(_feature, (response) {
        final payload = response.payload ?? '';
        if (response.actionId == continueAction &&
            payload.startsWith(_payload)) {
          onContinue(payload.substring(_payload.length));
        }
      });
    } catch (_) {
      // The app itself still shows the paused upload.
    }
  }

  @override
  Future<void> showPaused(String jobId) async {
    try {
      final l10n = L10n.current;
      await _notifications.plugin.show(
        id: notificationId(jobId),
        title: l10n.reelUploadPaused,
        payload: '$_payload$jobId',
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            'reel_uploads',
            l10n.reelUploadsChannel,
            channelDescription: l10n.reelUploadsChannelDescription,
            icon: 'ic_upload_notification',
            color: DarkColors.primaryColor,
            actions: [
              // Opens the app, which owns the upload queue.
              AndroidNotificationAction(
                continueAction,
                l10n.continueOnMobileData,
                showsUserInterface: true,
              ),
            ],
          ),
          // No button: Firebase owns notification taps on iOS. A tap opens the
          // app, where the button is.
          iOS: const DarwinNotificationDetails(),
        ),
      );
    } catch (_) {}
  }

  @override
  Future<void> hidePaused(String jobId) async {
    try {
      await _notifications.plugin.cancel(id: notificationId(jobId));
    } catch (_) {}
  }

  @override
  void stop() => _notifications.stop(_feature);
}
