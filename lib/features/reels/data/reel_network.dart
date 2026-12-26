import 'package:flutter/services.dart';

/// True when uploads would use mobile data (on Android any metered network, so
/// a hotspot too); false on Wi-Fi, cable, offline or when the phone does not
/// say.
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

/// The same answer now and after every change of network. Silent while offline.
Stream<bool> mobileDataChanges() => const EventChannel('travibe/network')
    .receiveBroadcastStream()
    .where((event) => event is bool)
    .cast<bool>()
    .handleError((_) {});
