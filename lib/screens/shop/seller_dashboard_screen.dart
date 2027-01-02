import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../models/order.dart';
import '../../models/post.dart';
import '../../models/shop.dart';
import '../../services/auth_service.dart';
import '../../services/order_store.dart';
import '../../services/post_store.dart';
import '../../services/shop_store.dart';
import '../../widgets/primary_button.dart';
import '../login_screen.dart';
import 'new_post_screen.dart';
import 'stock_screen.dart';

/// Comprehensive Production-Grade NAAP Seller Dashboard with 5 Tabs:
/// 1. Dashboard & Analytics Overview
/// 2. Product Management (CRUD & Stock)
/// 3. Order Management & Fulfillment
/// 4. Sales & Revenue Analytics
/// 5. Seller Profile & Store Settings
class SellerDashboardScreen extends StatefulWidget {
  const SellerDashboardScreen({super.key});

  @override
  State<SellerDashboardScreen> createState() => _SellerDashboardScreenState();
}

class _SellerDashboardScreenState extends State<SellerDashboardScreen> {
  int currentIndex = 0;
  Shop? shop;
  List<Post> posts = [];
  List<ShopOrder> orders = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => loading = true);
    final s = await ShopStore.instance.mine(fresh: true);
    if (s != null) {
      final pResult = await PostStore.instance.shopPage(s.id, fresh: true);
      final oList = await OrderStore.instance.forShop(fresh: true);
      if (mounted) {
        setState(() {
          shop = s;
          posts = pResult.$1;
          orders = oList;
          loading = false;
        });
      }
    } else {
      if (mounted) setState(() => loading = false);
    }
  }

  void _open(Widget screen) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen)).then((_) => _loadData());

  Future<void> _logOut() async {
    await AuthService.instance.logOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final s = shop;
    if (s == null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('No seller shop profile found.'),
              const SizedBox(height: 16),
              PrimaryButton(label: 'Log Out', onPressed: _logOut),
            ],
          ),
        ),
      );
    }

    final screens = [
      _buildDashboardTab(s),
      _buildProductsTab(s),
      _buildOrdersTab(),
      _buildAnalyticsTab(),
      _buildProfileTab(s),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(child: screens[currentIndex]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (idx) => setState(() => currentIndex = idx),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Dashboard'),
          NavigationDestination(icon: Icon(Icons.checkroom_outlined), selectedIcon: Icon(Icons.checkroom), label: 'Products'),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: 'Orders'),
          NavigationDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart), label: 'Analytics'),
          NavigationDestination(icon: Icon(Icons.store_outlined), selectedIcon: Icon(Icons.store), label: 'Profile'),
        ],
      ),
    );
  }

  // ---------- TAB 1: DASHBOARD OVERVIEW ----------
  Widget _buildDashboardTab(Shop s) {
    final totalProducts = posts.length;
    final totalOrders = orders.length;
    final pendingOrders = orders.where((o) => o.status == OrderStatus.placed || o.status == OrderStatus.packed).length;
    final totalRevenue = orders.where((o) => o.status == OrderStatus.delivered || o.status == OrderStatus.onTheWay).fold(0, (sum, o) => sum + o.subtotalNpr);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // Header
        Row(
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: AppColors.blueSoft,
              child: Icon(Icons.storefront, color: AppColors.blue, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.name, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.navy)),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.green.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text('Verified Seller', style: TextStyle(color: Colors.green, fontSize: 11, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 8),
                      Text(s.address.isNotEmpty ? s.address : 'Kathmandu', style: TextStyle(color: AppColors.textSecondary, fontSize: 13), overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.notifications_outlined),
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No new notifications'))),
            ),
          ],
        ),
        const SizedBox(height: 24),

        // Analytics Cards Grid
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
          childAspectRatio: 1.5,
          children: [
            _metricCard('Total Sales', 'NPR $totalRevenue', Icons.payments_outlined, AppColors.blue),
            _metricCard('Total Orders', '$totalOrders', Icons.shopping_bag_outlined, Colors.orange),
            _metricCard('Pending Orders', '$pendingOrders', Icons.hourglass_top, Colors.purple),
            _metricCard('Products Listed', '$totalProducts', Icons.checkroom, Colors.teal),
          ],
        ),
        const SizedBox(height: 24),

        // Quick Actions
        Text('Quick Actions', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.navy)),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: PrimaryButton(
                label: 'Add Product',
                onPressed: () => _open(NewPostScreen(shop: s)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: PrimaryButton(
                label: 'Manage Orders',
                outlined: true,
                onPressed: () => setState(() => currentIndex = 2),
              ),
            ),
          ],
        ),
        const SizedBox(height: 28),

        // Recent Orders Section
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Recent Orders', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.navy)),
            TextButton(
              onPressed: () => setState(() => currentIndex = 2),
              child: const Text('View All'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (orders.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            alignment: Alignment.center,
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
            child: const Text('No orders received yet.', style: TextStyle(color: Color(0xFF8192AA))),
          )
        else
          for (final o in orders.take(5))
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
              child: Row(
                children: [
                  Icon(Icons.receipt, color: AppColors.blue),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(o.number, style: const TextStyle(fontWeight: FontWeight.bold)),
                        Text('${o.items.length} items • NPR ${o.totalNpr}', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.blueSoft,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(o.status.name.toUpperCase(), style: TextStyle(color: AppColors.blue, fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
      ],
    );
  }

  Widget _metricCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text(title, style: TextStyle(color: AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis)),
            ],
          ),
          const SizedBox(height: 8),
          Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.navy)),
        ],
      ),
    );
  }

  // ---------- TAB 2: PRODUCTS (CRUD & STOCK) ----------
  Widget _buildProductsTab(Shop s) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('My Products (${posts.length})', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.navy)),
              PrimaryButton(
                label: 'Add Product',
                onPressed: () => _open(NewPostScreen(shop: s)),
              ),
            ],
          ),
        ),
        Expanded(
          child: posts.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.checkroom_outlined, size: 64, color: AppColors.textSecondary),
                      const SizedBox(height: 12),
                      Text('No products listed yet.', style: TextStyle(color: Color(0xFF8192AA), fontSize: 16)),
                      const SizedBox(height: 16),
                      PrimaryButton(label: 'Add First Product', onPressed: () => _open(NewPostScreen(shop: s))),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: posts.length,
                  itemBuilder: (context, index) {
                    final p = posts[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
                      child: Row(
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: AppColors.blueSoft,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(Icons.checkroom, color: AppColors.blue),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(p.title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.navy)),
                                const SizedBox(height: 4),
                                Text('NPR ${p.priceNpr} • Sizes: ${p.sizes.join(", ")}', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: Icon(Icons.edit_outlined, color: AppColors.blue),
                            onPressed: () => _open(NewPostScreen(shop: s, existing: p)),
                          ),
                          IconButton(
                            icon: Icon(Icons.inventory_2_outlined, color: Colors.teal),
                            onPressed: () => _open(StockScreen(post: p)),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  // ---------- TAB 3: ORDERS & FULFILLMENT ----------
  Widget _buildOrdersTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(20),
          child: Text('Order Fulfillment (${orders.length})', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.navy)),
        ),
        Expanded(
          child: orders.isEmpty
              ? const Center(child: Text('No orders received.', style: TextStyle(color: Color(0xFF8192AA))))
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: orders.length,
                  itemBuilder: (context, index) {
                    final o = orders[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(o.number, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.navy)),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(color: AppColors.blueSoft, borderRadius: BorderRadius.circular(8)),
                                child: Text(o.status.name.toUpperCase(), style: TextStyle(color: AppColors.blue, fontSize: 11, fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ),
                          const Divider(height: 16),
                          Text('Buyer: ${o.address.name} (${o.address.phone})', style: const TextStyle(fontWeight: FontWeight.w600)),
                          Text('Delivery Address: ${o.address.street}, ${o.address.district}', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                          const SizedBox(height: 8),
                          for (final i in o.items)
                            Text('• ${i.title} (${i.size}) x${i.qty} - NPR ${i.lineTotal}', style: TextStyle(fontSize: 13)),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (o.nextStatus != null)
                                ElevatedButton.icon(
                                  icon: const Icon(Icons.arrow_forward, size: 16),
                                  label: Text('Move to ${o.nextStatus!.name}'),
                                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.blue, foregroundColor: Colors.white),
                                  onPressed: () {
                                    OrderStore.instance.advance(o);
                                    _loadData();
                                  },
                                ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  // ---------- TAB 4: ANALYTICS ----------
  Widget _buildAnalyticsTab() {
    final totalRevenue = orders.where((o) => o.status == OrderStatus.delivered || o.status == OrderStatus.onTheWay).fold(0, (sum, o) => sum + o.subtotalNpr);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Sales & Revenue Analytics', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.navy)),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Total Confirmed Revenue', style: TextStyle(color: Color(0xFF8192AA), fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Text('NPR $totalRevenue', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppColors.blue)),
              const Divider(height: 28),
              _analyticsRow('Daily Average', 'NPR ${(totalRevenue / 7).toStringAsFixed(0)}'),
              _analyticsRow('Total Completed Orders', '${orders.where((o) => o.status == OrderStatus.delivered).length}'),
              _analyticsRow('Active Listings', '${posts.length} Products'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _analyticsRow(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: TextStyle(color: AppColors.textSecondary)),
          Text(value, style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.navy)),
        ],
      ),
    );
  }

  void _editProfile(Shop s) {
    final nameCtrl = TextEditingController(text: s.name);
    final bioCtrl = TextEditingController(text: s.bio);
    final addressCtrl = TextEditingController(text: s.address);

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit Store Profile'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Store Name')),
              const SizedBox(height: 12),
              TextField(controller: bioCtrl, decoration: const InputDecoration(labelText: 'Store Bio / Specialty')),
              const SizedBox(height: 12),
              TextField(controller: addressCtrl, decoration: const InputDecoration(labelText: 'Store Address')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              await ShopStore.instance.updateMine(
                name: nameCtrl.text,
                bio: bioCtrl.text,
                address: addressCtrl.text,
              );
              if (!dialogContext.mounted) return;
              Navigator.pop(dialogContext);
              _loadData();
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Store profile updated successfully')));
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  // ---------- TAB 5: PROFILE & SETTINGS ----------
  Widget _buildProfileTab(Shop s) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Store Profile & Settings', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.navy)),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundColor: AppColors.blueSoft,
                    child: Icon(Icons.storefront, color: AppColors.blue, size: 34),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.name, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.navy)),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.verified, color: Colors.green, size: 16),
                            const SizedBox(width: 4),
                            const Text('PAN Verified & Active', style: TextStyle(color: Colors.green, fontSize: 12, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              _profileRow('Bio / Specialty', s.bio.isNotEmpty ? s.bio : 'Authentic fashion & clothing store on NAAP.'),
              _profileRow('PAN Number', s.pan),
              _profileRow('Phone Number', s.phone),
              _profileRow('Store Address', s.address),
              _profileRow('Followers', '${s.followers} customers'),
              const SizedBox(height: 20),
              PrimaryButton(
                label: 'Edit Store Profile',
                outlined: true,
                onPressed: () => _editProfile(s),
              ),
              const SizedBox(height: 12),
              PrimaryButton(
                label: 'Log Out Seller Account',
                onPressed: _logOut,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _profileRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 110, child: Text(label, style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600, fontSize: 13))),
          Expanded(child: Text(value, style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 13))),
        ],
      ),
    );
  }
}
