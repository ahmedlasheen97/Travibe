import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:travibe/features/follow/cubit/follow_cubit.dart';
import 'package:travibe/features/home/data/post_model.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/core/widgets/options_sheet.dart';
import 'package:travibe/l10n/l10n.dart';

enum PostOptionAction {
  notInterested,

  /// "Unfollow"; shown only when [PostOptionsSheet.unfollowName] is set.
  unfollow,
  hidePost,
  report,
  blockUser,
  // Own post only.
  toggleComments,
  copyLink,
  deletePost,
}

/// [author]'s name when I follow them, for the ⋮ "Unfollow" row;
/// null on my own posts, when not following, or without a [FollowCubit].
/// With no flag from the server, only [FollowCubit] can say I follow them.
String? unfollowNameFor(
  BuildContext context,
  PostAuthorModel author, {
  required bool own,
}) {
  if (own) return null;
  final state = context.read<FollowCubit?>()?.state;
  if (state == null) return null;
  final relation = state.relationOf(
    author.id,
    initialFollowing: author.isFollowing,
    initialRequested: author.followRequested,
  );
  return relation == FollowRelation.following ? author.name : null;
}

/// Actions on someone else's post.
const otherPostActions = {
  PostOptionAction.notInterested,
  PostOptionAction.hidePost,
  PostOptionAction.report,
  PostOptionAction.blockUser,
};

/// Actions on the viewer's own post (Figma: own post menu).
const ownPostActions = {
  PostOptionAction.toggleComments,
  PostOptionAction.copyLink,
  PostOptionAction.deletePost,
};

class PostOptionsSheet extends StatelessWidget {
  const PostOptionsSheet({
    super.key,
    this.actions = const {
      PostOptionAction.notInterested,
      PostOptionAction.hidePost,
      PostOptionAction.report,
      PostOptionAction.blockUser,
    },
    this.commentsDisabled = false,
    this.unfollowName,
  });

  final Set<PostOptionAction> actions;

  /// Author name when I follow them: adds "Unfollow" to the sheet.
  final String? unfollowName;

  /// Switches the commenting row to "Turn on commenting".
  final bool commentsDisabled;

  static Future<PostOptionAction?> show(
    BuildContext context, {
    Set<PostOptionAction> actions = const {
      PostOptionAction.notInterested,
      PostOptionAction.hidePost,
      PostOptionAction.report,
      PostOptionAction.blockUser,
    },
    bool commentsDisabled = false,
    String? unfollowName,
  }) {
    return showOptionsSheet<PostOptionAction>(
      context,
      builder: (_) => PostOptionsSheet(
        actions: actions,
        commentsDisabled: commentsDisabled,
        unfollowName: unfollowName,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    void pick(PostOptionAction action) => Navigator.pop(context, action);
    return OptionsSheetBody(
      children: [
        if (actions.contains(PostOptionAction.toggleComments))
          OptionSheetTile(
            key: const ValueKey('post-option-toggle-comments'),
            icon: optionSvg(
              commentsDisabled
                  ? 'assets/images/icons/message.svg'
                  : 'assets/images/icons/comments_off.svg',
              tint: DarkColors.greyColor,
            ),
            label: commentsDisabled
                ? context.l10n.turnOnCommenting
                : context.l10n.turnOffCommenting,
            onTap: () => pick(PostOptionAction.toggleComments),
          ),
        if (actions.contains(PostOptionAction.copyLink))
          OptionSheetTile(
            key: const ValueKey('post-option-copy-link'),
            icon: optionSvg('assets/images/icons/link-2.svg'),
            label: context.l10n.copyLink,
            onTap: () => pick(PostOptionAction.copyLink),
          ),
        if (actions.contains(PostOptionAction.deletePost))
          OptionSheetTile(
            key: const ValueKey('post-option-delete'),
            icon: optionSvg(
              'assets/images/icons/trash.svg',
              tint: DarkColors.dangerColor,
            ),
            label: context.l10n.deletePost,
            color: DarkColors.dangerColor,
            onTap: () => pick(PostOptionAction.deletePost),
          ),
        if (unfollowName != null)
          OptionSheetTile(
            key: const ValueKey('post-option-unfollow'),
            icon: optionSvg(
              'assets/images/icons/user-remove.svg',
              tint: DarkColors.greyColor,
            ),
            label: context.l10n.commonUnfollow,
            onTap: () => pick(PostOptionAction.unfollow),
          ),
        if (actions.contains(PostOptionAction.notInterested))
          OptionSheetTile(
            key: const ValueKey('post-option-not-interested'),
            icon: optionSvg(
              'assets/images/icons/slash.svg',
              tint: DarkColors.greyColor,
            ),
            label: context.l10n.notInterested,
            onTap: () => pick(PostOptionAction.notInterested),
          ),
        if (actions.contains(PostOptionAction.hidePost))
          OptionSheetTile(
            key: const ValueKey('post-option-hide'),
            icon: optionSvg(
              'assets/images/onboarding/eye-slash.svg',
              tint: DarkColors.greyColor,
            ),
            label: context.l10n.hidePost,
            onTap: () => pick(PostOptionAction.hidePost),
          ),
        if (actions.contains(PostOptionAction.report))
          OptionSheetTile(
            key: const ValueKey('post-option-report'),
            icon: optionSvg(
              'assets/images/icons/flag.svg',
              tint: DarkColors.greyColor,
            ),
            label: context.l10n.commonReport,
            onTap: () => pick(PostOptionAction.report),
          ),
        if (actions.contains(PostOptionAction.blockUser))
          OptionSheetTile(
            key: const ValueKey('post-option-block'),
            icon: optionSvg(
              'assets/images/icons/user-remove.svg',
              tint: DarkColors.dangerColor,
            ),
            label: context.l10n.blockUser,
            color: DarkColors.dangerColor,
            onTap: () => pick(PostOptionAction.blockUser),
          ),
      ],
    );
  }
}
