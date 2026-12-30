import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../models/order.dart';
import '../services/order_store.dart';
import '../utils/checkout_math.dart';
import '../utils/profile_helpers.dart';
import 'order_detail_screen.dart';

/// US-089 AC2: my orders, newest first, each with where it is now. Read
/// fresh from the server, because the shop moves them along; pull down to
/// read again. One query: O(orders), 30 at most.
class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  List<ShopOrder>? orders;

  @override
  void initState() {
    super.initState();
    OrderStore.instance.revision.addListener(_fromMemory);
    _load();
  }

  @override
  void dispose() {
    OrderStore.instance.revision.removeListener(_fromMemory);
    super.dispose();
  }

  Future<void> _load() async {
    final list = await OrderStore.instance.mine(fresh: true);
    if (mounted) setState(() => orders = list);
  }

  /// A cancel or return from the detail screen shows here at once.
  Future<void> _fromMemory() async {
    final list = await OrderStore.instance.mine();
    if (mounted) setState(() => orders = list);
  }

  Color _statusColour(OrderStatus s) => switch (s) {
    OrderStatus.delivered => AppColors.success,
    OrderStatus.cancelled => AppColors.error,
    _ => AppColors.blue,
  };

  @override
  Widget build(BuildContext context) {
    final list = orders;
    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.myOrders)),
      body: list == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: _load,
        child: list.isEmpty
            ? ListView(
          children: [
            const SizedBox(height: 120),
            Icon(Icons.receipt_long_outlined, size: 64, color: AppColors.blue),
            const SizedBox(height: 12),
            Text(AppStrings.noOrders, textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary)),
          ],
        )
            : ListView.separated(
          itemCount: list.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, i) {
            final o = list[i];
            return ListTile(
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => OrderDetailScreen(order: o))),
              title: Text('${o.number} · ${o.shopName}',
                  style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
              subtitle: Text(
                '${ProfileHelpers.formatDate(o.createdAt)} · ${AppStrings.npr(CheckoutMath.group(o.totalNpr))}',
              ),
              trailing: Text(
                AppStrings.orderStatusName(o.status.name),
                style: TextStyle(fontWeight: FontWeight.w700, color: _statusColour(o.status)),
              ),
            );
          },
        ),
      ),
    );
  }
}