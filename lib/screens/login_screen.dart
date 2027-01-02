import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_flow.dart';
import '../constants/app_colors.dart';
import '../constants/app_images.dart';
import '../constants/app_strings.dart';
import '../services/auth_service.dart';
import '../services/shop_store.dart';
import '../utils/auth_animations.dart';
import '../utils/validators.dart';
import '../widgets/app_text_field.dart';
import '../widgets/naap_logo.dart';
import '../widgets/primary_button.dart';
import '../widgets/social_button.dart';
import 'forgot_password_screen.dart';
import 'shop/seller_dashboard_screen.dart';
import 'shop/shopkeeper_registration_screen.dart';
import 'sign_up_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final formKey = GlobalKey<FormState>();
  final emailController = TextEditingController();
  final passController = TextEditingController();

  bool isSeller = false;
  bool loading = false;
  bool rememberMe = false;
  bool rememberMeLoaded = false;
  String? error;

  @override
  void initState() {
    super.initState();
    _loadRememberMePreference();
  }

  Future<void> _loadRememberMePreference() async {
    final prefs = await SharedPreferences.getInstance();
    final savedPreference = prefs.getBool('remember_me') ?? true;

    if (!mounted) return;

    setState(() {
      rememberMe = savedPreference;
      rememberMeLoaded = true;
    });
  }

  Future<void> _saveRememberMePreference() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('remember_me', rememberMe);
  }

  Future<void> _logIn() async {
    setState(() => error = null);

    if (!formKey.currentState!.validate()) return;

    setState(() => loading = true);

    try {
      final user = await AuthService.instance.logIn(
        email: emailController.text,
        password: passController.text,
      );

      await _saveRememberMePreference();

      if (!mounted) return;

      if (isSeller) {
        // Seller Portal login: ensure shop profile exists in Firestore shops/{uid}
        var shop = await ShopStore.instance.mine(fresh: true);
        if (shop == null) {
          final defaultShopName = user.name.isNotEmpty ? "${user.name}'s Shop" : "My Clothing Shop";
          await ShopStore.instance.register(
            name: defaultShopName,
            pan: "123456789",
            phone: "9800000000",
            address: "Kathmandu, Nepal",
          );
        }
        if (!mounted) return;
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const SellerDashboardScreen()),
          (route) => false,
        );
      } else {
        // Customer Portal login: open customer experience
        final next = await AppFlow.screenAfterLogin(user);
        if (!mounted) return;
        AppFlow.goAndClear(context, next);
      }
    } on AuthException catch (e) {
      if (mounted) {
        setState(() {
          error = isSeller
              ? 'No seller account found with this email, or incorrect password. Please register your shop.'
              : e.message;
        });
      }
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  Future<void> _google() async {
    if (isSeller) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in with email and password for seller accounts.')),
      );
      return;
    }
    try {
      final user = await AuthService.instance.signInWithGoogle();

      await _saveRememberMePreference();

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

  void _goToSignUp() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => isSeller ? const ShopkeeperRegistrationScreen() : const SignUpScreen(),
      ),
    );
  }

  void _goToForgotPassword() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const ForgotPasswordScreen(),
      ),
    );
  }

  @override
  void dispose() {
    emailController.dispose();
    passController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final type = theme.textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            keyboardDismissBehavior:
            ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.symmetric(
              horizontal: 26,
              vertical: 28,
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
                      // NAAP logo animation
                      const Center(
                        child: NaapLogo(size: 66),
                      ).authLogoEntrance(),

                      const SizedBox(height: 22),

                      // Account Type Selector (Customer vs Seller in-place switch)
                      Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAF3FF),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        padding: const EdgeInsets.all(4),
                        child: Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: () {
                                  setState(() {
                                    isSeller = false;
                                    emailController.clear();
                                    passController.clear();
                                    error = null;
                                  });
                                },
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  decoration: BoxDecoration(
                                    color: !isSeller ? Colors.white : Colors.transparent,
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: !isSeller
                                        ? [
                                            BoxShadow(
                                              color: Colors.black.withValues(alpha: 0.05),
                                              blurRadius: 4,
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: Text(
                                    'Customer',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: !isSeller ? AppColors.blue : AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: InkWell(
                                onTap: () {
                                  setState(() {
                                    isSeller = true;
                                    emailController.clear();
                                    passController.clear();
                                    error = null;
                                  });
                                },
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  decoration: BoxDecoration(
                                    color: isSeller ? Colors.white : Colors.transparent,
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: isSeller
                                        ? [
                                            BoxShadow(
                                              color: Colors.black.withValues(alpha: 0.05),
                                              blurRadius: 4,
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: Text(
                                    'Seller / Shop',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: isSeller ? AppColors.blue : AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 26),

                      // Heading
                      Text(
                        isSeller ? 'Seller Portal Login' : AppStrings.welcomeBack,
                        textAlign: TextAlign.center,
                        style: type.headlineLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.8,
                          color: AppColors.textPrimary,
                        ),
                      ).authFadeSlide(delay: 100),

                      const SizedBox(height: 9),

                      // Subtitle
                      Text(
                        isSeller ? 'Manage your clothing shop, products & orders on NAAP.' : AppStrings.logInToSee,
                        textAlign: TextAlign.center,
                        style: type.bodyLarge?.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.5,
                        ),
                      ).authFadeSlide(delay: 180),

                      const SizedBox(height: 38),

                      // Email field
                      AppTextField(
                        controller: emailController,
                        label: AppStrings.email,
                        hint: isSeller ? 'Enter your seller email' : 'Enter your email address',
                        icon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [
                          AutofillHints.email,
                        ],
                        validator: Validators.email,
                      ).authFadeSlide(delay: 260),

                      const SizedBox(height: 20),

                      // Password field
                      AppTextField(
                        controller: passController,
                        label: AppStrings.password,
                        hint: 'Enter your password',
                        icon: Icons.lock_outline_rounded,
                        isPassword: true,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [
                          AutofillHints.password,
                        ],
                        onSubmitted: (_) => _logIn(),
                        validator: (v) => Validators.notEmpty(
                          v,
                          AppStrings.enterPassword,
                        ),
                      ).authFadeSlide(delay: 340),

                      // Authentication error
                      if (error != null) ...[
                        const SizedBox(height: 14),

                        Container(
                          padding: const EdgeInsets.all(13),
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
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      Icons.error_outline_rounded,
                                      color: AppColors.error,
                                      size: 19,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        error!,
                                        style: type.bodySmall?.copyWith(
                                          color: AppColors.error,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (isSeller) ...[
                                  const SizedBox(height: 10),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton.icon(
                                      onPressed: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => const ShopkeeperRegistrationScreen(),
                                          ),
                                        );
                                      },
                                      icon: const Icon(Icons.storefront, size: 16),
                                      label: const Text('Register Shop Now'),
                                      style: TextButton.styleFrom(
                                        foregroundColor: AppColors.blue,
                                        padding: EdgeInsets.zero,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ).authFadeSlide(),
                      ],

                      const SizedBox(height: 12),

                      // Remember me and Forgot password
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: !rememberMeLoaded || loading
                                ? null
                                : () {
                              setState(() {
                                rememberMe = !rememberMe;
                              });
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 4,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Checkbox(
                                    value: rememberMe,
                                    onChanged:
                                    !rememberMeLoaded || loading
                                        ? null
                                        : (value) {
                                      setState(() {
                                        rememberMe =
                                            value ?? false;
                                      });
                                    },
                                    activeColor: AppColors.blue,
                                    checkColor: Colors.white,
                                    visualDensity:
                                    VisualDensity.compact,
                                    materialTapTargetSize:
                                    MaterialTapTargetSize
                                        .shrinkWrap,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    'Remember me',
                                    style: type.bodySmall?.copyWith(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: _goToForgotPassword,
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.blue,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 8,
                              ),
                            ),
                            child: Text(
                              AppStrings.forgotPassword,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ).authFadeSlide(delay: 420),

                      const SizedBox(height: 16),

                      // Login button
                      PrimaryButton(
                        label: isSeller ? 'Seller Log In' : AppStrings.logIn,
                        loading: loading,
                        onPressed: _logIn,
                      ).authButtonEntrance(delay: 500),

                      if (!isSeller) ...[
                        const SizedBox(height: 24),

                        // Divider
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
                                  horizontal: 10,
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    'OR CONTINUE WITH',
                                    style: type.labelSmall?.copyWith(
                                      color: AppColors.textSecondary,
                                      letterSpacing: 1,
                                      fontWeight: FontWeight.w600,
                                    ),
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
                        ).authFadeSlide(delay: 560),

                        const SizedBox(height: 24),

                        // Google sign-in
                        SocialButton(
                          label: AppStrings.continueWithGoogle,
                          image: googleImage,
                          onPressed: _google,
                        ).authFadeSlide(delay: 620),
                      ],

                      const SizedBox(height: 30),

                      // Registration navigation
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 4,
                        children: [
                          Text(
                            isSeller ? 'New shop owner?' : 'New to NAAP?',
                            style: type.bodyMedium?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          TextButton(
                            onPressed: _goToSignUp,
                            child: Text(
                              isSeller ? 'Register Shop' : 'Create account',
                              style: TextStyle(
                                color: AppColors.blue,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ).authFadeSlide(delay: 700),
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
