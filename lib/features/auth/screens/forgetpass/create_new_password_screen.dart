import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/core/widgets/travibe_toast.dart';
import 'package:travibe/core/constants/app_sizes.dart';
import 'package:flutter_svg/svg.dart';
import 'package:travibe/features/auth/widgets/auth_heading.dart';
import 'package:travibe/features/auth/widgets/auth_page.dart';
import 'package:flutter/material.dart';
import 'package:travibe/core/widgets/custom_text_field.dart';
import 'package:travibe/core/widgets/custom_button.dart';
import 'package:travibe/features/auth/data/auth_repo.dart';
import 'package:travibe/core/widgets/glass_confirm_dialog.dart';
import 'package:travibe/features/auth/screens/auth_navigation.dart';
import 'package:travibe/l10n/l10n.dart';

class CreateNewPasswordScreen extends StatefulWidget {
  final String email;
  final String token;

  const CreateNewPasswordScreen({
    super.key,
    required this.email,
    required this.token,
    this.authRepo,
  });
  final AuthRepo? authRepo;

  @override
  State<CreateNewPasswordScreen> createState() =>
      _CreateNewPasswordScreenState();
}

class _CreateNewPasswordScreenState extends State<CreateNewPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  late final AuthRepo _authRepo = widget.authRepo ?? AuthRepo();

  bool _isSubmitting = false;
  bool _isSuccess = false;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _resetPassword() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    try {
      await _authRepo.resetPassword(
        token: widget.token,
        email: widget.email,
        password: _passwordController.text,
        passwordConfirmation: _confirmPasswordController.text,
      );
      if (!mounted) return;
      setState(() => _isSuccess = true);
    } catch (e) {
      if (!mounted) return;
      TravibeToast.show(context, TravibeToastData.error(ApiError.messageOf(e)));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  bool _confirmOpen = false;

  void _toLogin() => AuthNavigation.toLogin(context, email: widget.email);

  /// The reset code is spent, so back never returns to OTP: before the new
  /// password is saved it asks to cancel the reset; afterwards it goes to Login.
  Future<void> _back() async {
    if (_isSuccess) return _toLogin();
    if (_confirmOpen) return;
    _confirmOpen = true;
    final cancel = await showGlassConfirmDialog(
      context,
      title: context.l10n.cancelPasswordReset,
      message: context.l10n.newPasswordWontSavedYoullReturn,
      confirmLabel: context.l10n.cancelReset,
      cancelLabel: context.l10n.commonContinue,
    );
    _confirmOpen = false;
    if (cancel && mounted) _toLogin();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: _isSuccess ? _buildSuccessView() : _buildFormView(),
    );
  }

  Widget _lockIcon() => SvgPicture.asset(
    'assets/images/auth/lock.svg',
    width: AppSizes.authIconSize,
    height: AppSizes.authIconSize,
  );

  Widget _buildFormView() {
    return AuthPage.recovery(
      onBack: _back,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AuthHeading.small(
              context.l10n.createNewPassword,
              subtitle: context.l10n.newPasswordMustDifferentFromPrevious,
            ),
            SizedBox(height: AppSizes.authTitleGap),
            CustomTextField(
              controller: _passwordController,
              title: context.l10n.newPassword,
              hintText: context.l10n.enterYourPasswordHint,
              prefixIcon: _lockIcon(),
              obscureText: true,
              passwordVisibilityToggle: true,
              onChanged: (_) => setState(() {}),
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
            SizedBox(height: AppSizes.authFieldGap),
            CustomTextField(
              controller: _confirmPasswordController,
              title: context.l10n.confirmPassword,
              hintText: context.l10n.reEnterPassword,
              prefixIcon: _lockIcon(),
              obscureText: true,
              passwordVisibilityToggle: true,
              onChanged: (_) => setState(() {}),
              validator: (value) {
                if (value != _passwordController.text) {
                  return context.l10n.passwordsDoNotMatch;
                }
                return null;
              },
            ),
            SizedBox(height: AppSizes.authHelperGap),
            _buildPasswordHint(),
            SizedBox(height: AppSizes.authActionGap),
            CustomButton(
              title: _isSubmitting
                  ? context.l10n.resetting
                  : context.l10n.resetPassword,
              onPressed: _isSubmitting ? null : _resetPassword,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPasswordHint() {
    final meetsLength = _passwordController.text.length >= 8;
    return Row(
      children: [
        Icon(
          meetsLength ? Icons.check_circle : Icons.info_outline,
          color: meetsLength ? Colors.greenAccent : Colors.white54,
          size: AppSizes.authHintIconSize,
        ),
        SizedBox(width: AppSizes.authHintIconGap),
        Expanded(
          child: Text(
            context.l10n.atLeast8Characters,
            style: TextStyle(
              color: meetsLength ? Colors.greenAccent : Colors.white54,
              fontSize: AppSizes.authHintFont,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSuccessView() {
    // Reset finished: no back button (Android back goes to Login).
    return AuthPage.recovery(
      showBack: false,
      child: Column(
        children: [
          Container(
            width: AppSizes.authSuccessRingSize,
            height: AppSizes.authSuccessRingSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.greenAccent.withValues(alpha: 0.4),
                width: AppSizes.authSuccessRingWidth,
              ),
            ),
            child: Center(
              child: Container(
                width: AppSizes.authSuccessDotSize,
                height: AppSizes.authSuccessDotSize,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.green,
                ),
                child: Icon(
                  Icons.check_rounded,
                  color: Colors.white,
                  size: AppSizes.authSuccessIconSize,
                ),
              ),
            ),
          ),
          SizedBox(height: AppSizes.authTitleGap),
          AuthHeading.small(
            context.l10n.passwordUpdated,
            subtitle: context.l10n.passwordHasBeenChangedSuccessfullyCan,
          ),
          SizedBox(height: AppSizes.authActionGap),
          CustomButton(title: context.l10n.logInNow, onPressed: _toLogin),
        ],
      ),
    );
  }
}
