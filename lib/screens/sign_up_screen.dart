
import 'package:flutter/material.dart';

import '../app_flow.dart';
import '../constants/app_colors.dart';
import '../constants/app_images.dart';
import '../constants/app_strings.dart';
import '../services/auth_service.dart';
import '../utils/auth_animations.dart';
import '../utils/validators.dart';
import '../widgets/app_text_field.dart';
import '../widgets/naap_logo.dart';
import '../widgets/primary_button.dart';
import '../widgets/social_button.dart';
import 'login_screen.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final formKey = GlobalKey<FormState>();

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passController = TextEditingController();

  bool loading = false;
  bool emailTaken = false;

  Future<void> _createAccount() async {
    setState(() => emailTaken = false);

    if (!formKey.currentState!.validate()) return;

    setState(() => loading = true);

    try {
      final user = await AuthService.instance.signUp(
        name: nameController.text,
        email: emailController.text,
        password: passController.text,
      );

      final next = await AppFlow.screenAfterLogin(user);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.verificationSent),
        ),
      );

      AppFlow.goAndClear(context, next);
    } on AuthException catch (e) {
      if (!mounted) return;

      if (e.code == 'email-taken') {
        setState(() => emailTaken = true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  Future<void> _google() async {
    try {
      final user = await AuthService.instance.signInWithGoogle();

      final next = await AppFlow.screenAfterLogin(user);

      if (!mounted) return;

      AppFlow.goAndClear(context, next);
    } on AuthException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  void _goToLogin() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => const LoginScreen(),
      ),
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            keyboardDismissBehavior:
            ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.symmetric(
              horizontal: 26,
              vertical: 20,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 440,
              ),
              child: Form(
                key: formKey,
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [

                      // Header with back button and logo
                      Row(
                        children: [
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: IconButton(
                                onPressed: _goToLogin,
                                tooltip: 'Back to login',
                                icon: const Icon(
                                  Icons.arrow_back_ios_new_rounded,
                                  size: 19,
                                ),
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),

                          const NaapLogo(size: 54),

                          const Expanded(
                            child: SizedBox(),
                          ),
                        ],
                      ).authFadeSlide(),

                      const SizedBox(height: 26),

                      // Main heading
                      Text(
                        AppStrings.createYourAccount,
                        textAlign: TextAlign.center,
                        style: type.headlineLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.8,
                          color: AppColors.textPrimary,
                        ),
                      ).authFadeSlide(delay: 120),

                      const SizedBox(height: 10),

                      // Subtitle
                      Text(
                        AppStrings.measurementsPrivate,
                        textAlign: TextAlign.center,
                        style: type.bodyLarge?.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.5,
                        ),
                      ).authFadeSlide(delay: 200),

                      const SizedBox(height: 30),

                      // Google sign-up
                      SocialButton(
                        label: AppStrings.continueWithGoogle,
                        image: googleImage,
                        onPressed: _google,
                      ).authFadeSlide(delay: 300),

                      const SizedBox(height: 26),

                      // Email divider
                      Row(
                        children: [
                          Expanded(
                            child: Divider(
                              color: AppColors.border,
                            ),
                          ),
                          Flexible(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                              child: Text(
                                AppStrings.orWithEmail,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: type.bodySmall?.copyWith(
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Divider(
                              color: AppColors.border,
                            ),
                          ),
                        ],
                      ).authFadeSlide(delay: 400),

                      const SizedBox(height: 26),

                      // Full name
                      AppTextField(
                        controller: nameController,
                        label: AppStrings.fullName,
                        hint: 'Enter your full name',
                        icon: Icons.person_outline_rounded,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [
                          AutofillHints.name,
                        ],
                        validator: Validators.name,
                      ).authFadeSlide(delay: 480),

                      const SizedBox(height: 19),

                      // Email
                      AppTextField(
                        controller: emailController,
                        label: AppStrings.email,
                        hint: 'you@example.com',
                        icon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [
                          AutofillHints.email,
                        ],
                        validator: Validators.email,
                        onChanged: (_) {
                          if (emailTaken) {
                            setState(() => emailTaken = false);
                          }
                        },
                      ).authFadeSlide(delay: 560),

                      // Existing email error
                      if (emailTaken) ...[
                        const SizedBox(height: 10),

                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.error.withValues(
                              alpha: 0.08,
                            ),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.error.withValues(
                                alpha: 0.35,
                              ),
                            ),
                          ),
                          child: Semantics(
                            liveRegion: true,
                            child: Wrap(
                              crossAxisAlignment:
                              WrapCrossAlignment.center,
                              children: [
                                Text(
                                  AppStrings.emailTaken,
                                  style: type.bodySmall?.copyWith(
                                    color: AppColors.error,
                                  ),
                                ),
                                TextButton(
                                  onPressed: _goToLogin,
                                  child: Text(
                                    AppStrings.goToLogin,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ).authFadeSlide(),
                      ],

                      const SizedBox(height: 19),

                      // Password
                      AppTextField(
                        controller: passController,
                        label: AppStrings.password,
                        hint: 'Create a strong password',
                        icon: Icons.lock_outline_rounded,
                        isPassword: true,
                        helperText: AppStrings.passwordRule,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [
                          AutofillHints.newPassword,
                        ],
                        onSubmitted: (_) => _createAccount(),
                        validator: Validators.password,
                      ).authFadeSlide(delay: 640),

                      const SizedBox(height: 30),

                      // Create account button
                      PrimaryButton(
                        label: AppStrings.createAccount,
                        loading: loading,
                        onPressed: _createAccount,
                      ).authButtonEntrance(delay: 740),

                      const SizedBox(height: 22),

                      // Login navigation
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 4,
                        children: [
                          Text(
                            'Already have an account?',
                            style: type.bodyMedium?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          TextButton(
                            onPressed: _goToLogin,
                            child: Text(
                              'Log in',
                              style: TextStyle(
                                color: AppColors.blue,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ).authFadeSlide(delay: 820),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
