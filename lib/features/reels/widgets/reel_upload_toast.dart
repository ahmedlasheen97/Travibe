import 'package:flutter/material.dart';
import 'package:travibe/core/widgets/glass_confirm_dialog.dart';
import 'package:travibe/core/widgets/travibe_toast.dart';
import 'package:travibe/core/widgets/upload_progress_ring.dart';
import 'package:travibe/features/reels/cubit/reel_upload_cubit.dart';
import 'package:travibe/features/reels/data/reel_limits.dart';
import 'package:travibe/features/reels/data/reel_network.dart';
import 'package:travibe/l10n/l10n.dart';

Future<bool> showDiscardReelDialog(BuildContext context) =>
    showGlassConfirmDialog(
      context,
      title: context.l10n.discardReel,
      message: context.l10n.reelWontBePublished,
      confirmLabel: context.l10n.commonDiscard,
    );

/// Whether a video of [size] bytes must wait for Wi-Fi; null when there was
/// nothing to ask, see [ReelLimits.wifiOnly]. Asks only for a large one on mobile data, and closing the
/// question waits, so nothing is spent.
Future<bool?> askToWaitForWifi(BuildContext context, int size) async {
  if (size <= ReelLimits.mobileDataBytes || !await onMobileData()) return null;
  if (!context.mounted) return true;
  return !await showGlassConfirmDialog(
    context,
    title: context.l10n.mobileData,
    message: context.l10n.reelUseMobileData('${size ~/ (1024 * 1024)}'),
    confirmLabel: context.l10n.uploadAction,
    cancelLabel: context.l10n.waitForWifi,
    destructive: false,
    barrierDismissible: false,
  );
}

/// "Try again", with the same question.
Future<void> retryReel(
  BuildContext context,
  ReelUploadCubit uploads,
  ReelJobStatus job,
) async =>
    uploads.retry(job.id, wifiOnly: await askToWaitForWifi(context, job.size));

/// The sticky toast of an uploading or failed reel.
TravibeToastData reelUploadToast(
  ReelJobStatus job, {
  required VoidCallback onRetry,
  required VoidCallback onContinue,
  required VoidCallback onDiscard,
}) => job.phase == ReelJobPhase.failed
    ? TravibeToastData.error(
        job.message.isEmpty ? L10n.current.couldntPublishReel : job.message,
        actionLabel: job.canRetry ? L10n.current.commonRetry : null,
        onAction: job.canRetry ? onRetry : null,
        onClose: onDiscard,
      )
    : TravibeToastData.info(
        job.paused
            ? L10n.current.reelUploadPaused
            : L10n.current.uploadingYourReel,
        actionLabel: job.paused ? L10n.current.continueOnMobileData : null,
        onAction: job.paused ? onContinue : null,
        actionBelow: true,
        leading: UploadProgressRing(
          progress: job.progress,
          ringKey: const ValueKey('reel-upload-progress'),
        ),
      );
