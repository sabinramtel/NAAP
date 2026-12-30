import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../models/order.dart';
import '../services/bag_store.dart';
import '../services/order_store.dart';
import '../services/profile_store.dart';
import '../utils/checkout_math.dart';
import '../utils/shop_validators.dart';
import '../utils/validators.dart';
import '../widgets/app_text_field.dart';
import '../utils/pick.dart';
import 'demo_wallet_screen.dart';


/// US-087: where to deliver and how to pay: cash on delivery, eSewa or
/// Khalti (AC1). eSewa and Khalti open the payment page and come back with
/// the order confirmed (AC2). A failed payment brings me back with my bag
/// unchanged and says what went wrong (AC3). Every order is a demo: the
/// confirmation says so and no money is taken (AC4).
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _street = TextEditingController();
  late String district = BagStore.instance.district.value;
  PaymentMethod payment = PaymentMethod.cashOnDelivery;
  bool placing = false;

  @override
  void initState() {
    super.initState();
    ProfileStore.instance.loadCurrent().then((p) {
      if (mounted && p != null && _name.text.isEmpty) _name.text = p.name;
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _street.dispose();
    super.dispose();
  }

  void _say(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _place() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    final store = BagStore.instance;
    final total = store.subtotal + CheckoutMath.delivery(district, shops: store.shopCount);

    // AC2, AC3: eSewa and Khalti go through the payment page first.
    if (payment != PaymentMethod.cashOnDelivery) {
      final result = await Navigator.of(context).push<WalletResult>(
        MaterialPageRoute(builder: (_) => DemoWalletScreen(method: payment, amountNpr: total)),
      );
      if (!mounted) return;
      if (result == WalletResult.failed) {
        _say(AppStrings.paymentFailed);
        return;
      }
      if (result != WalletResult.paid) {
        _say(AppStrings.paymentCancelled);
        return;
      }
    }

    setState(() => placing = true);
    store.district.value = district;
    final orders = await OrderStore.instance.place(
      address: DeliveryAddress(
        name: _name.text.trim(),
        phone: _phone.text.trim(),
        district: district,
        street: _street.text.trim(),
      ),
      payment: payment,
    );
    if (!mounted) return;
    setState(() => placing = false);
    if (orders.isEmpty) {
      _say(AppStrings.orderNotPlaced);
      return;
    }
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => OrderConfirmationScreen(orders: orders)));
  }

  Widget _payTile(PaymentMethod m, IconData icon) {
    final on = payment == m;
    return Semantics(
      selected: on,
      button: true,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(on ? Icons.radio_button_checked : Icons.radio_button_unchecked,
            color: on ? AppColors.blue : AppColors.textSecondary),
        title: Text(AppStrings.paymentName(m.name)),
        trailing: Icon(icon, color: AppColors.textSecondary),
        onTap: () => setState(() => payment = m),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = BagStore.instance;
    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.checkout)),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppColors.blueSoft, borderRadius: BorderRadius.circular(12)),
              child: Row(
                children: [
                  Icon(Icons.science_outlined, color: AppColors.blue),
                  const SizedBox(width: 10),
                  Expanded(child: Text(AppStrings.demoCheckoutNote, style: TextStyle(color: AppColors.navy))),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(AppStrings.deliverTo, style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
            const SizedBox(height: 8),
            AppTextField(controller: _name, label: AppStrings.fullName, icon: Icons.person_outline, validator: Validators.name),
            const SizedBox(height: 10),
            AppTextField(
              controller: _phone,
              label: AppStrings.phoneNumber,
              icon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              validator: ShopValidators.phone,
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: district,
              decoration: InputDecoration(
                labelText: AppStrings.district,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
              items: [
                for (final d in CheckoutMath.districts) DropdownMenuItem(value: d, child: Text(AppStrings.districtName(d))),
              ],
              // US-086 AC3: the delivery charge follows the district.
              onChanged: (d) => setState(() => district = d ?? district),
            ),
            const SizedBox(height: 10),
            AppTextField(
              controller: _street,
              label: AppStrings.streetAddress,
              icon: Icons.home_outlined,
              validator: ShopValidators.address,
            ),
            const SizedBox(height: 18),
            Text(AppStrings.payWith, style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
            _payTile(PaymentMethod.cashOnDelivery, Icons.payments_outlined),
            _payTile(PaymentMethod.esewa, Icons.account_balance_wallet_outlined),
            _payTile(PaymentMethod.khalti, Icons.account_balance_wallet_outlined),
            const SizedBox(height: 12),
            OrderTotals(
              subtotal: store.subtotal,
              delivery: CheckoutMath.delivery(district, shops: store.shopCount),
              district: district,
              shops: store.shopCount,
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: FilledButton(
            onPressed: placing || store.isEmpty ? null : _place,
            child: placing
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                : Text(AppStrings.placeOrder),
          ),
        ),
      ),
    );
  }
}