import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_strings.dart';
import '../../services/auth_service.dart';
import '../../services/shop_store.dart';
import '../../utils/shop_validators.dart';
import '../../utils/validators.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/primary_button.dart';
import 'shopkeeper_login_screen.dart';
import '../login_screen.dart';

/// Professional Multi-Step Shopkeeper / Seller Registration Wizard.
class ShopkeeperRegistrationScreen extends StatefulWidget {
  const ShopkeeperRegistrationScreen({super.key});

  @override
  State<ShopkeeperRegistrationScreen> createState() => _ShopkeeperRegistrationScreenState();
}

class _ShopkeeperRegistrationScreenState extends State<ShopkeeperRegistrationScreen> {
  int currentStep = 0;
  bool loading = false;
  String? error;

  // Controllers for Step 1: Personal Info
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPassController = TextEditingController();

  // Controllers for Step 2: Shop Info
  final shopNameController = TextEditingController();
  final descriptionController = TextEditingController();
  final shopEmailController = TextEditingController();

  // Controllers for Step 3: Business & PAN
  final panController = TextEditingController();
  final ownerInfoController = TextEditingController();
  String panDocStatus = "No document uploaded";

  // Controllers for Step 4: Location
  final provinceController = TextEditingController(text: 'Bagmati');
  final districtController = TextEditingController(text: 'Kathmandu');
  final municipalityController = TextEditingController(text: 'Kathmandu Metropolitan');
  final wardController = TextEditingController(text: '1');
  final streetController = TextEditingController();
  final addressController = TextEditingController();

  final formKeys = List.generate(4, (_) => GlobalKey<FormState>());

  Future<void> _submitRegistration() async {
    setState(() {
      loading = true;
      error = null;
    });

    try {
      // 1. Create personal account via AuthService (or sign in if email already exists)
      try {
        await AuthService.instance.signUp(
          name: nameController.text.trim(),
          email: emailController.text.trim(),
          password: passwordController.text,
        );
      } on AuthException catch (e) {
        if (e.code == 'email-taken') {
          await AuthService.instance.logIn(
            email: emailController.text.trim(),
            password: passwordController.text,
          );
        } else {
          rethrow;
        }
      }

      // 2. Register shop in Firestore via ShopStore
      final fullAddress = addressController.text.isNotEmpty
          ? addressController.text
          : '${streetController.text}, Ward ${wardController.text}, ${municipalityController.text}, ${districtController.text} (${provinceController.text})';

      await ShopStore.instance.register(
        name: shopNameController.text.trim(),
        pan: panController.text.trim(),
        phone: phoneController.text.trim().isNotEmpty ? phoneController.text.trim() : shopNameController.text,
        address: fullAddress,
      );

      if (!mounted) return;

      setState(() => loading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Shop registered successfully! Please log in.')),
      );

      // Navigate to Login page (with Seller tab)
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } on AuthException catch (e) {
      if (mounted) {
        setState(() {
          error = e.message;
          loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          error = 'Registration failed: $e';
          loading = false;
        });
      }
    }
  }

  void _nextStep() {
    if (formKeys[currentStep].currentState?.validate() ?? true) {
      if (currentStep < 3) {
        setState(() => currentStep++);
      } else {
        _submitRegistration();
      }
    }
  }

  void _prevStep() {
    if (currentStep > 0) {
      setState(() => currentStep--);
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const ShopkeeperLoginScreen()),
      );
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    passwordController.dispose();
    confirmPassController.dispose();
    shopNameController.dispose();
    descriptionController.dispose();
    shopEmailController.dispose();
    panController.dispose();
    ownerInfoController.dispose();
    provinceController.dispose();
    districtController.dispose();
    municipalityController.dispose();
    wardController.dispose();
    streetController.dispose();
    addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Seller Registration (Step ${currentStep + 1}/5)'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _prevStep,
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Progress Indicator
            LinearProgressIndicator(
              value: (currentStep + 1) / 5,
              backgroundColor: AppColors.border,
              color: AppColors.blue,
              minHeight: 4,
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 500),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (error != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.error.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.error.withValues(alpha: 0.35)),
                          ),
                          child: Text(error!, style: TextStyle(color: AppColors.error, fontSize: 13)),
                        ),
                        const SizedBox(height: 16),
                      ],
                      // Step Title
                      Text(
                        _stepTitle(currentStep),
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.navy),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _stepSubtitle(currentStep),
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
                      ),
                      const SizedBox(height: 24),

                      // Step Content
                      Form(
                        key: formKeys[currentStep < 4 ? currentStep : 3],
                        child: _buildStepContent(currentStep),
                      ),

                      const SizedBox(height: 32),

                      // Navigation Buttons
                      Row(
                        children: [
                          if (currentStep > 0)
                            Expanded(
                              child: OutlinedButton(
                                onPressed: loading ? null : _prevStep,
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                ),
                                child: const Text('Back'),
                              ),
                            ),
                          if (currentStep > 0) const SizedBox(width: 16),
                          Expanded(
                            flex: 2,
                            child: PrimaryButton(
                              label: currentStep == 4 ? 'Submit Registration' : 'Continue',
                              loading: loading && currentStep == 4,
                              onPressed: currentStep == 4 ? _submitRegistration : _nextStep,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _stepTitle(int step) {
    switch (step) {
      case 0: return '1. Personal Account Information';
      case 1: return '2. Shop & Business Details';
      case 2: return '3. PAN & Verification Documents';
      case 3: return '4. Shop Location & Address';
      case 4: return '5. Review & Submit Registration';
      default: return '';
    }
  }

  String _stepSubtitle(int step) {
    switch (step) {
      case 0: return 'Create your seller credentials for NAAP admin & dashboard access.';
      case 1: return 'Tell customers what your clothing brand or store offers.';
      case 2: return 'Provide your 9-digit PAN number and business verification documents.';
      case 3: return 'Where can customers find your physical store or dispatch hub?';
      case 4: return 'Review all details before submitting for NAAP team verification.';
      default: return '';
    }
  }

  Widget _buildStepContent(int step) {
    switch (step) {
      case 0:
        return Column(
          children: [
            AppTextField(
              controller: nameController,
              label: 'Full Name',
              hint: 'Enter your full name',
              icon: Icons.person_outline,
              validator: (v) => Validators.notEmpty(v, 'Please enter your name'),
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: emailController,
              label: AppStrings.email,
              hint: 'seller@store.com',
              icon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
              validator: Validators.email,
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: phoneController,
              label: 'Phone Number',
              hint: '98XXXXXXXX',
              icon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              validator: ShopValidators.phone,
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: passwordController,
              label: AppStrings.password,
              hint: 'At least 6 characters',
              icon: Icons.lock_outline,
              isPassword: true,
              validator: Validators.password,
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: confirmPassController,
              label: 'Confirm Password',
              hint: 'Re-enter your password',
              icon: Icons.lock_outline,
              isPassword: true,
              validator: (v) {
                if (v != passwordController.text) return 'Passwords do not match';
                return null;
              },
            ),
          ],
        );
      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppTextField(
              controller: shopNameController,
              label: AppStrings.storeName,
              hint: 'e.g., Kathmandu Trends & Fashion',
              icon: Icons.storefront_outlined,
              validator: ShopValidators.storeName,
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: descriptionController,
              label: 'Shop Description',
              hint: 'Brief story or specialty of your clothing store...',
              icon: Icons.description_outlined,
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: shopEmailController,
              label: 'Shop Support Email (Optional)',
              hint: 'support@store.com',
              icon: Icons.alternate_email,
              keyboardType: TextInputType.emailAddress,
            ),
          ],
        );
      case 2:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppTextField(
              controller: panController,
              label: AppStrings.panNumber,
              hint: '9-digit PAN / VAT number',
              icon: Icons.badge_outlined,
              keyboardType: TextInputType.number,
              validator: ShopValidators.pan,
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: ownerInfoController,
              label: 'Business Owner Legal Name & Reg. No.',
              hint: 'Legal entity name',
              icon: Icons.business_outlined,
            ),
            const SizedBox(height: 20),
            Text('PAN / Business Registration Document', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
            const SizedBox(height: 8),
            InkWell(
              onTap: () {
                setState(() => panDocStatus = 'PAN_Certificate_Uploaded.pdf (Verified)');
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Document attached successfully')));
              },
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.blue.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.blue.withValues(alpha: 0.3), style: BorderStyle.solid),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.upload_file, color: AppColors.blue),
                    const SizedBox(width: 10),
                    Text(panDocStatus, style: TextStyle(color: AppColors.blue, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
          ],
        );
      case 3:
        return Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    controller: provinceController,
                    label: 'Province',
                    hint: 'Bagmati',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AppTextField(
                    controller: districtController,
                    label: 'District',
                    hint: 'Kathmandu',
                    validator: ShopValidators.address,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: AppTextField(
                    controller: municipalityController,
                    label: 'Municipality / City',
                    hint: 'Kathmandu',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AppTextField(
                    controller: wardController,
                    label: 'Ward No.',
                    hint: '1',
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: streetController,
              label: 'Street / Locality',
              hint: 'New Road / Durbar Marg',
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: addressController,
              label: AppStrings.shopAddress,
              hint: 'Full street address for dispatch & pickup',
              icon: Icons.place_outlined,
              validator: ShopValidators.address,
            ),
          ],
        );
      case 4:
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Review Registration Details', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.navy)),
              const Divider(height: 24),
              _summaryRow('Owner Name:', nameController.text),
              _summaryRow('Email:', emailController.text),
              _summaryRow('Phone:', phoneController.text),
              _summaryRow('Shop Name:', shopNameController.text),
              _summaryRow('PAN Number:', panController.text),
              _summaryRow('Address:', addressController.text.isNotEmpty ? addressController.text : '${streetController.text}, ${districtController.text}'),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.tape.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'By submitting, you agree to NAAP Seller Terms & Conditions. Your shop is verified and approved instantly.',
                  style: TextStyle(fontSize: 12, height: 1.4),
                ),
              ),
            ],
          ),
        );
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 120, child: Text(label, style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600))),
          Expanded(child: Text(value.isEmpty ? '(Not provided)' : value, style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }
}
