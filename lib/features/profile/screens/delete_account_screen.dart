import 'package:travibe/core/constants/app_sizes.dart';
import 'package:travibe/core/widgets/glass_confirm_dialog.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:travibe/core/widgets/custom_text_field.dart';
import 'package:travibe/features/profile/widgets/settings_form.dart';
import 'package:flutter/material.dart';
import 'package:travibe/core/constants/feature_flags.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import '../cubit/account_deletion_cubit.dart';
import '../data/account_repo.dart';
import 'session_exit.dart';
import 'package:travibe/l10n/l10n.dart';

class DeleteAccountScreen extends StatefulWidget {
  const DeleteAccountScreen({super.key, this.repo});
  final AccountRepo? repo;
  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  final _password = TextEditingController();
  final _reason = TextEditingController();
  late final _cubit = AccountDeletionCubit(repo: widget.repo);
  bool _showingConfirmation = false;

  /// `POST /account/delete` takes an optional `reason` (max 500 characters).
  static const maxReason = 500;

  @override
  void initState() {
    super.initState();
    _password.addListener(_fieldChanged);
    _reason.addListener(_fieldChanged);
  }

  /// Rebuilds the submit button and the unsaved-changes guard.
  void _fieldChanged() => setState(() {});

  bool _canSubmit(AccountDeletionState state) =>
      _password.text.isNotEmpty &&
      !state.loading &&
      !state.sessionChanged &&
      state.error?.outcomeUncertain != true;

  Future<void> _submit() async {
    if (_showingConfirmation || !_canSubmit(_cubit.state)) return;
    FocusScope.of(context).unfocus();
    _showingConfirmation = true;
    try {
      final confirmed = await showGlassConfirmDialog(
        context,
        title: context.l10n.deleteYourAccount,
        message: context.l10n.actionCannotUndoneTravibeAccountWill,
        confirmLabel: context.l10n.commonDelete,
      );
      if (!mounted || !confirmed) return;
      final request = _cubit.submit(
        _password.text,
        confirmed: true,
        reason: kShowDeleteAccountReason ? _reason.text : null,
      );
      // Only the in-flight request body holds the password.
      _password.clear();
      await request;
    } finally {
      _showingConfirmation = false;
    }
  }

  @override
  void dispose() {
    _password.removeListener(_fieldChanged);
    _reason.removeListener(_fieldChanged);
    _password.clear();
    _password.dispose();
    _reason.dispose();
    _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<AccountDeletionCubit, AccountDeletionState>(
        bloc: _cubit,
        listener: (context, state) {
          if (state.sessionChanged) _password.clear();
          if (state.deleted) {
            _password.clear();
            openSignedOutScreen(context);
          }
        },
        builder: (context, state) {
          final error = state.error;
          final fieldError = error?.statusCode == 422 ? error!.message : null;
          return SettingsFormScaffold(
            title: context.l10n.deleteAccount,
            busy: state.loading,
            // Only a form that can still be sent has changes worth guarding.
            dirty:
                !state.deleted &&
                !state.sessionChanged &&
                error?.outcomeUncertain != true &&
                (_password.text.isNotEmpty || _reason.text.isNotEmpty),
            button: SettingsActionButton(
              key: const ValueKey('delete-account-submit'),
              label: context.l10n.deleteMyAccount,
              color: DarkColors.dangerColor,
              loading: state.loading,
              loadingLabel: context.l10n.deletingAccount,
              onPressed: _canSubmit(state) ? _submit : null,
            ),
            children: [
              SettingsNotice(
                context.l10n.accountProfilePostsMessagesRelatedData,
                danger: true,
              ),
              SizedBox(height: AppSizes.h24),
              CustomTextField(
                key: const ValueKey('delete-account-password'),
                title: context.l10n.currentPasswordTitle,
                isRequired: true,
                hintText: context.l10n.enterCurrentPassword2,
                controller: _password,
                passwordVisibilityToggle: true,
                enabled: !state.loading && !state.sessionChanged,
                errorText: fieldError,
                prefixIcon: SvgPicture.asset(
                  'assets/images/auth/lock.svg',
                  width: AppSizes.authIconSize,
                  height: AppSizes.authIconSize,
                ),
              ),
              if (kShowDeleteAccountReason) ...[
                SizedBox(height: AppSizes.h24),
                CustomTextField(
                  fieldKey: const ValueKey('delete-account-reason'),
                  title: context.l10n.problem,
                  controller: _reason,
                  hintText: context.l10n.whyWantDeleteAccount,
                  maxLength: maxReason,
                  reservePrefixSpace: false,
                  minLines: AppSizes.fieldMultilineMinLines,
                  maxLines: AppSizes.fieldMultilineMaxLines,
                  textCapitalization: TextCapitalization.sentences,
                  enabled: !state.loading && !state.sessionChanged,
                ),
              ],
              if (state.sessionChanged)
                Padding(
                  padding: EdgeInsets.only(top: AppSizes.h12),
                  child: Text(
                    context.l10n.sessionChangedReopenSettingsBeforeContinuing,
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
              if (error != null && fieldError == null)
                Padding(
                  padding: EdgeInsets.only(top: AppSizes.h12),
                  child: Text(
                    error.message,
                    style: const TextStyle(color: DarkColors.dangerColor),
                  ),
                ),
            ],
          );
        },
      );
}
