import 'package:flutter/services.dart';

/// True when uploads would use mobile data; false on Wi-Fi, cable, offline or
/// when the phone does not say.
Future<bool> onMobileData() async {
  try {
    return await const MethodChannel(
          'travibe/chat_media',
        ).invokeMethod<bool>('isMobileData') ??
        false;
  } on PlatformException {
    return false;
  } on MissingPluginException {
    return false;
  }
}
