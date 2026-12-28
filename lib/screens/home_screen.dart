import 'package:flutter/material.dart';

import '../constants/app_spacing.dart';
import '../constants/app_strings.dart';
import '../services/auth_service.dart';
import '../services/connectivity_check.dart';
import '../services/home_repository.dart';
import '../services/measurement_store.dart';
import '../services/profile_store.dart';
import '../widgets/home_shortcuts.dart';
import '../widgets/notification_bell.dart';
import '../widgets/offline_banner.dart';
import '../widgets/product_card.dart';
import '../widgets/promo_banner.dart';
import '../widgets/shopping_for_chip.dart';
import '../widgets/size_card_carousel.dart';
import '../widgets/social/feed_section.dart';
import '../widgets/start_scan_card.dart';
import '../widgets/ui/pressable.dart';
import '../widgets/ui/skeleton.dart';
import '../widgets/ui/snap_scroll_physics.dart';
import 'body_scan_intro_screen.dart';
import 'measurements_screen.dart';
import 'product_screen.dart';

/// The Home tab.
/// US-017: size cards, or a scan card before any measurements; placeholders while loading.
/// US-026: the size cards swipe (SizeCardCarousel). US-025: the offers banner (PromoBanner).
/// US-020: "Picked for you" row.
/// US-022: content from the phone first, offline banner, pull to refresh.
/// The bell (US-021) and the shortcuts (US-019) are Unish's widgets placed here.
/// US-052: the shops' feed sits under everything else and loads as you scroll.
/// US-060: shimmer placeholders on the first load, a "Picked for you" row
/// that stops with a card lined up, cards that press in, and an app bar that
/// slides away as you scroll down and comes back as you scroll up.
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
  final feedKey = GlobalKey<FeedSectionState>();

  String get email => AuthService.instance.currentUser?.email ?? '';

  @override
  void initState() {
    super.initState();
    // Reload when the fit, styles or measurements change elsewhere in the app.
    ProfileStore.instance.revision.addListener(_load);
    MeasurementStore.instance.revision.addListener(_load);
    _load();
  }

  /// Phone data and the online check run at the same time. The content shows
  /// as soon as the phone data is ready; the banner appears when the check ends.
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
    if (d == null) return Skeleton.box(height: SizeCardCarousel.height, radius: 22);
    final m = d.measurements;
    if (m == null) return StartScanCard(onStart: _openScan);
    return SizeCardCarousel(
      data: d,
      onOpenMeasurements: () => Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => MeasurementsScreen(measurements: m))),
    );
  }

  Widget _picksSection() {
    final d = data;
    // The card's own height (photo, three text lines) grows with big text.
    final rowHeight = 170 + MediaQuery.textScalerOf(context).scale(80);
    const gap = AppSpacing.sm;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(d == null || d.hasStyles ? AppStrings.pickedForYou : AppStrings.popularNow,
            style: Theme.of(context).textTheme.titleLarge),
        AppSpacing.gapSm,
        SizedBox(
          height: rowHeight,
          child: d == null
              ? ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: 3,
                  separatorBuilder: (_, __) => const SizedBox(width: gap),
                  itemBuilder: (_, __) => Skeleton.box(width: ProductCard.width, height: rowHeight),
                )
              : ListView.separated(
                  // Builds only the cards on screen, so the row stays light:
                  // O(cards on screen), not O(picks).
                  key: const PageStorageKey<String>('home-picks'),
                  scrollDirection: Axis.horizontal,
                  physics: const SnapScrollPhysics(itemExtent: ProductCard.width + gap),
                  itemCount: d.picks.length,
                  separatorBuilder: (_, __) => const SizedBox(width: gap),
                  itemBuilder: (context, i) {
                    final product = d.picks[i];
                    return Pressable(
                      child: ProductCard(
                        product: product,
                        recommendedSize: d.sizeForProduct(product),
                        onTap: () => Navigator.of(context)
                            .push(MaterialPageRoute(builder: (_) => ProductScreen(product: product))),
                      ),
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
      body: RefreshIndicator(
        onRefresh: () => Future.wait([_load(), feedKey.currentState?.refresh() ?? Future.value()]),
        // A CustomScrollView, so the feed below can build its cards lazily.
        child: CustomScrollView(
          key: const PageStorageKey<String>('home'),
          controller: widget.scrollController,
          physics: const AlwaysScrollableScrollPhysics(), // pull to refresh works even when short
          slivers: [
            SliverAppBar(
              floating: true,
              snap: true,
              title: Text(AppStrings.hi(firstName), maxLines: 1, overflow: TextOverflow.ellipsis),
              // US-043: who the sizes and picks are for.
              actions: const [ShoppingForChip(), SizedBox(width: AppSpacing.xxs), NotificationBell(), AppSpacing.gapXs],
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xxs, AppSpacing.screen, 0),
              sliver: SliverList.list(
                children: [
                  if (offline) ...[const OfflineBanner(), AppSpacing.gapSm],
                  _sizeSection(),
                  AppSpacing.gapLg,
                  HomeShortcuts(onOpenTryOn: widget.onOpenTryOn),
                  AppSpacing.gapXl,
                  const PromoBanner(),
                  AppSpacing.gapXl,
                  _picksSection(),
                  AppSpacing.gapXl,
                ],
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen, AppSpacing.xl),
              sliver: FeedSection(key: feedKey, scrollController: widget.scrollController),
            ),
          ],
        ),
      ),
    );
  }
}
