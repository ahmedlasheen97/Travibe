import 'package:travibe/core/widgets/travibe_toast.dart';
import 'package:travibe/l10n/l10n.dart';
import 'package:travibe/core/widgets/glass_confirm_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:travibe/features/block/cubit/block_cubit.dart';

Future<void> confirmBlockChange(
  BuildContext context,
  String userId, {
  required bool blocked,
  String? name,
}) async {
  final cubit = context.read<BlockCubit>();
  if (cubit.state.pending.contains(userId)) return;
  final error = await cubit.checkStatus(userId);
  if (!context.mounted) return;
  if (error != null) {
    TravibeToast.show(context, TravibeToastData.error(error.message));
    return;
  }
  if (cubit.state.pending.contains(userId) ||
      cubit.state.isBlocked(userId) == blocked) {
    return;
  }
  final action = blocked
      ? context.l10n.commonBlock
      : context.l10n.commonUnblock;
  final confirmed = await showGlassConfirmDialog(
    context,
    title: blocked
        ? context.l10n.blockUserTitle
        : context.l10n.unblockUserTitle,
    message: blocked
        ? context.l10n.blockExistingFollowsWillRemain(
            name ?? context.l10n.thisUser,
          )
        : context.l10n.unblockExistingFollowRelationshipsWillRemain(
            name ?? context.l10n.thisUser,
          ),
    confirmLabel: action,
    destructive: blocked,
  );
  if (!confirmed || !context.mounted) return;
  final result = await cubit.setBlocked(userId, blocked);
  if (!context.mounted) return;
  if (result != null) {
    TravibeToast.show(
      context,
      TravibeToastData.error(
        result.message,
        actionLabel: context.l10n.commonRetry,
        onAction: () =>
            confirmBlockChange(context, userId, blocked: blocked, name: name),
      ),
    );
  }
}

class BlockUserButton extends StatelessWidget {
  const BlockUserButton({
    super.key,
    required this.userId,
    this.initialBlocked = false,
    this.name,
  });
  final String userId;
  final bool initialBlocked;
  final String? name;

  @override
  Widget build(BuildContext context) => BlocBuilder<BlockCubit, BlockState>(
    builder: (context, state) {
      final blocked = state.isBlocked(userId, fallback: initialBlocked);
      final pending = state.pending.contains(userId);
      return TextButton(
        onPressed: pending
            ? null
            : () => confirmBlockChange(
                context,
                userId,
                blocked: !blocked,
                name: name,
              ),
        child: Text(
          pending
              ? context.l10n.commonUpdating
              : blocked
              ? context.l10n.commonUnblock
              : context.l10n.commonBlock,
        ),
      );
    },
  );
}
