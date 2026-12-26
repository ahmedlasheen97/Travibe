import 'package:flutter/material.dart';
import 'package:travibe/core/widgets/glass_confirm_dialog.dart';
import 'package:travibe/core/widgets/travibe_toast.dart';
import 'package:travibe/core/widgets/upload_progress_ring.dart';
import 'package:travibe/features/reels/cubit/reel_upload_cubit.dart';
import 'package:travibe/l10n/l10n.dart';

Future<bool> showDiscardReelDialog(BuildContext context) =>
    showGlassConfirmDialog(
      context,
      title: context.l10n.discardReel,
      message: context.l10n.reelWontBePublished,
      confirmLabel: context.l10n.commonDiscard,
    );

/// The sticky toast of an uploading or failed reel.
TravibeToastData reelUploadToast(
  ReelJobStatus job, {
  required VoidCallback onRetry,
  required VoidCallback onDiscard,
}) => job.phase == ReelJobPhase.failed
    ? TravibeToastData.error(
        job.message.isEmpty ? L10n.current.couldntPublishReel : job.message,
        actionLabel: job.canRetry ? L10n.current.commonRetry : null,
        onAction: job.canRetry ? onRetry : null,
        onClose: onDiscard,
      )
    : TravibeToastData.info(
        L10n.current.uploadingYourReel,
        leading: UploadProgressRing(
          progress: job.progress,
          ringKey: const ValueKey('reel-upload-progress'),
        ),
      );
