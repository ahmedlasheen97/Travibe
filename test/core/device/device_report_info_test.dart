import 'package:flutter_test/flutter_test.dart';
import 'package:travibe/core/device/device_report_info.dart';

void main() {
  test('toJson drops empty fields and trims', () {
    expect(
      const DeviceReportInfo(
        platform: 'android',
        appVersion: ' 1.0.0+1 ',
        osVersion: '',
      ).toJson(),
      {'platform': 'android', 'app_version': '1.0.0+1'},
    );
    expect(const DeviceReportInfo().toJson(), isEmpty);
  });

  test('toJson cuts fields to the API max lengths', () {
    final json = DeviceReportInfo(
      appVersion: 'v' * 40,
      osVersion: 'o' * 40,
      deviceModel: 'm' * 120,
    ).toJson();
    expect(json['app_version'], hasLength(DeviceReportInfo.maxAppVersion));
    expect(json['os_version'], hasLength(DeviceReportInfo.maxOsVersion));
    expect(json['device_model'], hasLength(DeviceReportInfo.maxDeviceModel));
  });
}
