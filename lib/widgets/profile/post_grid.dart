import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_radius.dart';
import '../../constants/app_spacing.dart';
import '../../constants/app_strings.dart';
import '../../models/post.dart';
import '../../screens/post_screen.dart';
import '../ui/skeleton.dart';

/// US-018: a 3 column grid of square cover photos with thin gaps, as a
/// sliver. Used for Posts, Saved and one board. Built lazily: only the cells
/// on screen exist, so memory is O(cells on screen), not O(posts).
class PostGridSliver extends StatelessWidget {
  final List<Post> posts;

  /// Ids of posts that are cheaper than when they were saved. A Set, so the
  /// badge check on each cell is O(1).
  final Set<String> dropped;

  const PostGridSliver({super.key, required this.posts, this.dropped = const {}});

  @override
  Widget build(BuildContext context) {
    final tile = (MediaQuery.sizeOf(context).width / 3 * MediaQuery.devicePixelRatioOf(context)).round();
    return SliverGrid.builder(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 1.5,
        crossAxisSpacing: 1.5,
      ),
      itemCount: posts.length,
      itemBuilder: (context, i) =>
          _GridCell(post: posts[i], cacheWidth: tile, dropped: dropped.contains(posts[i].id)),
    );
  }
}

/// One square cover photo, the same way the feed draws it: Post.coverBytes
/// is decoded once per post and drawn at the cell's width (cacheWidth).
class _GridCell extends StatelessWidget {
  final Post post;
  final int cacheWidth;
  final bool dropped;

  const _GridCell({required this.post, required this.cacheWidth, required this.dropped});

  @override
  Widget build(BuildContext context) {
    final bytes = post.coverBytes;
    return Semantics(
      button: true,
      label: dropped ? '${post.title}. ${AppStrings.priceDropped}' : post.title,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PostScreen(postId: post.id))),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (bytes == null)
              Container(color: AppColors.blueSoft, child: Icon(Icons.checkroom, color: AppColors.blue))
            else
              Image.memory(bytes, fit: BoxFit.cover, cacheWidth: cacheWidth, gaplessPlayback: true),
            if (dropped)
              const Positioned(
                left: 4,
                right: 4,
                bottom: 4,
                child: Align(alignment: Alignment.bottomLeft, child: _PriceDropBadge()),
              ),
          ],
        ),
      ),
    );
  }
}

/// The same colours in both modes, so it can be const.
class _PriceDropBadge extends StatelessWidget {
  const _PriceDropBadge();

  @override
  Widget build(BuildContext context) {
    // Shrinks to fit the cell when the text is big.
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Container(
        padding: const EdgeInsets.fromLTRB(5, 2, 7, 2),
        decoration: const BoxDecoration(color: AppColors.tape, borderRadius: AppRadius.pill),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.arrow_downward, size: 12, color: AppColors.brandNavy),
            const SizedBox(width: 2),
            Text(AppStrings.priceDropped,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.brandNavy)),
          ],
        ),
      ),
    );
  }
}

/// Nine grey squares while the grid loads, with one shimmer for all of them.
class PostGridSkeleton extends StatelessWidget {
  const PostGridSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Skeleton(
      child: GridView.count(
        crossAxisCount: 3,
        mainAxisSpacing: 1.5,
        crossAxisSpacing: 1.5,
        padding: EdgeInsets.zero,
        primary: false,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        children: [for (var i = 0; i < 9; i++) const SkeletonBlock(radius: 0)],
      ),
    );
  }
}

/// Instagram's empty grid: a big outlined icon in a ring, one bold line and
/// one short grey line.
class ProfileEmpty extends StatelessWidget {
  final IconData icon;
  final String title;
  final String help;

  const ProfileEmpty({super.key, required this.icon, required this.title, required this.help});

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.xxl, 40, AppSpacing.xxl, AppSpacing.xxl),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppColors.navy, width: 2)),
            child: Icon(icon, size: 44, color: AppColors.navy),
          ),
          AppSpacing.gapMd,
          Text(title, textAlign: TextAlign.center, style: type.titleLarge?.copyWith(color: AppColors.navy)),
          AppSpacing.gapXxs,
          Text(help, textAlign: TextAlign.center, style: type.bodyMedium?.copyWith(color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}
