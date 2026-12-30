import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../models/order.dart';
import '../utils/checkout_math.dart';
import '../utils/profile_helpers.dart';
import 'orders_screen.dart';

/// US-089 AC1: after checkout, each order's number and when it should
/// arrive. A checkout from two shops shows two orders, one per shop
/// (US-088 AC1). It says "Demo order": no payment is taken (US-087 AC4).
class OrderConfirmationScreen extends StatelessWidget {
  final List<ShopOrder> orders;

  const OrderConfirmationScreen({super.key, required this.orders});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: false, title: Text(AppStrings.orderPlaced)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Icon(Icons.check_circle_rounded, size: 80, color: AppColors.success, semanticLabel: AppStrings.orderPlaced),
          const SizedBox(height: 12),
          Text(AppStrings.thanksForOrder,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.navy)),
          const SizedBox(height: 8),
          Center(
            child: Chip(
              avatar: Icon(Icons.science_outlined, size: 18, color: AppColors.blue),
              label: Text(AppStrings.demoOrder),
            ),
          ),
          Text(AppStrings.demoOrderNote, textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary)),
          const SizedBox(height: 16),
          for (final o in orders) _OrderCard(order: o),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
                  child: Text(AppStrings.keepShopping),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => const OrdersScreen()),
                  ),
                  child: Text(AppStrings.myOrders),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final ShopOrder order;

  const _OrderCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final (from, to) = order.deliveryEstimate;
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      color: AppColors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: AppColors.border)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(AppStrings.orderNumber(order.number), style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.navy)),
            Text(order.shopName, style: TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 6),
            Text(AppStrings.arrivesBetween(ProfileHelpers.formatDate(from), ProfileHelpers.formatDate(to))),
            const SizedBox(height: 4),
            Text(AppStrings.npr(CheckoutMath.group(order.totalNpr)),
                style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.blue)),
          ],
        ),
      ),
    );
  }
}