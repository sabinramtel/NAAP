import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_spacing.dart';
import '../constants/app_strings.dart';
import '../services/follow_store.dart';
import '../widgets/ui/skeleton.dart';
import '../widgets/ui/state_view.dart';
import 'shop/shop_profile_screen.dart';

/// US-053 AC4: every shop I follow, newest first, from Profile.
/// US-060: a large title that shrinks as you scroll, shimmer rows on the
/// first load, pull to refresh for a fresh list, and the shared empty state.
class FollowingScreen extends StatefulWidget {
  const FollowingScreen({super.key});

  @override
  State<FollowingScreen> createState() => _FollowingScreenState();
}

class _FollowingScreenState extends State<FollowingScreen> {
  bool loading = true;

  @override
  void initState() {
    super.initState();
    FollowStore.instance.revision.addListener(_changed);
    FollowStore.instance.load().then((_) {
      if (mounted) setState(() => loading = false);
    });
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  /// Pull to refresh: the list again from the server (US-018 fresh reads).
  Future<void> _refresh() async {
    await FollowStore.instance.load(fresh: true);
    _changed();
  }

  @override
  void dispose() {
    FollowStore.instance.revision.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shops = FollowStore.instance.following;
    final Widget content;
    if (loading) {
      content = SliverList.builder(itemCount: 6, itemBuilder: (_, __) => const Skeleton.listTile());
    } else if (shops.isEmpty) {
      content = SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: StateView(
            icon: Icons.storefront_outlined,
            title: AppStrings.notFollowingTitle,
            message: AppStrings.notFollowingYet,
          ),
        ),
      );
    } else {
      // Built lazily: O(rows on screen), not O(shops).
      content = SliverList.separated(
        itemCount: shops.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, i) {
          final s = shops[i];
          return ListTile(
            leading: CircleAvatar(
              backgroundColor: AppColors.blueSoft,
              child: Icon(Icons.storefront, color: AppColors.blue),
            ),
            title: Text(s.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ShopProfileScreen(shopId: s.id))),
          );
        },
      );
    }
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverAppBar.large(title: Text(AppStrings.following)),
            SliverPadding(padding: const EdgeInsets.only(bottom: AppSpacing.xl), sliver: content),
          ],
        ),
      ),
    );
  }
}
