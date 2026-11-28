import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Device details sent with a bug report (`POST /bug-reports`).
class DeviceReportInfo {
  const DeviceReportInfo({
    this.platform,
    this.appVersion,
    this.osVersion,
    this.deviceModel,
  });

  /// `ios` or `android`; null elsewhere.
  final String? platform;
  final String? appVersion, osVersion, deviceModel;

  /// API max lengths (`StoreBugReportRequest`).
  static const maxAppVersion = 32, maxOsVersion = 32, maxDeviceModel = 100;

  /// Non-empty fields only, cut to the API limits.
  Map<String, String> toJson() => {
    'platform': ?_clean(platform, 16),
    'app_version': ?_clean(appVersion, maxAppVersion),
    'os_version': ?_clean(osVersion, maxOsVersion),
    'device_model': ?_clean(deviceModel, maxDeviceModel),
  };

  static String? _clean(String? value, int max) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    return text.length <= max ? text : text.substring(0, max);
  }
}

/// Reads [DeviceReportInfo] from the running app. Inject a fake in tests.
class DeviceReportInfoSource {
  const DeviceReportInfoSource();

  /// Never throws: fields that can't be read are left null.
  Future<DeviceReportInfo> read() async {
    String? appVersion, osVersion, deviceModel;
    final platform = Platform.isIOS
        ? 'ios'
        : Platform.isAndroid
        ? 'android'
        : null;
    try {
      final package = await PackageInfo.fromPlatform();
      appVersion = package.buildNumber.isEmpty
          ? package.version
          : '${package.version}+${package.buildNumber}';
    } catch (_) {}
    try {
      final device = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final info = await device.androidInfo;
        osVersion = info.version.release;
        deviceModel = '${info.manufacturer} ${info.model}';
      } else if (Platform.isIOS) {
        final info = await device.iosInfo;
        osVersion = info.systemVersion;
        deviceModel = info.modelName.isNotEmpty
            ? info.modelName
            : info.utsname.machine;
      }
    } catch (_) {}
    return DeviceReportInfo(
      platform: platform,
      appVersion: appVersion,
      osVersion: osVersion,
      deviceModel: deviceModel,
    );
  }
}
