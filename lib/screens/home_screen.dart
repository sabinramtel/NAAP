import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../services/connectivity_check.dart';
import '../services/home_repository.dart';
import '../services/measurement_store.dart';
import '../services/profile_store.dart';
import '../utils/pick.dart';
import '../widgets/offline_banner.dart';
import '../widgets/product_card.dart';
import '../widgets/size_profile_card.dart';
import '../widgets/skeleton_box.dart';
import '../widgets/start_scan_card.dart';
import 'body_scan_intro_screen.dart';
import 'measurements_screen.dart';
import 'product_screen.dart';

/// The Home tab.
class HomeScreen extends StatefulWidget {
  final ScrollController scrollController;
  final VoidCallback onOpenTryOn;

  const HomeScreen({super.key, required this.scrollController, required this.onOpenTryOn});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  HomeData? data;
  bool offline = false;

  String get email => AuthService.instance.currentUser?.email ?? '';

  @override
  void initState() {
    super.initState();
    ProfileStore.instance.revision.addListener(_load);
    MeasurementStore.instance.revision.addListener(_load);
    _load();
  }

  Future<void> _load() async {
    final online = ConnectivityCheck.isOnline().then((on) {
      if (mounted) setState(() => offline = !on);
    });
    final d = await HomeRepository.load(email);
    if (mounted) setState(() => data = d);
    await online;
  }

  @override
  void dispose() {
    ProfileStore.instance.revision.removeListener(_load);
    MeasurementStore.instance.revision.removeListener(_load);
    super.dispose();
  }

  void _openScan() =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BodyScanIntroScreen()));

  Widget _sizeSection() {
    final d = data;
    if (d == null) return const SkeletonBox(height: 170, radius: 22);
    final m = d.measurements;
    if (m == null) return StartScanCard(onStart: _openScan);
    return SizeProfileCard(
      data: d,
      garment: Garment.top,
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => MeasurementsScreen(measurements: m))),
    );
  }

  Widget _picksSection() {
    final d = data;
    const rowHeight = 250.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(d == null || d.hasStyles ? AppStrings.pickedForYou : AppStrings.popularNow,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.navy)),
        const SizedBox(height: 10),
        SizedBox(
          height: rowHeight,
          child: d == null
              ? ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: 3,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, __) => const SkeletonBox(width: ProductCard.width, height: rowHeight),
          )
              : ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: d.picks.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, i) {
              final product = d.picks[i];
              return ProductCard(
                product: product,
                recommendedSize: d.sizeForProduct(product),
                onTap: () => Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => ProductScreen(product: product))),
              );
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = data?.profile?.name ?? AuthService.instance.currentUser?.name ?? '';
    final firstName = name.trim().split(' ').first;
    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.hi(firstName), style: const TextStyle(fontWeight: FontWeight.w700)),
        actions: const [NotificationBell(), SizedBox(width: 8)],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          controller: widget.scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            if (offline) ...[const OfflineBanner(), const SizedBox(height: 12)],
            const SizeCardCarousel(),
            const SizedBox(height: 12),
            _sizeSection(),
            const SizedBox(height: 18),
            HomeShortcuts(onOpenTryOn: widget.onOpenTryOn),
            const SizedBox(height: 18),
            const PromoBanner(),
            const SizedBox(height: 22),
            _picksSection(),
          ],
        ),
      ),
    );
  }
}

class NotificationBell extends StatelessWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.notifications_outlined, color: AppColors.navy),
      onPressed: () {},
    );
  }
}

class HomeShortcuts extends StatelessWidget {
  final VoidCallback onOpenTryOn;

  const HomeShortcuts({super.key, required this.onOpenTryOn});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: onOpenTryOn,
            icon: const Icon(Icons.checkroom),
            label: const Text('Virtual Try-On'),
          ),
        ),
      ],
    );
  }
}

class PromoBanner extends StatelessWidget {
  const PromoBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.blueSoft, borderRadius: BorderRadius.circular(16)),
      child: const Text('Promo: Find your size instantly', style: TextStyle(color: AppColors.navy, fontWeight: FontWeight.w600)),
    );
  }
}

class SizeCardCarousel extends StatelessWidget {
  const SizeCardCarousel({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int index = 0;
  final ScrollController scrollController = ScrollController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: HomeScreen(scrollController: scrollController, onOpenTryOn: () {}),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.help_outline), label: 'Help'),
        ],
      ),
    );
  }
}
