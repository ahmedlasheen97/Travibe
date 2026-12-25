import 'package:travibe/core/widgets/travibe_toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/svg.dart';
import 'package:travibe/core/constants/app_sizes.dart';
import 'package:travibe/core/theme/app_styles.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/features/auth/widgets/auth_heading.dart';
import 'package:travibe/features/auth/widgets/auth_page.dart';
import 'package:travibe/core/constants/feature_flags.dart';
import 'package:travibe/core/widgets/custom_button.dart';
import 'package:travibe/core/widgets/custom_text_field.dart';
import 'package:travibe/features/auth/cubit/auth_cubit.dart';
import 'package:travibe/features/auth/data/auth_repo.dart';
import 'package:travibe/features/auth/screens/forgetpass/forget_password_screen.dart';
import 'package:travibe/features/auth/screens/sign_up_screen.dart';
import 'package:travibe/features/auth/screens/auth_navigation.dart';
import 'package:travibe/core/routing/app_routes.dart';
import 'package:travibe/features/auth/widgets/custom_or_login_widget.dart';
import 'package:travibe/features/auth/widgets/social_login_button.dart';
import 'package:travibe/root.dart';
import 'package:travibe/features/auth/screens/otp_verification_screen.dart';
import 'package:travibe/l10n/l10n.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key, this.initialEmail = '', this.authRepo});
  final AuthRepo? authRepo;
  final String initialEmail;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<AuthCubit>(
      // Returning to Login with a different email must refill the form.
      key: ValueKey(initialEmail),
      create: (context) =>
          AuthCubit(repo: authRepo)..emailController.text = initialEmail,
      child: Builder(
        builder: (context) {
          final cubit = context.read<AuthCubit>();

          return BlocListener<AuthCubit, AuthState>(
            listener: (context, state) {
              if (state is AuthSuccess) {
                if (state.response?.emailVerificationRequired == true) {
                  // Pushed so back returns to Login with the email.
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (context) => OtpVerificationScreen(
                        email: state.response!.user.email,
                      ),
                    ),
                  );
                } else {
                  AuthNavigation.resetTo(
                    context,
                    (_) => Root(),
                    name: AppRoutes.root,
                  );
                }
              } else if (state is AuthFailure) {
                TravibeToast.show(
                  context,
                  TravibeToastData.error(state.errorMessage),
                );
              }
            },
            child: AuthPage(
              barTitle: context.l10n.loginTitle,
              showBack: false,
              child: Form(
                key: cubit.formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AuthHeading(context.l10n.heyWelcomeBack),
                    SizedBox(height: AppSizes.authTitleGap),
                    CustomTextField(
                      controller: cubit.emailController,
                      validator: cubit.validateEmail,
                      title: context.l10n.email,
                      prefixIcon: SvgPicture.asset(
                        'assets/images/auth/sms.svg',
                        width: AppSizes.authIconSize,
                        height: AppSizes.authIconSize,
                      ),
                      hintText: context.l10n.enterYourEmailHint,
                    ),
                    SizedBox(height: AppSizes.authFieldGap),
                    CustomTextField(
                      controller: cubit.passwordController,
                      validator: cubit.validatePassword,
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
                    SizedBox(height: AppSizes.authHelperGap),
                    InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ForgotPasswordScreen(),
                          ),
                        );
                      },
                      child: Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: Text(
                          context.l10n.forgotPassword,
                          style: TextStyle(
                            color: DarkColors.primaryColor,
                            fontSize: AppSizes.authBodyFont,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: AppSizes.authActionGap),
                    BlocBuilder<AuthCubit, AuthState>(
                      builder: (context, state) {
                        final isLoading = state is AuthLoading;

                        return CustomButton(
                          title: isLoading
                              ? context.l10n.loggingIn
                              : context.l10n.loginTitle,
                          onPressed: isLoading
                              ? null
                              : () {
                                  if (cubit.formKey.currentState!.validate()) {
                                    cubit.login(
                                      cubit.emailController.text.trim(),
                                      cubit.passwordController.text,
                                    );
                                  }
                                },
                        );
                      },
                    ),
                    if (kEnableSocialAuthentication) ...[
                      SizedBox(height: AppSizes.authActionGap),
                      CustomOrLoginWidget(),
                      SizedBox(height: AppSizes.authSocialDividerGap),
                      Row(
                        children: [
                          BlocBuilder<AuthCubit, AuthState>(
                            builder: (context, state) => SocialLoginButton(
                              title: context.l10n.google,
                              iconPath: 'assets/images/auth/google.svg',
                              onPressed: state is AuthLoading
                                  ? null
                                  : cubit.loginWithGoogle,
                            ),
                          ),
                          SizedBox(width: AppSizes.authSocialButtonGap),
                          SocialLoginButton(
                            title: context.l10n.apple,
                            iconPath: 'assets/images/auth/apple.svg',
                            onPressed: () {},
                          ),
                        ],
                      ),
                    ],
                    SizedBox(height: AppSizes.authActionGap),
                    Center(
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            context.l10n.dontHaveAccount,
                            style: AppStyles.grey16MediumStyle.copyWith(
                              fontSize: AppSizes.authBodyFont,
                            ),
                          ),
                          TextButton(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder: (context) => const SignUpScreen(),
                              ),
                            ),
                            child: Text(
                              context.l10n.signUp,
                              style: AppStyles.orange16MediumStyle.copyWith(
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
        },
      ),
    );
  }
}
