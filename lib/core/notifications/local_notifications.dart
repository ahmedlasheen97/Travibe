import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// The plugin keeps one tap callback for the whole app and the last one set
/// wins, so every feature initializes the plugin and gets its taps here.
class LocalNotifications {
  LocalNotifications({FlutterLocalNotificationsPlugin? plugin})
    : plugin = plugin ?? FlutterLocalNotificationsPlugin();
  static final instance = LocalNotifications();

  final FlutterLocalNotificationsPlugin plugin;
  final _listeners = <String, void Function(NotificationResponse)>{};
  final _gotLaunch = <String>{};
  DidReceiveBackgroundNotificationResponseCallback? _background;

  /// Asks for no permission. [background] handles actions that do not open the
  /// app; once set it stays.
  Future<void> initialize({
    DidReceiveBackgroundNotificationResponseCallback? background,
  }) async {
    _background ??= background;
    await plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_call_notification'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestSoundPermission: false,
          requestBadgePermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: dispatch,
      onDidReceiveBackgroundNotificationResponse: _background,
    );
  }

  /// Taps for [feature], including, once, the one that launched the app. Every
  /// feature sees every tap and ignores what is not its own.
  Future<void> listen(
    String feature,
    void Function(NotificationResponse response) onTap,
  ) async {
    _listeners[feature] = onTap;
    if (!_gotLaunch.add(feature)) return;
    final launch = await plugin.getNotificationAppLaunchDetails();
    final response = launch?.notificationResponse;
    if (launch?.didNotificationLaunchApp == true && response != null) {
      onTap(response);
    }
  }

  void stop(String feature) => _listeners.remove(feature);

  @visibleForTesting
  void dispatch(NotificationResponse response) {
    for (final listener in [..._listeners.values]) {
      listener(response);
    }
  }
}
