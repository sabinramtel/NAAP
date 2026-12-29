import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_radius.dart';
import '../constants/app_spacing.dart';
import '../constants/app_strings.dart';
import '../services/saved_store.dart';
import '../widgets/ui/fade_in_image_bytes.dart';
import '../widgets/ui/pressable.dart';
import '../widgets/ui/skeleton.dart';
import '../widgets/ui/state_view.dart';
import 'post_screen.dart';

/// US-056: the Saved tab. Saved items in a grid with photo, name, price and
/// sizes (AC1), a message and a button when empty (AC2), a price drop with
/// the old price crossed out (AC3) and Sold out when every size is gone (AC4).
/// US-060: a large title that shrinks as you scroll, a shimmer grid on the
/// first load, photos that fade in at a fixed 4:5 so nothing jumps, cards
/// that press in, and the shared empty state.
class SavedScreen extends StatefulWidget {
  final ScrollController scrollController;

  /// Opens Home, for the "Explore clothes" button when nothing is saved.
  final VoidCallback onExplore;

  const SavedScreen({super.key, required this.scrollController, required this.onExplore});

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  List<SavedItem>? items;

  @override
  void initState() {
    super.initState();
    SavedStore.instance.revision.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    SavedStore.instance.revision.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final list = await SavedStore.instance.items();
    if (mounted) setState(() => items = list);
  }

  /// The height of one cell: a 4:5 photo plus three lines of text, which
  /// grow with the phone's text size so nothing is cut off. O(1).
  static double cellHeight(double cellWidth, TextScaler scaler) =>
      cellWidth * 5 / 4 + AppSpacing.xs + scaler.scale(14) * 1.4 * 2 + scaler.scale(12) * 1.4 + AppSpacing.xxs;

  @override
  Widget build(BuildContext context) {
    final list = items;
    final width = MediaQuery.sizeOf(context).width;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    const gap = AppSpacing.sm;
    final cellWidth = (width - AppSpacing.md * 2 - gap) / 2;
    final grid = SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 2,
      mainAxisSpacing: AppSpacing.md,
      crossAxisSpacing: gap,
      mainAxisExtent: cellHeight(cellWidth, MediaQuery.textScalerOf(context)),
    );

    final Widget content;
    if (list == null) {
      // First load: the shape of six saved items.
      content = SliverGrid.builder(
        gridDelegate: grid,
        itemCount: 6,
        itemBuilder: (_, __) => const Skeleton(child: _SavedCellShape()),
      );
    } else if (list.isEmpty) {
      content = SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: StateView(
            icon: Icons.favorite_border,
            title: AppStrings.nothingSaved,
            message: AppStrings.nothingSavedHelp,
            actionLabel: AppStrings.exploreClothes,
            onAction: widget.onExplore,
          ),
        ),
      );
    } else {
      // Built lazily: only the cells on screen exist, O(cells on screen).
      content = SliverGrid.builder(
        gridDelegate: grid,
        itemCount: list.length,
        itemBuilder: (context, i) => _SavedCell(item: list[i], cacheWidth: (cellWidth * dpr).round()),
      );
    }

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(
          key: const PageStorageKey<String>('saved'),
          controller: widget.scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // US-060: a large title that shrinks into the bar as you scroll.
            SliverAppBar.large(title: Text(AppStrings.tabSaved)),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.xs, AppSpacing.md, AppSpacing.xl),
              sliver: content,
            ),
          ],
        ),
      ),
    );
  }
}

/// One saved item: a 4:5 photo that fades in (with Sold out on top when every
/// size is gone), then the name, the price (the old one crossed out after a
/// drop) and the sizes.
class _SavedCell extends StatelessWidget {
  final SavedItem item;
  final int cacheWidth;

  const _SavedCell({required this.item, required this.cacheWidth});

  @override
  Widget build(BuildContext context) {
    final p = item.post;
    final type = Theme.of(context).textTheme;
    return Pressable(
      child: InkWell(
        borderRadius: AppRadius.cardAll,
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PostScreen(postId: p.id))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: AppRadius.cardAll,
              child: Stack(
                children: [
                  FadeInImageBytes(bytes: p.coverBytes, cacheWidth: cacheWidth, semanticLabel: p.title),
                  if (p.isAllSoldOut)
                    Positioned.fill(
                      child: Container(
                        color: Colors.black45,
                        alignment: Alignment.center,
                        child: Text(AppStrings.soldOut,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                      ),
                    ),
                ],
              ),
            ),
            AppSpacing.gapXs,
            Text(p.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: type.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
            Row(
              children: [
                Flexible(
                  child: Text(AppStrings.price(p.priceNpr),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: type.bodyMedium?.copyWith(color: AppColors.blue, fontWeight: FontWeight.w700)),
                ),
                if (item.priceDropped) ...[
                  AppSpacing.gapXs,
                  Flexible(
                    child: Text(
                      AppStrings.price(item.savedPriceNpr),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: type.bodySmall?.copyWith(decoration: TextDecoration.lineThrough),
                    ),
                  ),
                ],
              ],
            ),
            Text(p.sizes.join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: type.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// The shimmer shape of one saved item while the list loads.
class _SavedCellShape extends StatelessWidget {
  const _SavedCellShape();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AspectRatio(aspectRatio: 4 / 5, child: SkeletonBlock(radius: AppRadius.card)),
        AppSpacing.gapXs,
        FractionallySizedBox(widthFactor: 0.8, child: SkeletonBlock(height: 14)),
        AppSpacing.gapXs,
        FractionallySizedBox(widthFactor: 0.4, child: SkeletonBlock(height: 14)),
      ],
    );
  }
}
