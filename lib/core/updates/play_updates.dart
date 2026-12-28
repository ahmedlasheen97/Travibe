import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// What Google Play says about a newer version of the app.
class PlayUpdate {
  const PlayUpdate({
    this.available = false,
    this.inProgress = false,
    this.downloaded = false,
    this.flexibleAllowed = false,
    this.immediateAllowed = false,
    this.priority = 0,
    this.versionCode,
  });

  final bool available;

  /// Started earlier and not finished.
  final bool inProgress;

  /// Waits only for a restart.
  final bool downloaded;
  final bool flexibleAllowed, immediateAllowed;

  /// 0 to 5, set with the Play Developer API (docs/IN_APP_UPDATE.md).
  final int priority;
  final int? versionCode;
}

/// Google Play's in-app updates. Tests use a fake.
abstract interface class PlayUpdates {
  /// False wherever Play can't update this app; nothing else is called then.
  Future<bool> isSupported();
  Future<PlayUpdate> check();

  /// Google's flexible dialog. True once the update is downloaded, false when
  /// the user said no. Never completes if the download is cancelled later.
  Future<bool> download();

  /// Google's full-screen update.
  Future<void> updateNow();

  /// Restarts the app into the downloaded update.
  Future<void> install();
}

class GooglePlayUpdates implements PlayUpdates {
  const GooglePlayUpdates({
    this.release = kReleaseMode,
    this.installer = _installer,
    this.physicalDevice = _physicalDevice,
  });

  final bool release;
  final Future<String?> Function() installer;
  final Future<bool> Function() physicalDevice;

  static const playStore = 'com.android.vending';

  static Future<String?> _installer() async =>
      (await PackageInfo.fromPlatform()).installerStore;

  static Future<bool> _physicalDevice() async =>
      (await DeviceInfoPlugin().androidInfo).isPhysicalDevice;

  @override
  Future<bool> isSupported() async =>
      release &&
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android &&
      await installer() == playStore &&
      await physicalDevice();

  @override
  Future<PlayUpdate> check() async {
    final info = await InAppUpdate.checkForUpdate();
    return PlayUpdate(
      available: info.updateAvailability == UpdateAvailability.updateAvailable,
      inProgress:
          info.updateAvailability ==
          UpdateAvailability.developerTriggeredUpdateInProgress,
      downloaded: info.installStatus == InstallStatus.downloaded,
      flexibleAllowed: info.flexibleUpdateAllowed,
      immediateAllowed: info.immediateUpdateAllowed,
      priority: info.updatePriority,
      versionCode: info.availableVersionCode,
    );
  }

  @override
  Future<bool> download() async =>
      await InAppUpdate.startFlexibleUpdate() == AppUpdateResult.success;

  @override
  Future<void> updateNow() => InAppUpdate.performImmediateUpdate();

  @override
  Future<void> install() => InAppUpdate.completeFlexibleUpdate();
}
