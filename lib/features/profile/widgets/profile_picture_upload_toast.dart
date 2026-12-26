import 'package:flutter/widgets.dart';
import 'package:travibe/core/widgets/travibe_toast.dart';
import 'package:travibe/l10n/l10n.dart';

/// Sticky toasts stay until replaced, also on the SnackBar path outside Root.
const _sticky = Duration(days: 1);

/// The floating toast for a profile picture upload, or null to clear it.
/// Same as Stories: white progress ring → green success, or red failure
/// with Retry and X. [progress] is the leading ring; callers pass one that
/// rebuilds itself so progress ticks don't re-present a SnackBar.
TravibeToastData? profilePictureToast({
  required bool uploading,
  required bool failed,
  required Widget progress,
  required VoidCallback onRetry,
  required VoidCallback onDiscard,
}) {
  if (uploading) {
    return TravibeToastData(
      message: L10n.current.uploadingYourPicture,
      leading: progress,
      duration: _sticky,
    );
  }
  if (failed) {
    return TravibeToastData(
      message: L10n.current.couldntUploadPicture,
      variant: TravibeToastVariant.error,
      actionLabel: L10n.current.commonRetry,
      onAction: onRetry,
      onClose: onDiscard,
      duration: _sticky,
    );
  }
  return null;
}

TravibeToastData get profilePictureUpdatedToast =>
    TravibeToastData.success(L10n.current.pictureUpdatedSuccessfully);

TravibeToastData get profileUpdatedToast =>
    TravibeToastData.success(L10n.current.profileUpdated);
