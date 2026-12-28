import 'package:travibe/core/widgets/travibe_toast.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:travibe/core/widgets/glass_confirm_dialog.dart';
import 'package:travibe/core/notifications/notification_soft_ask.dart';
import 'package:travibe/features/follow/cubit/follow_cubit.dart';
import 'package:travibe/l10n/l10n.dart';

export 'package:travibe/features/follow/cubit/follow_cubit.dart'
    show FollowRelation;

extension FollowRelationLabel on FollowRelation {
  bool get isFollowing => this == FollowRelation.following;
  bool get isRequested => this == FollowRelation.requested;
  String get label => switch (this) {
    FollowRelation.follow => L10n.current.followAction,
    FollowRelation.following => L10n.current.followStateFollowing,
    FollowRelation.requested => L10n.current.followStateRequested,
  };
}

/// Grey label used for the "Requested" state on every follow button.
const requestedFollowColor = Color(0xFF989693);

/// Keeps every occurrence of a user in sync without mutating feed/search models.
///
/// Tapping "Requested" asks before cancelling the pending request.
class FollowActionBuilder extends StatelessWidget {
  const FollowActionBuilder({
    super.key,
    required this.userId,
    required this.initialFollowing,
    this.initialRequested = false,
    this.isPrivate = false,
    required this.builder,
  });
  final String userId;
  final bool initialFollowing;
  final bool initialRequested;

  /// A follow becomes a request; shown optimistically as "Requested".
  final bool isPrivate;
  final Widget Function(
    BuildContext,
    FollowRelation relation,
    bool pending,
    VoidCallback? onToggle,
  )
  builder;

  static Future<bool> confirmCancelRequest(BuildContext context) =>
      showGlassConfirmDialog(
        context,
        title: context.l10n.cancelFollowRequest,
        message: context.l10n.canRequestFollowAccountAgainLater,
        confirmLabel: context.l10n.cancelFollowRequest2,
        cancelLabel: context.l10n.keepRequest,
      );

  /// "Unfollow {name}?" then an optimistic unfollow of [userId] (every card
  /// and profile updates at once); a failure rolls back with a toast.
  /// Returns whether the unfollow went through.
  static Future<bool> confirmUnfollow(
    BuildContext context, {
    required String userId,
    required String name,
  }) async {
    final cubit = context.read<FollowCubit>();
    final toast = TravibeToast.of(context);
    final confirmed = await showGlassConfirmDialog(
      context,
      title: context.l10n.unfollow(name),
      message: context.l10n.theirPostsWillNoLongerAppear,
      confirmLabel: context.l10n.commonUnfollow,
    );
    if (!confirmed) return false;
    final error = await cubit.toggle(userId, currentlyFollowing: true);
    if (error != null) {
      toast.present(TravibeToastData.error(error.message));
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<FollowCubit, FollowState>(
    builder: (context, state) {
      final relation = state.relationOf(
        userId,
        initialFollowing: initialFollowing,
        initialRequested: initialRequested,
      );
      final pending = state.pending.contains(userId);
      final allowed = context.read<FollowCubit>().canInteract(userId);
      return builder(
        context,
        relation,
        pending,
        pending || !allowed
            ? null
            : () async {
                final cubit = context.read<FollowCubit>();
                if (relation == FollowRelation.requested &&
                    !await confirmCancelRequest(context)) {
                  return;
                }
                final error = await cubit.toggle(
                  userId,
                  currentlyFollowing: relation == FollowRelation.following,
                  currentlyRequested: relation == FollowRelation.requested,
                  isPrivate: isPrivate,
                );
                if (!context.mounted) return;
                if (error != null) {
                  TravibeToast.show(
                    context,
                    TravibeToastData.error(error.message),
                  );
                } else if (relation == FollowRelation.follow) {
                  unawaited(
                    NotificationSoftAsk.maybeShow(
                      context,
                      NotificationPromptTrigger.firstFollow,
                    ),
                  );
                }
              },
      );
    },
  );
}
