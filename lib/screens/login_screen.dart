import 'package:flutter/material.dart';

import '../app_flow.dart';
import '../constants/app_colors.dart';
import '../constants/app_images.dart';
import '../constants/app_spacing.dart';
import '../constants/app_strings.dart';
import '../services/auth_service.dart';
import '../utils/validators.dart';
import '../widgets/app_text_field.dart';
import '../widgets/naap_logo.dart';
import '../widgets/primary_button.dart';
import '../widgets/social_button.dart';
import 'forgot_password_screen.dart';
import 'sign_up_screen.dart';

/// US-003: log in with email and password. Wrong details show one general message,
/// and 5 wrong tries in a row pause logins for 5 minutes (see LoginGuard).
/// US-060: theme type and spacing, Next and Done on the keyboard (Done logs
/// in), autofill for saved passwords, and the error read out at once.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final formKey = GlobalKey<FormState>();
  final emailController = TextEditingController();
  final passController = TextEditingController();
  bool loading = false;
  String? error;

  Future<void> _logIn() async {
    setState(() => error = null);
    if (!formKey.currentState!.validate()) return;
    setState(() => loading = true);
    try {
      final user = await AuthService.instance.logIn(
        email: emailController.text,
        password: passController.text,
      );
      final next = await AppFlow.screenAfterLogin(user);
      if (!mounted) return;
      AppFlow.goAndClear(context, next);
    } on AuthException catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => loading = false);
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
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  void dispose() {
    emailController.dispose();
    passController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xxl, AppSpacing.screen, AppSpacing.xl),
          child: Form(
            key: formKey,
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: NaapLogo(size: 64)),
                  AppSpacing.gapLg,
                  Text(AppStrings.welcomeBack, textAlign: TextAlign.center, style: type.headlineLarge),
                  AppSpacing.gapXs,
                  Text(AppStrings.logInToSee,
                      textAlign: TextAlign.center, style: type.bodyLarge?.copyWith(color: AppColors.textSecondary)),
                  AppSpacing.gapXxl,
                  AppTextField(
                    controller: emailController,
                    label: AppStrings.email,
                    icon: Icons.mail_outline,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.email],
                    validator: Validators.email,
                  ),
                  AppSpacing.gapMd,
                  AppTextField(
                    controller: passController,
                    label: AppStrings.password,
                    icon: Icons.lock_outline,
                    isPassword: true,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                    onSubmitted: (_) => _logIn(),
                    validator: (v) => Validators.notEmpty(v, AppStrings.enterPassword),
                  ),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.xs, left: AppSpacing.xxs),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(error!, style: type.bodyMedium?.copyWith(color: AppColors.error)),
                      ),
                    ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () =>
                          Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ForgotPasswordScreen())),
                      child: Text(AppStrings.forgotPassword),
                    ),
                  ),
                  AppSpacing.gapXs,
                  PrimaryButton(label: AppStrings.logIn, loading: loading, onPressed: _logIn),
                  AppSpacing.gapMd,
                  SocialButton(label: AppStrings.continueWithGoogle, image: googleImage, onPressed: _google),
                  AppSpacing.gapXs,
                  TextButton(
                    onPressed: () =>
                        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const SignUpScreen())),
                    child: Text(AppStrings.noAccount, textAlign: TextAlign.center),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
