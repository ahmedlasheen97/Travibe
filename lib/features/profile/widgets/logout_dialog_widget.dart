import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:travibe/core/widgets/glass_confirm_dialog.dart';
import 'package:travibe/features/auth/cubit/sign_out_cubit.dart';
import 'package:travibe/features/auth/data/auth_repo.dart';
import 'package:travibe/l10n/l10n.dart';

/// Same explicit-only dismissal, API and session lifecycle; compact glass surface.
Future<bool> showLogOutDialogWidget(
  BuildContext context, {
  AuthRepo? authRepo,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.black54,
    builder: (_) => BlocProvider(
      create: (_) => SignOutCubit(repo: authRepo),
      child: BlocConsumer<SignOutCubit, SignOutState>(
        listener: (context, state) {
          if (state.signedOut) Navigator.pop(context, true);
        },
        builder: (context, state) => GlassConfirmDialog(
          surfaceKey: const ValueKey('logout-glass-surface'),
          title: context.l10n.logOut,
          message: context.l10n.sureWantLogOutTravibe,
          confirmLabel: context.l10n.logOutTitle,
          loading: state.loading,
          loadingLabel: context.l10n.loggingOut,
          error: state.error,
          notice: state.sessionChanged
              ? context.l10n.sessionChangedCloseDialogReopenSettings
              : null,
          confirmEnabled: !state.sessionChanged,
          onConfirm: context.read<SignOutCubit>().submit,
        ),
      ),
    ),
  );
  return result ?? false;
}
