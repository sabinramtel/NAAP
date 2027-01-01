import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_strings.dart';
import '../../models/shop.dart';
import '../../services/auth_service.dart';
import '../../services/shop_store.dart';
import '../../utils/validators.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/naap_logo.dart';
import '../../widgets/primary_button.dart';
import '../login_screen.dart';
import 'shopkeeper_registration_screen.dart';
import 'seller_dashboard_screen.dart';

/// Dedicated Seller Login Screen for NAAP Shopkeepers & Sellers.
class ShopkeeperLoginScreen extends StatefulWidget {
  const ShopkeeperLoginScreen({super.key});

  @override
  State<ShopkeeperLoginScreen> createState() => _ShopkeeperLoginScreenState();
}

class _ShopkeeperLoginScreenState extends State<ShopkeeperLoginScreen> {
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
      await AuthService.instance.logIn(
        email: emailController.text,
        password: passController.text,
      );

      // Check seller shop profile
      final shop = await ShopStore.instance.mine(fresh: true);

      if (!mounted) return;

      if (shop == null) {
        // Logged in as user but no seller shop registered yet
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const ShopkeeperRegistrationScreen()),
        );
        return;
      }

      if (shop.status == ShopStatus.pending || shop.status == ShopStatus.approved) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const SellerDashboardScreen()),
          (route) => false,
        );
        return;
      }

      if (shop.status == ShopStatus.rejected) {
        setState(() {
          error = 'Your shop registration was rejected. Please contact support or re-register.';
        });
        setState(() => loading = false);
        return;
      }

      // Approved seller -> Seller Dashboard
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const SellerDashboardScreen()),
        (route) => false,
      );
    } on AuthException catch (e) {
      if (mounted) {
        setState(() => error = e.message);
      }
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  void _goToSignUp() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const ShopkeeperRegistrationScreen()),
    );
  }

  void _goToCustomerLogin() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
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
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: _goToCustomerLogin,
          tooltip: 'Back to Customer Login',
        ),
        title: Text(
          'Seller Portal',
          style: TextStyle(color: AppColors.navy, fontWeight: FontWeight.w700, fontSize: 18),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: NaapLogo(size: 60)),
                    const SizedBox(height: 24),
                    Text(
                      'Shopkeeper Login',
                      textAlign: TextAlign.center,
                      style: type.headlineLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Manage your clothing shop, products, inventory & orders on NAAP.',
                      textAlign: TextAlign.center,
                      style: type.bodyLarge?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Account type indicator banner
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.blue.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.blue.withValues(alpha: 0.2)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.storefront_outlined, color: AppColors.blue, size: 22),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Signing in as Seller / Shopkeeper',
                              style: TextStyle(color: AppColors.blue, fontWeight: FontWeight.w600, fontSize: 13),
                            ),
                          ),
                          TextButton(
                            onPressed: _goToCustomerLogin,
                            style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(50, 30)),
                            child: const Text('Customer?', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    AppTextField(
                      controller: emailController,
                      label: AppStrings.email,
                      hint: 'Enter your seller email',
                      icon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      validator: Validators.email,
                    ),
                    const SizedBox(height: 18),
                    AppTextField(
                      controller: passController,
                      label: AppStrings.password,
                      hint: 'Enter your password',
                      icon: Icons.lock_outline_rounded,
                      isPassword: true,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _logIn(),
                      validator: (v) => Validators.notEmpty(v, AppStrings.enterPassword),
                    ),

                    if (error != null) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.error.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.error.withValues(alpha: 0.35)),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.error_outline_rounded, color: AppColors.error, size: 18),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(error!, style: type.bodySmall?.copyWith(color: AppColors.error)),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 28),
                    PrimaryButton(
                      label: 'Seller Log In',
                      loading: loading,
                      onPressed: _logIn,
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('New shop owner?', style: type.bodyMedium?.copyWith(color: AppColors.textSecondary)),
                        TextButton(
                          onPressed: _goToSignUp,
                          child: Text(
                            'Register Shop',
                            style: TextStyle(color: AppColors.blue, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
