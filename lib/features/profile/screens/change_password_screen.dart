import 'package:travibe/core/constants/app_sizes.dart';
import 'package:travibe/core/theme/action_button_style.dart';
import 'package:travibe/core/widgets/back_button_widget.dart';
import 'package:flutter/material.dart';
import 'package:travibe/core/widgets/custom_text_field.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:travibe/core/widgets/travibe_toast.dart';
import 'package:travibe/features/auth/data/auth_repo.dart';
import 'package:travibe/features/profile/cubit/change_password_cubit.dart';
import 'package:travibe/features/profile/widgets/discard_changes_dialog_widget.dart';
import 'package:travibe/l10n/l10n.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key, this.repo});

  final AuthRepo? repo;

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  late final _cubit = ChangePasswordCubit(repo: widget.repo);

  @override
  void initState() {
    super.initState();
    for (final (controller, field) in [
      (_currentPasswordController, PasswordField.current),
      (_newPasswordController, PasswordField.password),
      (_confirmPasswordController, PasswordField.confirmation),
    ]) {
      controller.addListener(() {
        _cubit.clearFieldError(field);
        if (_dirty != _hasInput) setState(() => _dirty = _hasInput);
      });
    }
  }

  /// Typed input: leaving asks "Discard Changes?" first (iOS swipe is off).
  bool _dirty = false;
  bool get _hasInput => [
    _currentPasswordController,
    _newPasswordController,
    _confirmPasswordController,
  ].any((c) => c.text.isNotEmpty);

  Future<void> _onPopBlocked(bool busy) async {
    if (busy) return;
    if (await showDiscardChangesDialogWidget(context) && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    _cubit.close();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _updatePassword() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    _cubit.submit(
      currentPassword: _currentPasswordController.text,
      password: _newPasswordController.text,
      passwordConfirmation: _confirmPasswordController.text,
    );
  }

  void _onState(BuildContext context, ChangePasswordState state) {
    if (state.done) {
      final toast = TravibeToast.of(context);
      Navigator.of(context).pop();
      toast.present(TravibeToastData.success(context.l10n.passwordUpdated2));
    } else if (state.error case final message?) {
      TravibeToast.show(context, TravibeToastData.error(message));
    }
  }

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<ChangePasswordCubit, ChangePasswordState>(
        bloc: _cubit,
        listener: _onState,
        builder: (context, state) => _buildBody(state),
      );

  Widget _buildBody(ChangePasswordState state) {
    final busy = state.submitting || state.done;
    return PopScope(
      canPop: !busy && !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onPopBlocked(busy);
      },
      child: Scaffold(
        backgroundColor: DarkColors.backgroundColor,
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.symmetric(
                      horizontal: AppSizes.formSidePadding,
                    ),
                    children: [
                      SizedBox(height: AppSizes.h8),
                      _buildTopBar(),
                      SizedBox(height: AppSizes.h24),
                      _passwordField(
                        title: context.l10n.currentPasswordFieldTitle,
                        controller: _currentPasswordController,
                        hint: context.l10n.enterCurrentPassword2,
                        serverError: state.fieldErrors[PasswordField.current],
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return context.l10n.enterCurrentPassword3;
                          }
                          return null;
                        },
                      ),
                      SizedBox(height: AppSizes.h24),
                      _passwordField(
                        title: context.l10n.newPassword,
                        controller: _newPasswordController,
                        hint: context.l10n.enterNewPassword2,
                        serverError: state.fieldErrors[PasswordField.password],
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return context.l10n.enterNewPassword;
                          }
                          if (value.length < 8) {
                            return context.l10n.passwordMustAtLeast8Characters2;
                          }
                          return null;
                        },
                      ),
                      SizedBox(height: AppSizes.h24),
                      _passwordField(
                        title: context.l10n.confirmNewPassword,
                        controller: _confirmPasswordController,
                        hint: context.l10n.renterNewPassword,
                        serverError:
                            state.fieldErrors[PasswordField.confirmation],
                        validator: (value) {
                          if (value != _newPasswordController.text) {
                            return context.l10n.passwordsDoNotMatch;
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSizes.pw20,
                    AppSizes.ph12,
                    AppSizes.pw20,
                    AppSizes.ph20,
                  ),
                  child: _buildUpdateButton(state.submitting || state.done),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return SizedBox(
      height: AppSizes.h40,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Text(
            context.l10n.changePassword,
            style: TextStyle(
              color: Colors.white,
              fontSize: AppSizes.sp17,
              fontWeight: FontWeight.w700,
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: BackButtonWidget(
              onTap: () => Navigator.of(context).maybePop(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _passwordField({
    required String title,
    required TextEditingController controller,
    required String hint,
    String? serverError,
    String? Function(String?)? validator,
  }) {
    return CustomTextField(
      title: title,
      hintText: hint,
      controller: controller,
      validator: validator,
      errorText: serverError,
      passwordVisibilityToggle: true,
      prefixIcon: SvgPicture.asset(
        'assets/images/auth/lock.svg',
        width: AppSizes.authIconSize,
        height: AppSizes.authIconSize,
      ),
    );
  }

  Widget _buildUpdateButton(bool busy) {
    return SizedBox(
      width: double.infinity,
      height: AppSizes.h56,
      child: ElevatedButton(
        onPressed: busy ? null : _updatePassword,
        style: ElevatedButton.styleFrom(
          backgroundColor: DarkColors.primaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: ActionButtonStyle.shape,
        ),
        child: busy
            ? SizedBox(
                width: AppSizes.w22,
                height: AppSizes.h22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              )
            : Text(context.l10n.updatePassword, style: ActionButtonStyle.label),
      ),
    );
  }
}
