import 'package:flutter/material.dart';

import '../app_flow.dart';
import '../constants/app_colors.dart';
import '../constants/app_images.dart';
import '../constants/app_spacing.dart';
import '../constants/app_strings.dart';
import '../services/auth_service.dart';
import '../utils/validators.dart';
import '../widgets/app_text_field.dart';
import '../widgets/primary_button.dart';
import '../widgets/social_button.dart';
import 'login_screen.dart';

/// US-001 (email sign-up) and US-002 (Google button).
/// US-060: theme type and spacing, Next and Done on the keyboard (Done
/// creates the account), and autofill hints for the name, email and a new
/// password.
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
      final next = await AppFlow.screenAfterLogin(user); // Sprint 2: setup starts with language
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppStrings.verificationSent)));
      AppFlow.goAndClear(context, next);
    } on AuthException catch (e) {
      if (!mounted) return;
      if (e.code == 'email-taken') {
        setState(() => emailTaken = true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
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

  void _goToLogin() {
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const LoginScreen()));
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
      appBar: AppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen, AppSpacing.xl),
          child: Form(
            key: formKey,
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(AppStrings.createYourAccount, style: type.headlineLarge),
                  AppSpacing.gapXs,
                  Text(AppStrings.measurementsPrivate, style: type.bodyLarge?.copyWith(color: AppColors.textSecondary)),
                  AppSpacing.gapXl,
                  SocialButton(label: AppStrings.continueWithGoogle, image: googleImage, onPressed: _google),
                  AppSpacing.gapLg,
                  Row(children: [
                    const Expanded(child: Divider()),
                    // Flexible, so big text wraps instead of pushing the lines off screen.
                    Flexible(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                        child: Text(AppStrings.orWithEmail,
                            textAlign: TextAlign.center,
                            style: type.bodyMedium?.copyWith(color: AppColors.textSecondary)),
                      ),
                    ),
                    const Expanded(child: Divider()),
                  ]),
                  AppSpacing.gapLg,
                  AppTextField(
                    controller: nameController,
                    label: AppStrings.fullName,
                    icon: Icons.person_outline,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.name],
                    validator: Validators.name,
                  ),
                  AppSpacing.gapMd,
                  AppTextField(
                    controller: emailController,
                    label: AppStrings.email,
                    icon: Icons.mail_outline,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.email],
                    validator: Validators.email,
                    onChanged: (_) {
                      if (emailTaken) setState(() => emailTaken = false);
                    },
                  ),
                  if (emailTaken)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.xxs, left: AppSpacing.xxs),
                      // Wraps under big text instead of overflowing.
                      child: Semantics(
                        liveRegion: true,
                        child: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(AppStrings.emailTaken, style: type.bodyMedium?.copyWith(color: AppColors.error)),
                            TextButton(onPressed: _goToLogin, child: Text(AppStrings.goToLogin)),
                          ],
                        ),
                      ),
                    ),
                  AppSpacing.gapMd,
                  AppTextField(
                    controller: passController,
                    label: AppStrings.password,
                    icon: Icons.lock_outline,
                    isPassword: true,
                    helperText: AppStrings.passwordRule,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.newPassword],
                    onSubmitted: (_) => _createAccount(),
                    validator: Validators.password,
                  ),
                  AppSpacing.gapXl,
                  PrimaryButton(label: AppStrings.createAccount, loading: loading, onPressed: _createAccount),
                  AppSpacing.gapXs,
                  Center(
                      child: TextButton(
                          onPressed: _goToLogin, child: Text(AppStrings.haveAccount, textAlign: TextAlign.center))),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
