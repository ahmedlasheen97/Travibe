import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:travibe/core/utils/viewer_identity.dart';
import 'package:travibe/core/widgets/glass_confirm_dialog.dart';
import 'package:travibe/core/widgets/travibe_toast.dart';
import 'package:travibe/features/block/cubit/block_cubit.dart';
import 'package:travibe/features/block/widgets/block_user_button.dart';
import 'package:travibe/features/follow/widgets/follow_action_builder.dart';
import 'package:travibe/features/home/cubit/hidden_posts_cubit.dart';
import 'package:travibe/features/home/cubit/posts_cubit.dart';
import 'package:travibe/features/home/data/post_model.dart';
import 'package:travibe/features/home/widgets/own_post_actions.dart';
import 'package:travibe/features/home/widgets/post_options_sheet.dart';
import 'package:travibe/features/home/widgets/post_report_flow.dart';
import 'package:travibe/features/home/widgets/report_content_flow.dart';
import 'package:travibe/features/reels/playback/reel_playback.dart';
import 'package:travibe/features/reels/widgets/reel_options_sheet.dart';
import 'package:travibe/l10n/l10n.dart';

bool isOwnReel(BuildContext context, PostModel reel) =>
    isViewer(context, reel.userId.isNotEmpty ? reel.userId : reel.user.id);

/// ⋮ on a reel. [mutations] changes the viewer's own reel; every list learns
/// about the result through the shared cubits.
Future<void> showReelOptions(
  BuildContext context, {
  required PostModel reel,
  required ReelPlayback playback,
  required PostsCubit mutations,
}) async {
  final hidden = context.read<HiddenPostsCubit?>();
  final blocks = context.read<BlockCubit?>();
  final toast = TravibeToast.of(context);
  if (hidden?.state.pending.contains(reel.id) == true ||
      blocks?.state.pending.contains(reel.user.id) == true) {
    return;
  }
  final own = isOwnReel(context, reel);
  final action = await ReelOptionsSheet.show(
    context,
    playback: playback,
    commentsDisabled: reel.commentsDisabled,
    canUnfollow: unfollowNameFor(context, reel.user, own: own) != null,
    actions: own
        ? ownPostActions
        : {
            if (hidden != null) ...[
              PostOptionAction.notInterested,
              PostOptionAction.hidePost,
              PostOptionAction.report,
            ],
            if (blocks != null) PostOptionAction.blockUser,
          },
  );
  if (action == null || !context.mounted) return;
  switch (action) {
    case PostOptionAction.toggleComments || PostOptionAction.copyLink:
      await runOwnPostAction(
        context,
        action: action,
        post: reel,
        feed: mutations,
      );
    case PostOptionAction.deletePost:
      final confirmed = await showGlassConfirmDialog(
        context,
        title: context.l10n.deleteThisReel,
        message: context.l10n.deletedReelCantBeRestored,
        confirmLabel: context.l10n.commonDelete,
      );
      if (!confirmed) return;
      final error = await mutations.deletePost(reel);
      toast.present(
        error == null
            ? TravibeToastData.info(L10n.current.reelDeleted)
            : TravibeToastData.error(error.message),
      );
    case PostOptionAction.unfollow:
      await FollowActionBuilder.confirmUnfollow(
        context,
        userId: reel.user.id,
        name: reel.user.name,
      );
    case PostOptionAction.notInterested:
      await notInterestedFlow(context, postId: reel.id, hidden: hidden!);
    case PostOptionAction.hidePost:
      final error = await hidden!.setHidden(reel.id, true);
      toast.present(
        error != null
            ? TravibeToastData.error(error.message)
            : TravibeToastData.info(
                L10n.current.reelHidden,
                actionLabel: L10n.current.commonUndo,
                onAction: () => unawaited(hidden.setHidden(reel.id, false)),
              ),
      );
    case PostOptionAction.report:
      await reportContentFlow(
        context,
        noun: 'reel',
        send: (submission) => hidden!.repo.reportPost(
          reel.id,
          submission.reason,
          description: submission.description,
        ),
      );
    case PostOptionAction.blockUser:
      await confirmBlockChange(
        context,
        reel.user.id,
        blocked: true,
        name: reel.user.name,
      );
  }
}
