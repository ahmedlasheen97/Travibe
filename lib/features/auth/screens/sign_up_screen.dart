import 'package:travibe/core/widgets/travibe_toast.dart';
import 'package:flutter/material.dart';
import 'package:travibe/core/datasource/remotedata/api_error.dart';
import 'package:travibe/core/routing/app_routes.dart';
import 'package:travibe/features/auth/widgets/auth_heading.dart';
import 'package:travibe/features/auth/widgets/auth_page.dart';
import 'package:travibe/core/constants/feature_flags.dart';
import 'package:travibe/features/auth/data/registration_error.dart';
import 'package:travibe/features/auth/widgets/email_exists_dialog.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:travibe/features/auth/cubit/auth_cubit.dart';
import 'package:flutter_svg/svg.dart';
import 'package:travibe/core/constants/app_sizes.dart';
import 'package:travibe/core/datasource/localdata/preferences_manager.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/core/widgets/custom_button.dart';
import 'package:travibe/core/widgets/custom_text_field.dart';
import 'package:travibe/features/auth/data/auth_repo.dart';
import 'package:travibe/features/auth/screens/auth_navigation.dart';
import 'package:travibe/features/auth/screens/otp_verification_screen.dart';
import 'package:travibe/features/auth/widgets/custom_or_login_widget.dart';
import 'package:travibe/features/auth/widgets/social_login_button.dart';
import 'package:travibe/features/auth/widgets/terms_privacy_checkbox.dart';
import 'package:travibe/root.dart';
import 'package:travibe/l10n/l10n.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key, this.authRepo, this.initialEmail = ''});
  final AuthRepo? authRepo;

  /// Prefilled when returning from the OTP step.
  final String initialEmail;

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  TextEditingController nameController = TextEditingController();
  late final TextEditingController emailController = TextEditingController(
    text: widget.initialEmail,
  );
  TextEditingController passwordController = TextEditingController();
  TextEditingController confirmPasswordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  late final AuthRepo authRepo = widget.authRepo ?? AuthRepo();
  final _emailFocus = FocusNode();
  bool _emailDialogOpen = false;
  bool _agreedToTerms = false;
  bool _registering = false;
  final _googleCubit = AuthCubit();

  @override
  void dispose() {
    _googleCubit.close();
    _emailFocus.dispose();
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (_registering || _emailDialogOpen || _googleCubit.state is AuthLoading) {
      return;
    }
    if (_formKey.currentState!.validate()) {
      // The button is disabled until consent; guard against stale taps.
      if (!_agreedToTerms) return;

      String email = emailController.text.trim();
      String password = passwordController.text.trim();
      String confirmPassword = confirmPasswordController.text.trim();

      setState(() => _registering = true);
      try {
        final authResponse = await authRepo.register(
          email: email,
          password: password,
          passwordConfirmation: confirmPassword,
          termsAccepted: _agreedToTerms,
          locale: PreferencesManager().getLanguage(),
        );

        if (!mounted) return;

        _continue(
          verificationRequired: authResponse.emailVerificationRequired,
          email: email,
        );
      } catch (e) {
        if (!mounted) return;
        if (e is ApiError && isDuplicateEmailError(e)) {
          await _emailExists();
        } else {
          TravibeToast.show(
            context,
            TravibeToastData.error(ApiError.messageOf(e)),
          );
        }
      } finally {
        if (mounted) setState(() => _registering = false);
      }
    }
  }

  Future<void> _emailExists() async {
    if (_emailDialogOpen) return;
    _emailDialogOpen = true;
    // Remove keyboard insets before presenting the compact, scrollable dialog.
    FocusScope.of(context).unfocus();
    try {
      final action = await showEmailExistsDialog(context);
      if (!mounted) return;
      if (action == EmailExistsAction.login) {
        // TODO(back-button-auth): if this email is still unverified, return
        // to OTP with "Resend code" instead (docs/AUTH_BACK_NAVIGATION.md).
        AuthNavigation.toLogin(context, email: emailController.text.trim());
      } else if (action == EmailExistsAction.anotherEmail) {
        _emailFocus.requestFocus();
        emailController.selection = TextSelection.collapsed(
          offset: emailController.text.length,
        );
      }
    } finally {
      _emailDialogOpen = false;
    }
  }

  /// OTP is pushed so back returns here with the form intact; a finished
  /// signup clears the auth stack.
  void _continue({required bool verificationRequired, required String email}) {
    if (verificationRequired) {
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (context) => OtpVerificationScreen(email: email),
        ),
      );
    } else {
      AuthNavigation.resetTo(context, (_) => Root(), name: AppRoutes.root);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    // Login normally sits beneath Signup; if not, back still leads to Login.
    canPop: ModalRoute.of(context)?.canPop ?? false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) AuthNavigation.toLogin(context);
    },
    child: _content(context),
  );

  Widget _content(BuildContext context) {
    // 1 on 390×844 and taller; tighter on short phones so Sign Up fits.
    final gap = AppSizes.compactScale(context);
    return BlocListener<AuthCubit, AuthState>(
      bloc: _googleCubit,
      listener: (context, state) {
        if (state is AuthSuccess) {
          final response = state.response!;
          _continue(
            verificationRequired: response.emailVerificationRequired,
            email: response.user.email,
          );
        } else if (state is AuthFailure) {
          TravibeToast.show(
            context,
            TravibeToastData.error(state.errorMessage),
          );
        }
      },
      child: AuthPage(
        barTitle: context.l10n.signUp,
        onBack: () => AuthNavigation.backToLogin(context),
        gapScale: gap,
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AuthHeading(context.l10n.createYourAccount),
              // CustomTextField(
              //   controller: nameController,
              //   validator: (value) {
              //     if (value == null || value.trim().isEmpty) {
              //       return 'Please enter your name';
              //     }

              //     return null;
              //   },
              //   title: 'Name',
              //   prefixIcon: SvgPicture.asset(
              //     'assets/images/auth/sms.svg',
              //     width: 24,
              //     height: 24,
              //   ),
              //   hintText: 'Enter your name',
              // ),
              SizedBox(height: AppSizes.authTitleGap * gap),
              CustomTextField(
                controller: emailController,
                focusNode: _emailFocus,
                validator: (value) {
                  final RegExp emailRegex = RegExp(
                    r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,}$',
                  );
                  if (value == null || value.trim().isEmpty) {
                    return context.l10n.enterEmail;
                  }

                  if (!emailRegex.hasMatch(value.trim())) {
                    return context.l10n.enterValidEmailAddress;
                  }

                  return null;
                },
                title: context.l10n.email,
                prefixIcon: SvgPicture.asset(
                  'assets/images/auth/sms.svg',
                  width: AppSizes.authIconSize,
                  height: AppSizes.authIconSize,
                ),
                hintText: context.l10n.enterYourEmailHint,
              ),
              SizedBox(height: AppSizes.authFieldGap * gap),
              CustomTextField(
                controller: passwordController,
                validator: (value) {
                  final RegExp passwordRegex = RegExp(
                    r'^(?=.*[A-Za-z])(?=.*\d).{8,}$',
                  );
                  if (value == null || value.isEmpty) {
                    return context.l10n.enterPassword2;
                  }

                  if (!passwordRegex.hasMatch(value)) {
                    return context.l10n.passwordMustAtLeast8Characters;
                  }

                  return null;
                },
                title: context.l10n.password,
                prefixIcon: SvgPicture.asset(
                  'assets/images/auth/lock.svg',
                  width: AppSizes.authIconSize,
                  height: AppSizes.authIconSize,
                ),
                hintText: context.l10n.enterYourPasswordHint,
                obscureText: true,
                passwordVisibilityToggle: true,
              ),
              SizedBox(height: AppSizes.authFieldGap * gap),
              CustomTextField(
                controller: confirmPasswordController,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return context.l10n.confirmPassword2;
                  }

                  if (value != passwordController.text) {
                    return context.l10n.passwordsDoNotMatch;
                  }

                  return null;
                },
                title: context.l10n.confirmPassword,
                prefixIcon: SvgPicture.asset(
                  'assets/images/auth/lock.svg',
                  width: AppSizes.authIconSize,
                  height: AppSizes.authIconSize,
                ),
                hintText: context.l10n.reEnterPassword,
                obscureText: true,
                passwordVisibilityToggle: true,
              ),
              SizedBox(height: AppSizes.authConsentGap * gap),
              TermsAndPrivacyCheckbox(
                onChanged: (value) {
                  setState(() {
                    _agreedToTerms = value;
                  });
                },
              ),
              SizedBox(height: AppSizes.authActionGap * gap),
              CustomButton(
                title: context.l10n.signUp,
                // Disabled until the age and Terms box is checked.
                onPressed: !_agreedToTerms || _registering || _emailDialogOpen
                    ? null
                    : _register,
              ),
              if (kEnableSocialAuthentication) ...[
                SizedBox(height: AppSizes.authActionGap * gap),
                CustomOrLoginWidget(),
                SizedBox(height: AppSizes.authSocialDividerGap),
                Row(
                  children: [
                    BlocBuilder<AuthCubit, AuthState>(
                      bloc: _googleCubit,
                      builder: (_, state) => SocialLoginButton(
                        title: context.l10n.google,
                        iconPath: 'assets/images/auth/google.svg',
                        onPressed: _registering || state is AuthLoading
                            ? null
                            : _googleCubit.loginWithGoogle,
                      ),
                    ),

                    SizedBox(width: AppSizes.authSocialButtonGap),

                    SocialLoginButton(
                      title: context.l10n.apple,
                      iconPath: 'assets/images/auth/apple.svg',
                      onPressed: () {
                        // Apple login
                      },
                    ),
                  ],
                ),
              ],
              SizedBox(height: AppSizes.authSignUpFooterGap * gap),
              Center(
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      context.l10n.alreadyHaveAccount,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: AppSizes.authBodyFont,
                      ),
                    ),
                    TextButton(
                      onPressed: () => AuthNavigation.backToLogin(context),
                      child: Text(
                        context.l10n.loginTitle,
                        style: TextStyle(
                          color: DarkColors.primaryColor,
                          fontSize: AppSizes.authBodyFont,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
