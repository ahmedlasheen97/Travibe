import 'package:flutter/material.dart';
import 'package:travibe/core/widgets/glass_confirm_dialog.dart';
import 'package:travibe/core/widgets/travibe_toast.dart';
import 'package:travibe/features/home/cubit/posts_cubit.dart';
import 'package:travibe/features/home/data/post_model.dart';
import 'package:travibe/features/home/widgets/post_options_sheet.dart';
import 'package:travibe/features/shares/data/post_share_actions.dart';
import 'package:travibe/l10n/l10n.dart';

Future<bool> showDeletePostDialog(BuildContext context) =>
    showGlassConfirmDialog(
      context,
      title: context.l10n.deleteThisPost,
      message: context.l10n.actionCantUndone,
      confirmLabel: context.l10n.commonDelete,
    );

/// Runs an own-post menu action. [feed] performs the mutation; every other
/// list learns about it through the shared PostActivityCubit.
Future<void> runOwnPostAction(
  BuildContext context, {
  required PostOptionAction action,
  required PostModel post,
  required PostsCubit feed,
}) async {
  final toast = TravibeToast.of(context);
  void show(String text, {bool error = false}) => toast.present(
    error ? TravibeToastData.error(text) : TravibeToastData.info(text),
  );

  switch (action) {
    case PostOptionAction.copyLink:
      try {
        await PostShareActions(verifiedPostUri: post.shareUri).copyLink();
        show(L10n.current.linkCopied);
      } catch (_) {
        show(L10n.current.unableCopyLinkTryAgain, error: true);
      }
    case PostOptionAction.toggleComments:
      final disable = !post.commentsDisabled;
      final error = await feed.setCommentsDisabled(post, disable);
      show(
        error?.message ??
            (disable
                ? L10n.current.commentingTurnedOff
                : L10n.current.commentingTurnedOn),
        error: error != null,
      );
    case PostOptionAction.deletePost:
      if (!await showDeletePostDialog(context)) return;
      final error = await feed.deletePost(post);
      show(error?.message ?? L10n.current.postDeleted, error: error != null);
    default:
      return;
  }
}
