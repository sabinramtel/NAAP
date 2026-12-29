import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../models/order.dart';
import '../utils/checkout_math.dart';

/// What happened in the wallet (US-087).
enum WalletResult { paid, failed, cancelled }

/// US-087: a stand-in for the eSewa or Khalti payment page, clearly marked
/// as a demo. The real apps need a merchant account, so the prototype lets
/// the tester choose what happens: pay, a failed payment (AC3), or cancel.
/// No money moves and nothing is sent anywhere (AC4).
class DemoWalletScreen extends StatelessWidget {
  final PaymentMethod method;
  final int amountNpr;

  const DemoWalletScreen({super.key, required this.method, required this.amountNpr});

  @override
  Widget build(BuildContext context) {
    final name = AppStrings.paymentName(method.name);
    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.walletTitle(name))),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Center(
            child: Chip(
              avatar: Icon(Icons.science_outlined, size: 18, color: AppColors.blue),
              label: Text(AppStrings.demoPayment),
            ),
          ),
          const SizedBox(height: 16),
          Icon(Icons.account_balance_wallet_outlined, size: 72, color: AppColors.blue),
          const SizedBox(height: 12),
          Text(AppStrings.payAmount(CheckoutMath.group(amountNpr)),
              textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.navy)),
          const SizedBox(height: 8),
          Text(AppStrings.walletDemoNote(name),
              textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary, height: 1.4)),
          const SizedBox(height: 28),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(WalletResult.paid),
            child: Text(AppStrings.payNow),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(WalletResult.failed),
            child: Text(AppStrings.simulateFailure),
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: () => Navigator.of(context).pop(WalletResult.cancelled),
            child: Text(AppStrings.cancel),
          ),
        ],
      ),
    );
  }
}