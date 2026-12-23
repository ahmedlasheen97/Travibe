import 'package:flutter/material.dart';
import 'package:travibe/core/permissions/app_permission.dart';
import 'package:travibe/core/permissions/permission_flow.dart';
import 'package:travibe/core/permissions/permission_sheet.dart';
import 'package:travibe/features/chats/data/chat_device_media.dart';

typedef CallMicrophoneCheck = Future<bool> Function(BuildContext context);

/// Whether a call may use the microphone. Explains first, then shows the
/// system prompt; once that is blocked, offers Settings.
Future<bool> ensureCallMicrophone(
  BuildContext context, {
  ChatDeviceMedia device = const ChatDeviceMedia(),
}) async {
  try {
    switch (await device.microphone()) {
      case ChatMicrophonePermission.granted:
        return true;
      case ChatMicrophonePermission.permanentlyDenied ||
          ChatMicrophonePermission.restricted:
        if (context.mounted) {
          await PermissionFlow.showSettings(context, AppPermission.microphone);
        }
        return false;
      case ChatMicrophonePermission.notDetermined ||
          ChatMicrophonePermission.denied:
        if (!context.mounted) return false;
        final agreed = await showPermissionSheet(
          context,
          sheetKey: const ValueKey('call-microphone-soft-ask'),
          art: PermissionSheetIcon(
            AppPermission.microphone.icon,
            svg: AppPermission.microphone.svg,
          ),
          title: 'Use your microphone for calls',
          message:
              'Travibe needs your microphone so the other person can hear '
              'you. It is only on during a call.',
          confirmLabel: 'Continue',
        );
        return agreed &&
            await device.microphone(request: true) ==
                ChatMicrophonePermission.granted;
    }
  } catch (_) {
    return false;
  }
}
