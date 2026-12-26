import 'package:flutter/material.dart';
import 'package:travibe/l10n/app_localizations.dart';

/// Device permissions Travibe asks for, each with the copy shown by the shared
/// "Open Settings" sheet once the system prompt can no longer be shown.
enum AppPermission {
  notifications(Icons.notifications_rounded),
  photos(Icons.photo_library_rounded),
  photosAdd(Icons.download_rounded),
  camera(Icons.photo_camera_rounded),
  microphone(Icons.mic_rounded, svg: 'assets/images/icons/microphone-2.svg');

  const AppPermission(this.icon, {this.svg});
  final IconData icon;

  /// The app's own icon, drawn instead of [icon] when there is one.
  final String? svg;

  String title(AppLocalizations l10n) => switch (this) {
    notifications => l10n.notificationsAreOff,
    photos => l10n.allowPhotoAccess,
    photosAdd => l10n.allowSavingPhotos,
    camera => l10n.allowCameraAccess,
    microphone => l10n.allowMicrophoneAccess,
  };

  String message(AppLocalizations l10n) => switch (this) {
    notifications => l10n.turnOnNotificationsInSettingsKnow,
    photos => l10n.travibeNeedsAccessPhotosSoCan,
    photosAdd => l10n.travibeNeedsPermissionAddPhotosSo,
    camera => l10n.travibeNeedsCameraTakePhotosPosts,
    microphone => l10n.travibeNeedsMicrophoneVoiceCallsVoice,
  };
}
