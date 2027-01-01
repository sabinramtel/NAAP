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
import 'shop/shopkeeper_registration_screen.dart';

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
        SnackBar(content: Text(AppStrings.verificationSent)),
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  void _goToLogin() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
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
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(24, 14, 24, 26),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: formKey,
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          IconButton(
                            onPressed: _goToLogin,
                            tooltip: 'Back to login',
                            style: IconButton.styleFrom(
                              backgroundColor: const Color(0xFFEAF3FF),
                              foregroundColor: AppColors.blue,
                            ),
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              size: 20,
                            ),
                          ),
                          const Spacer(),
                          const NaapLogo(size: 48),
                          const Spacer(),
                          const SizedBox(width: 44),
                        ],
                      ).authFadeSlide(),

                      const SizedBox(height: 18),

                      // Account Type Selector
                      Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAF3FF),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        padding: const EdgeInsets.all(4),
                        child: Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.05),
                                      blurRadius: 4,
                                    ),
                                  ],
                                ),
                                child: Text(
                                  'Customer Account',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.blue, fontSize: 13),
                                ),
                              ),
                            ),
                            Expanded(
                              child: InkWell(
                                onTap: () {
                                  Navigator.of(context).pushReplacement(
                                    MaterialPageRoute(builder: (_) => const ShopkeeperRegistrationScreen()),
                                  );
                                },
                                borderRadius: BorderRadius.circular(12),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  child: Text(
                                    'Register Shop / Seller',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textSecondary, fontSize: 13),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 22),

                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 17,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              Color(0xFFEAF3FF),
                              Color(0xFFF7FAFF),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: const Color(0xFFDCEAFF)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(15),
                              ),
                              child: Icon(
                                Icons.view_in_ar_rounded,
                                color: AppColors.blue,
                                size: 25,
                              ),
                            ),
                            const SizedBox(width: 13),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'MEET YOUR DIGITAL FIT',
                                    style: type.labelSmall?.copyWith(
                                      color: AppColors.blue,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Create your account and get started.',
                                    style: type.bodySmall?.copyWith(
                                      color: AppColors.textSecondary,
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ).authFadeSlide(delay: 80),

                      const SizedBox(height: 25),

                      Text(
                        AppStrings.createYourAccount,
                        textAlign: TextAlign.left,
                        style: type.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.7,
                          color: AppColors.textPrimary,
                        ),
                      ).authFadeSlide(delay: 140),

                      const SizedBox(height: 7),
                      Text(
                        AppStrings.measurementsPrivate,
                        textAlign: TextAlign.left,
                        style: type.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.5,
                        ),
                      ).authFadeSlide(delay: 200),

                      const SizedBox(height: 23),

                      SocialButton(
                        label: AppStrings.continueWithGoogle,
                        image: googleImage,
                        onPressed: _google,
                      ).authFadeSlide(delay: 270),

                      const SizedBox(height: 22),

                      Row(
                        children: [
                          Expanded(child: Divider(color: AppColors.border)),
                          Flexible(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  AppStrings.orWithEmail,
                                  style: type.bodySmall?.copyWith(
                                    color: AppColors.textSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Expanded(child: Divider(color: AppColors.border)),
                        ],
                      ).authFadeSlide(delay: 340),

                      const SizedBox(height: 22),

                      AppTextField(
                        controller: nameController,
                        label: AppStrings.fullName,
                        hint: 'Enter your full name',
                        icon: Icons.person_outline_rounded,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.name],
                        validator: Validators.name,
                      ).authFadeSlide(delay: 400),

                      const SizedBox(height: 17),

                      AppTextField(
                        controller: emailController,
                        label: AppStrings.email,
                        hint: 'you@example.com',
                        icon: Icons.mail_outline_rounded,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.email],
                        validator: Validators.email,
                        onChanged: (_) {
                          if (emailTaken) {
                            setState(() => emailTaken = false);
                          }
                        },
                      ).authFadeSlide(delay: 470),

                      if (emailTaken) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.error.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AppColors.error.withValues(alpha: 0.30),
                            ),
                          ),
                          child: Semantics(
                            liveRegion: true,
                            child: Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  AppStrings.emailTaken,
                                  style: type.bodySmall?.copyWith(
                                    color: AppColors.error,
                                  ),
                                ),
                                TextButton(
                                  onPressed: _goToLogin,
                                  child: Text(AppStrings.goToLogin),
                                ),
                              ],
                            ),
                          ),
                        ).authFadeSlide(),
                      ],

                      const SizedBox(height: 17),

                      AppTextField(
                        controller: passController,
                        label: AppStrings.password,
                        hint: 'Create a strong password',
                        icon: Icons.lock_outline_rounded,
                        isPassword: true,
                        helperText: AppStrings.passwordRule,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.newPassword],
                        onSubmitted: (_) => _createAccount(),
                        validator: Validators.password,
                      ).authFadeSlide(delay: 540),

                      const SizedBox(height: 25),

                      PrimaryButton(
                        label: AppStrings.createAccount,
                        loading: loading,
                        onPressed: _createAccount,
                      ).authButtonEntrance(delay: 620),

                      const SizedBox(height: 19),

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
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ).authFadeSlide(delay: 690),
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
